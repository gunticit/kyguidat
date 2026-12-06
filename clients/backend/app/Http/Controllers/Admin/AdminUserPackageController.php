<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\UserPackage;
use App\Services\AdminFinanceService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminUserPackageController extends Controller
{
    public function __construct(
        private AdminFinanceService $financeService
    ) {
    }

    /**
     * List all customer package subscriptions with refund preview metadata.
     */
    public function index(Request $request): JsonResponse
    {
        $query = UserPackage::with([
            'user:id,name,email,phone',
            'postingPackage:id,name,duration_months,price,post_limit',
            'cancelledBy:id,name',
        ]);

        if ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }
        if ($request->filled('user_id')) {
            $query->where('user_id', (int) $request->input('user_id'));
        }
        if ($request->filled('posting_package_id')) {
            $query->where('posting_package_id', (int) $request->input('posting_package_id'));
        }
        if ($search = trim((string) $request->input('search', ''))) {
            $query->where(function ($q) use ($search) {
                $q->where('transaction_id', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($uq) use ($search) {
                        $uq->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%")
                            ->orWhere('phone', 'like', "%{$search}%");
                    })
                    ->orWhereHas('postingPackage', function ($pq) use ($search) {
                        $pq->where('name', 'like', "%{$search}%");
                    });
            });
        }

        $perPage = min(50, max(1, (int) $request->input('per_page', 15)));
        $paginator = $query->orderByRaw("CASE WHEN status = 'active' THEN 0 ELSE 1 END")
            ->orderBy('created_at', 'desc')
            ->paginate($perPage);

        $items = collect($paginator->items())->map(function (UserPackage $pkg) {
            $preview = $this->financeService->calculatePackageRefund($pkg, 'prorated');
            return array_merge($pkg->toArray(), [
                'is_currently_active' => $pkg->isActive(),
                'total_days' => $preview['total_days'],
                'remaining_days' => $preview['remaining_days'],
                'remaining_posts' => $pkg->remaining_posts,
                'prorated_refund_preview' => $preview['prorated_amount'],
            ]);
        });

        return response()->json([
            'success' => true,
            'data' => $items,
            'summary' => [
                'active_count' => UserPackage::where('status', 'active')->where('expires_at', '>', now())->count(),
                'cancelled_count' => UserPackage::where('status', 'cancelled')->count(),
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
     * Cancel a customer's package with refund option: full | prorated | none.
     */
    public function cancel(Request $request, int $id): JsonResponse
    {
        $validated = $request->validate([
            'refund_mode' => 'required|in:full,prorated,none',
            'reason' => 'required|string|min:2|max:500',
        ]);

        $result = $this->financeService->cancelUserPackage(
            $id,
            $request->user(),
            $validated['refund_mode'],
            $validated['reason']
        );

        return response()->json([
            'success' => true,
            'message' => 'Đã hủy gói đăng bài của khách hàng.',
            'data' => $result,
        ]);
    }
}
