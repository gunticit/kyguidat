<?php

namespace App\Services;

use App\Models\User;
use App\Models\Payment;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Pagination\LengthAwarePaginator;

class PaymentService
{
    /**
     * Get list of payments
     */
    public function getList(User $user, array $filters = []): LengthAwarePaginator
    {
        $query = $user->payments();

        if (isset($filters['status'])) {
            $query->where('status', $filters['status']);
        }

        if (isset($filters['method'])) {
            $query->where('method', $filters['method']);
        }

        if (isset($filters['from_date'])) {
            $query->whereDate('created_at', '>=', $filters['from_date']);
        }

        if (isset($filters['to_date'])) {
            $query->whereDate('created_at', '<=', $filters['to_date']);
        }

        return $query->orderBy('created_at', 'desc')->paginate($filters['per_page'] ?? 15);
    }

    /**
     * Get payment by ID
     */
    public function getById(User $user, int $id): ?Payment
    {
        return $user->payments()->find($id);
    }

    /**
     * Create bank transfer request
     */
    public function createBankTransfer(User $user, array $data): array
    {
        $transactionId = $this->generateTransactionId();
        $amount = $data['amount'];

        $payment = $user->payments()->create([
            'transaction_id' => $transactionId,
            'method' => $data['method'] ?? Payment::METHOD_BANK_TRANSFER,
            'amount' => $amount,
            'fee' => 0,
            'net_amount' => $amount,
            'status' => Payment::STATUS_PENDING,
            'expired_at' => now()->addHours(24),
        ]);

        return [
            'payment' => $payment,
            'bank_info' => [
                'bank_name' => config('payment.bank_name'),
                'account_number' => config('payment.bank_account_number'),
                'account_name' => config('payment.bank_account_name'),
                'branch' => config('payment.bank_branch'),
                'transfer_content' => $transactionId,
                'amount' => $amount,
            ],
        ];
    }

    /**
     * Process successful payment atomically (idempotent via row lock).
     */
    public function processSuccessfulPayment(Payment $payment, ?User $admin = null, ?string $adminNote = null): Payment
    {
        return DB::transaction(function () use ($payment, $admin, $adminNote) {
            /** @var Payment $lockedPayment */
            $lockedPayment = Payment::whereKey($payment->id)->lockForUpdate()->firstOrFail();

            if ($lockedPayment->status === Payment::STATUS_COMPLETED) {
                return $lockedPayment;
            }

            $lockedPayment->update([
                'status' => Payment::STATUS_COMPLETED,
                'paid_at' => now(),
                'processed_by' => $admin?->id ?? $lockedPayment->processed_by,
                'processed_at' => $admin ? now() : $lockedPayment->processed_at,
                'admin_note' => $adminNote ?? $lockedPayment->admin_note,
            ]);

            $wallet = Wallet::firstOrCreate(
                ['user_id' => $lockedPayment->user_id],
                ['balance' => 0, 'frozen_balance' => 0]
            );
            /** @var Wallet $lockedWallet */
            $lockedWallet = Wallet::whereKey($wallet->id)->lockForUpdate()->firstOrFail();

            $balanceBefore = (float) $lockedWallet->balance;
            $lockedWallet->increment('balance', $lockedPayment->net_amount);
            $lockedWallet->refresh();

            $description = $admin
                ? 'Admin duyệt nạp tiền (' . strtoupper($lockedPayment->method) . ') - ' . $lockedPayment->transaction_id
                : 'Nạp tiền qua ' . strtoupper($lockedPayment->method);

            WalletTransaction::create([
                'wallet_id' => $lockedWallet->id,
                'type' => WalletTransaction::TYPE_DEPOSIT,
                'amount' => $lockedPayment->net_amount,
                'balance_before' => $balanceBefore,
                'balance_after' => $lockedWallet->balance,
                'description' => $description,
                'reference_type' => 'payment',
                'reference_id' => $lockedPayment->id,
                'admin_id' => $admin?->id,
                'note' => $adminNote,
                'metadata' => [
                    'transaction_id' => $lockedPayment->transaction_id,
                    'method' => $lockedPayment->method,
                ],
            ]);

            return $lockedPayment->fresh(['user', 'processedBy']);
        });
    }

    /**
     * Generate unique transaction ID
     */
    public function generateTransactionId(): string
    {
        $transactionId = 'TXN' . date('YmdHis') . strtoupper(Str::random(4));
        
        while (Payment::where('transaction_id', $transactionId)->exists()) {
            $transactionId = 'TXN' . date('YmdHis') . strtoupper(Str::random(4));
        }

        return $transactionId;
    }
}
