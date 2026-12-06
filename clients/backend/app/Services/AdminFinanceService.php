<?php

namespace App\Services;

use App\Models\Payment;
use App\Models\User;
use App\Models\UserPackage;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class AdminFinanceService
{
    public function __construct(
        private PaymentService $paymentService
    ) {
    }

    /**
     * Approve a pending deposit request and credit the customer's wallet.
     */
    public function approvePendingPayment(int $paymentId, User $admin, ?string $note = null): Payment
    {
        $payment = Payment::findOrFail($paymentId);

        if ($payment->status !== Payment::STATUS_PENDING) {
            throw ValidationException::withMessages([
                'status' => ['Chỉ có thể duyệt giao dịch đang ở trạng thái chờ xử lý.'],
            ]);
        }

        return $this->paymentService->processSuccessfulPayment($payment, $admin, $note);
    }

    /**
     * Reject a pending deposit request without crediting the wallet.
     */
    public function rejectPendingPayment(int $paymentId, User $admin, string $note): Payment
    {
        return DB::transaction(function () use ($paymentId, $admin, $note) {
            /** @var Payment $payment */
            $payment = Payment::whereKey($paymentId)->lockForUpdate()->firstOrFail();

            if ($payment->status !== Payment::STATUS_PENDING) {
                throw ValidationException::withMessages([
                    'status' => ['Chỉ có thể từ chối giao dịch đang ở trạng thái chờ xử lý.'],
                ]);
            }

            $payment->update([
                'status' => Payment::STATUS_FAILED,
                'processed_by' => $admin->id,
                'processed_at' => now(),
                'admin_note' => $note,
            ]);

            return $payment->fresh(['user', 'processedBy']);
        });
    }

    /**
     * Manually top up a customer's wallet and record both Payment + WalletTransaction.
     */
    public function topupCustomerWallet(User $customer, User $admin, float $amount, string $note): array
    {
        if ($amount <= 0) {
            throw ValidationException::withMessages([
                'amount' => ['Số tiền nạp phải lớn hơn 0.'],
            ]);
        }

        return DB::transaction(function () use ($customer, $admin, $amount, $note) {
            $wallet = Wallet::firstOrCreate(
                ['user_id' => $customer->id],
                ['balance' => 0, 'frozen_balance' => 0]
            );
            /** @var Wallet $lockedWallet */
            $lockedWallet = Wallet::whereKey($wallet->id)->lockForUpdate()->firstOrFail();

            $transactionId = $this->paymentService->generateTransactionId();

            $payment = Payment::create([
                'user_id' => $customer->id,
                'transaction_id' => $transactionId,
                'method' => Payment::METHOD_ADMIN_MANUAL,
                'amount' => $amount,
                'fee' => 0,
                'net_amount' => $amount,
                'status' => Payment::STATUS_COMPLETED,
                'paid_at' => now(),
                'processed_by' => $admin->id,
                'processed_at' => now(),
                'admin_note' => $note,
            ]);

            $balanceBefore = (float) $lockedWallet->balance;
            $lockedWallet->increment('balance', $amount);
            $lockedWallet->refresh();

            $walletTx = WalletTransaction::create([
                'wallet_id' => $lockedWallet->id,
                'type' => WalletTransaction::TYPE_ADMIN_TOPUP,
                'amount' => $amount,
                'balance_before' => $balanceBefore,
                'balance_after' => $lockedWallet->balance,
                'description' => "Admin cộng tiền thủ công ({$transactionId})",
                'reference_type' => 'payment',
                'reference_id' => $payment->id,
                'admin_id' => $admin->id,
                'note' => $note,
                'metadata' => [
                    'transaction_id' => $transactionId,
                    'method' => Payment::METHOD_ADMIN_MANUAL,
                    'admin_name' => $admin->name,
                ],
            ]);

            return [
                'payment' => $payment->load('processedBy'),
                'wallet_transaction' => $walletTx->load('admin'),
                'wallet_balance' => (float) $lockedWallet->balance,
            ];
        });
    }

    /**
     * Calculate refund options for a user package (prorated rounded to nearest 1,000 VND).
     */
    public function calculatePackageRefund(UserPackage $userPackage, string $refundMode): array
    {
        $amountPaid = (float) $userPackage->amount_paid;
        $totalDays = max(1, (int) ceil(max(1, $userPackage->started_at->diffInSeconds($userPackage->expires_at, false)) / 86400));
        $remainingSeconds = $userPackage->expires_at->isFuture()
            ? max(0, now()->diffInSeconds($userPackage->expires_at, false))
            : 0;
        $remainingDays = min($totalDays, (int) ceil($remainingSeconds / 86400));

        $proratedAmount = (float) (round(($amountPaid * ($remainingDays / $totalDays)) / 1000) * 1000);
        $proratedAmount = max(0.0, min($amountPaid, $proratedAmount));

        $refundAmount = match ($refundMode) {
            'full' => $amountPaid,
            'prorated' => $proratedAmount,
            default => 0.0,
        };

        return [
            'amount_paid' => $amountPaid,
            'total_days' => $totalDays,
            'remaining_days' => $remainingDays,
            'prorated_amount' => $proratedAmount,
            'refund_amount' => $refundAmount,
        ];
    }

    /**
     * Cancel a customer's package with refund mode: full | prorated | none.
     */
    public function cancelUserPackage(int $userPackageId, User $admin, string $refundMode, string $reason): array
    {
        return DB::transaction(function () use ($userPackageId, $admin, $refundMode, $reason) {
            /** @var UserPackage $userPackage */
            $userPackage = UserPackage::with(['postingPackage', 'user'])
                ->whereKey($userPackageId)
                ->lockForUpdate()
                ->firstOrFail();

            if ($userPackage->status !== 'active') {
                throw ValidationException::withMessages([
                    'status' => ['Chỉ có thể hủy gói đang ở trạng thái hoạt động (active).'],
                ]);
            }

            $calc = $this->calculatePackageRefund($userPackage, $refundMode);
            $refundAmount = $calc['refund_amount'];

            $userPackage->update([
                'status' => 'cancelled',
                'cancelled_by' => $admin->id,
                'cancelled_at' => now(),
                'cancel_reason' => $reason,
                'refund_mode' => $refundMode,
                'refund_amount' => $refundAmount,
            ]);

            $walletTx = null;
            $walletBalance = null;

            if ($refundAmount > 0) {
                $wallet = Wallet::firstOrCreate(
                    ['user_id' => $userPackage->user_id],
                    ['balance' => 0, 'frozen_balance' => 0]
                );
                /** @var Wallet $lockedWallet */
                $lockedWallet = Wallet::whereKey($wallet->id)->lockForUpdate()->firstOrFail();

                $balanceBefore = (float) $lockedWallet->balance;
                $lockedWallet->increment('balance', $refundAmount);
                $lockedWallet->refresh();
                $walletBalance = (float) $lockedWallet->balance;

                $modeLabel = $refundMode === 'full' ? 'Hoàn toàn phần' : 'Hoàn theo ngày còn lại';
                $pkgName = $userPackage->postingPackage?->name ?? 'Gói đăng bài';

                $walletTx = WalletTransaction::create([
                    'wallet_id' => $lockedWallet->id,
                    'type' => WalletTransaction::TYPE_REFUND,
                    'amount' => $refundAmount,
                    'balance_before' => $balanceBefore,
                    'balance_after' => $lockedWallet->balance,
                    'description' => "Hoàn tiền hủy {$pkgName} ({$modeLabel})",
                    'reference_type' => 'user_package',
                    'reference_id' => $userPackage->id,
                    'admin_id' => $admin->id,
                    'note' => $reason,
                    'metadata' => [
                        'user_package_id' => $userPackage->id,
                        'package_name' => $pkgName,
                        'refund_mode' => $refundMode,
                        'total_days' => $calc['total_days'],
                        'remaining_days' => $calc['remaining_days'],
                        'amount_paid' => $calc['amount_paid'],
                        'refund_amount' => $refundAmount,
                        'admin_name' => $admin->name,
                    ],
                ]);
            }

            return [
                'user_package' => $userPackage->fresh(['user', 'postingPackage', 'cancelledBy']),
                'wallet_transaction' => $walletTx?->load('admin'),
                'wallet_balance' => $walletBalance,
                'refund_calculation' => $calc,
            ];
        });
    }
}
