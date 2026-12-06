<?php

namespace App\Http\Controllers;

use App\Models\PostingPackage;
use App\Models\UserPackage;
use App\Models\WalletTransaction;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Carbon\Carbon;

class PostingPackageController extends Controller
{
    /**
     * Lấy danh sách các gói đăng bài
     */
    public function index()
    {
        $packages = PostingPackage::active()
            ->ordered()
            ->get()
            ->map(function ($package) {
                return [
                    'id' => $package->id,
                    'name' => $package->name,
                    'slug' => $package->slug,
                    'description' => $package->description,
                    'duration_months' => $package->duration_months,
                    'price' => (float) $package->price,
                    'original_price' => $package->original_price !== null ? (float) $package->original_price : null,
                    'formatted_price' => $package->formatted_price,
                    'formatted_original_price' => $package->formatted_original_price,
                    'discount_percentage' => $package->discount_percentage,
                    'post_limit' => $package->post_limit,
                    'featured_posts' => $package->featured_posts,
                    'priority_support' => $package->priority_support,
                    'features' => $package->features,
                    'is_popular' => $package->is_popular,
                ];
            });

        return response()->json([
            'success' => true,
            'data' => $packages,
        ]);
    }

    /**
     * Chi tiết gói đăng bài
     */
    public function show($id)
    {
        $package = PostingPackage::active()->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $package->id,
                'name' => $package->name,
                'slug' => $package->slug,
                'description' => $package->description,
                'duration_months' => $package->duration_months,
                'price' => (float) $package->price,
                'original_price' => $package->original_price !== null ? (float) $package->original_price : null,
                'formatted_price' => $package->formatted_price,
                'formatted_original_price' => $package->formatted_original_price,
                'discount_percentage' => $package->discount_percentage,
                'post_limit' => $package->post_limit,
                'featured_posts' => $package->featured_posts,
                'priority_support' => $package->priority_support,
                'features' => $package->features,
                'is_popular' => $package->is_popular,
            ],
        ]);
    }

    /**
     * Mua gói đăng bài bằng ví
     */
    public function purchaseWithWallet(Request $request)
    {
        $request->validate([
            'package_id' => 'required|exists:posting_packages,id',
        ]);

        $user = $request->user();
        $package = PostingPackage::active()->findOrFail($request->package_id);
        $wallet = $user->wallet;

        if (!$wallet || (float) $wallet->balance < (float) $package->price) {
            return response()->json([
                'success' => false,
                'message' => 'Số dư ví không đủ để mua gói này',
                'required_amount' => (float) $package->price,
                'current_balance' => $wallet ? (float) $wallet->balance : 0,
            ], 400);
        }

        try {
            DB::beginTransaction();

            $lockedWallet = \App\Models\Wallet::whereKey($wallet->id)->lockForUpdate()->firstOrFail();
            if ((float) $lockedWallet->balance < (float) $package->price) {
                DB::rollBack();
                return response()->json([
                    'success' => false,
                    'message' => 'Số dư ví không đủ để mua gói này',
                    'required_amount' => (float) $package->price,
                    'current_balance' => (float) $lockedWallet->balance,
                ], 400);
            }

            $balanceBefore = (float) $lockedWallet->balance;
            $lockedWallet->decrement('balance', $package->price);
            $lockedWallet->refresh();

            // Tạo giao dịch ví
            WalletTransaction::create([
                'wallet_id' => $lockedWallet->id,
                'type' => 'purchase',
                'amount' => -(float) $package->price,
                'balance_before' => $balanceBefore,
                'balance_after' => $lockedWallet->balance,
                'description' => "Mua {$package->name}",
                'reference_type' => 'user_package',
            ]);

            // Stack với BẤT KỲ gói nào đã thanh toán và còn hạn — bất kể posting_package_id.
            // Chỉ cộng thời gian; số bài đăng (total_posts_allowed) giữ nguyên.
            $activePackage = $user->userPackages()
                ->where('payment_status', 'paid')
                ->where('expires_at', '>', now())
                ->orderBy('expires_at', 'desc')
                ->first();

            if ($activePackage) {
                // Cộng dồn duration từ expires_at hiện tại. Dùng ->copy() tránh mutate Carbon gốc.
                $base = $activePackage->expires_at instanceof Carbon
                    ? $activePackage->expires_at->copy()
                    : Carbon::parse($activePackage->expires_at);
                $newExpiresAt = $base->addMonths((int) $package->duration_months);

                // Lấy số lượng bài đăng lớn nhất (max) giữa gói hiện tại và gói mới mua. Nếu một trong hai không giới hạn (-1), kết quả là -1.
                $currentAllowed = $activePackage->total_posts_allowed ?? ($activePackage->postingPackage->post_limit ?? -1);
                $newLimit = $package->post_limit;

                if ($currentAllowed === -1 || $newLimit === -1) {
                    $newTotalAllowed = -1;
                } else {
                    $newTotalAllowed = max($currentAllowed, $newLimit);
                }

                $activePackage->update([
                    'expires_at' => $newExpiresAt,
                    'amount_paid' => $activePackage->amount_paid + $package->price,
                    'total_posts_allowed' => $newTotalAllowed,
                    'status' => 'active',
                ]);

                $userPackage = $activePackage;
            } else {
                // Tạo gói mới
                $userPackage = UserPackage::create([
                    'user_id' => $user->id,
                    'posting_package_id' => $package->id,
                    'amount_paid' => $package->price,
                    'started_at' => now(),
                    'expires_at' => now()->addMonths($package->duration_months),
                    'total_posts_allowed' => $package->post_limit,
                    'status' => 'active',
                    'payment_status' => 'paid',
                    'payment_method' => 'wallet',
                    'transaction_id' => 'WL' . time() . rand(1000, 9999),
                ]);
            }

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'Mua gói thành công',
                'data' => [
                    'user_package' => $userPackage->load('postingPackage'),
                    'wallet_balance' => (float) $lockedWallet->balance,
                ],
            ]);
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Có lỗi xảy ra khi mua gói: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Lấy gói đăng bài hiện tại của user
     */
    public function myPackages(Request $request)
    {
        $user = $request->user();

        $packages = $user->userPackages()
            ->with('postingPackage')
            ->orderBy('created_at', 'desc')
            ->get()
            ->map(function ($userPackage) {
                return [
                    'id' => $userPackage->id,
                    'package_name' => $userPackage->postingPackage->name,
                    'duration_months' => $userPackage->postingPackage->duration_months,
                    'amount_paid' => $userPackage->amount_paid,
                    'started_at' => $userPackage->started_at->format('d/m/Y'),
                    'expires_at' => $userPackage->expires_at->format('d/m/Y'),
                    'remaining_days' => $userPackage->remaining_days,
                    'posts_used' => $userPackage->posts_used,
                    'remaining_posts' => $userPackage->remaining_posts,
                    'status' => $userPackage->status,
                    'payment_status' => $userPackage->payment_status,
                    'is_active' => $userPackage->isActive(),
                    'payment_method' => $userPackage->payment_method,
                ];
            });

        $activePackage = $packages->firstWhere('is_active', true);

        return response()->json([
            'success' => true,
            'data' => [
                'packages' => $packages,
                'active_package' => $activePackage,
                'has_active_package' => !is_null($activePackage),
            ],
        ]);
    }

    /**
     * Lấy gói active hiện tại của user
     */
    public function currentPackage(Request $request)
    {
        $user = $request->user();

        $activePackage = $user->userPackages()
            ->with('postingPackage')
            ->active()
            ->first();

        $packageData = null;
        if ($activePackage) {
            $packageData = [
                'id' => $activePackage->id,
                'package_name' => $activePackage->postingPackage->name,
                'duration_months' => $activePackage->postingPackage->duration_months,
                'started_at' => $activePackage->started_at->format('d/m/Y'),
                'expires_at' => $activePackage->expires_at->format('d/m/Y'),
                'remaining_days' => $activePackage->remaining_days,
                'remaining_posts' => $activePackage->remaining_posts,
                'can_create_post' => $activePackage->canCreatePost(),
            ];
        }

        return response()->json([
            'success' => true,
            'data' => $packageData,
            'free_posts_remaining' => 0,
            'can_post' => (bool) ($activePackage && $activePackage->canCreatePost()),
        ]);
    }
}
