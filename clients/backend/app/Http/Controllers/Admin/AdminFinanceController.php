<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Models\User;
use App\Models\Wallet;
use App\Models\WalletTransaction;
use App\Services\AdminFinanceService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminFinanceController extends Controller
{
    public function __construct(
        private AdminFinanceService $financeService
    ) {
    }

    /**
     * List all deposit requests (payments) with filters and summary counts.
     */
    public function payments(Request $request): JsonResponse
    {
        $query = Payment::with(['user:id,name,email,phone', 'processedBy:id,name']);

        if ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }
        if ($request->filled('method')) {
            $query->where('method', $request->input('method'));
        }
        if ($request->filled('user_id')) {
            $query->where('user_id', (int) $request->input('user_id'));
        }
        if ($request->filled('from_date')) {
            $query->whereDate('created_at', '>=', $request->input('from_date'));
        }
        if ($request->filled('to_date')) {
            $query->whereDate('created_at', '<=', $request->input('to_date'));
        }
        if ($search = trim((string) $request->input('search', ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('transaction_id', 'like', "%{$search}%")
                    ->orWhere('admin_note', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($uq) use ($search) {
                        $uq->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%")
                            ->orWhere('phone', 'like', "%{$search}%");
                    });
            });
        }

        $perPage = min(50, max(1, (int) $request->input('per_page', 15)));
        $paginator = $query->orderByRaw("CASE WHEN status = 'pending' THEN 0 ELSE 1 END")
            ->orderBy('created_at', 'desc')
            ->paginate($perPage);

        return response()->json([
            'success' => true,
            'data' => $paginator->items(),
            'summary' => [
                'pending_count' => Payment::where('status', Payment::STATUS_PENDING)->count(),
                'completed_total' => (float) Payment::where('status', Payment::STATUS_COMPLETED)->sum('net_amount'),
            ],
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    /**
     * Approve a pending deposit request and credit customer wallet.
     */
    public function approvePayment(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'note' => 'nullable|string|max:500',
        ]);

        $payment = $this->financeService->approvePendingPayment(
            $id,
            $request->user(),
            $validated['note'] ?? null
        );

        return response()->json([
            'success' => true,
            'message' => 'Đã duyệt nạp tiền và cộng số dư vào ví khách hàng.',
            'data' => $payment,
        ]);
    }

    /**
     * Reject a pending deposit request.
     */
    public function rejectPayment(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'note' => 'required|string|min:2|max:500',
        ]);

        $payment = $this->financeService->rejectPendingPayment(
            $id,
            $request->user(),
            $validated['note']
        );

        return response()->json([
            'success' => true,
            'message' => 'Đã từ chối yêu cầu nạp tiền.',
            'data' => $payment,
        ]);
    }

    /**
     * Get single customer's financial profile (wallet, payments, wallet transactions, packages).
     */
    public function customerDetail(int $id): JsonResponse
    {
        $customer = User::with('wallet:id,user_id,balance,frozen_balance')
            ->withCount('consignments')
            ->findOrFail($id);

        $wallet = $customer->wallet ?? Wallet::firstOrCreate(
            ['user_id' => $customer->id],
            ['balance' => 0, 'frozen_balance' => 0]
        );

        $payments = Payment::with('processedBy:id,name')
            ->where('user_id', $customer->id)
            ->orderBy('created_at', 'desc')
            ->limit(25)
            ->get();

        $walletTransactions = WalletTransaction::with('admin:id,name')
            ->where('wallet_id', $wallet->id)
            ->orderBy('created_at', 'desc')
            ->orderBy('id', 'desc')
            ->limit(30)
            ->get();

        $packages = $customer->userPackages()
            ->with(['postingPackage:id,name,duration_months,price,post_limit', 'cancelledBy:id,name'])
            ->orderBy('created_at', 'desc')
            ->get()
            ->map(function ($pkg) {
                $preview = $this->financeService->calculatePackageRefund($pkg, 'prorated');
                return array_merge($pkg->toArray(), [
                    'total_days' => $preview['total_days'],
                    'remaining_days' => $preview['remaining_days'],
                    'prorated_refund_preview' => $preview['prorated_amount'],
                ]);
            });

        return response()->json([
            'success' => true,
            'data' => [
                'customer' => $customer,
                'wallet' => $wallet,
                'payments' => $payments,
                'wallet_transactions' => $walletTransactions,
                'user_packages' => $packages,
            ],
        ]);
    }

    /**
     * Manually top up a customer's wallet.
     */
    public function topupCustomer(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'amount' => 'required|numeric|min:1000|max:500000000',
            'note' => 'required|string|min:2|max:500',
        ]);

        $customer = User::findOrFail($id);

        $result = $this->financeService->topupCustomerWallet(
            $customer,
            $request->user(),
            (float) $validated['amount'],
            $validated['note']
        );

        return response()->json([
            'success' => true,
            'message' => 'Đã cộng tiền vào ví khách hàng thành công.',
            'data' => $result,
        ]);
    }

    /**
     * Global wallet transactions ledger for admin financial transparency.
     */
    public function transactions(Request $request): JsonResponse
    {
        $query = WalletTransaction::with(['wallet.user:id,name,email,phone', 'admin:id,name']);

        if ($request->filled('type')) {
            $query->where('type', $request->input('type'));
        }
        if ($request->filled('user_id')) {
            $userId = (int) $request->input('user_id');
            $query->whereHas('wallet', fn($wq) => $wq->where('user_id', $userId));
        }
        if ($request->filled('from_date')) {
            $query->whereDate('created_at', '>=', $request->input('from_date'));
        }
        if ($request->filled('to_date')) {
            $query->whereDate('created_at', '<=', $request->input('to_date'));
        }
        if ($search = trim((string) $request->input('search', ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('description', 'like', "%{$search}%")
                    ->orWhere('note', 'like', "%{$search}%")
                    ->orWhereHas('wallet.user', function ($uq) use ($search) {
                        $uq->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%")
                            ->orWhere('phone', 'like', "%{$search}%");
                    });
            });
        }

        $perPage = min(50, max(1, (int) $request->input('per_page', 15)));
        $paginator = $query->orderBy('created_at', 'desc')->orderBy('id', 'desc')->paginate($perPage);

        return response()->json([
            'success' => true,
            'data' => $paginator->items(),
            'summary' => [
                'total_deposits' => (float) WalletTransaction::whereIn('type', [
                    WalletTransaction::TYPE_DEPOSIT,
                    WalletTransaction::TYPE_ADMIN_TOPUP,
                ])->sum('amount'),
                'total_admin_topups' => (float) WalletTransaction::where('type', WalletTransaction::TYPE_ADMIN_TOPUP)->sum('amount'),
                'total_purchases' => (float) abs(WalletTransaction::where('type', WalletTransaction::TYPE_PURCHASE)->sum('amount')),
                'total_refunds' => (float) WalletTransaction::where('type', WalletTransaction::TYPE_REFUND)->sum('amount'),
            ],
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }
}
