<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        if (Schema::hasTable('payments')) {
            DB::statement("ALTER TABLE payments MODIFY COLUMN `method` ENUM('vnpay', 'momo', 'bank_transfer', 'sepay', 'admin_manual') NOT NULL");

            Schema::table('payments', function (Blueprint $table) {
                if (!Schema::hasColumn('payments', 'processed_by')) {
                    $table->unsignedBigInteger('processed_by')->nullable()->after('expired_at');
                    $table->foreign('processed_by')->references('id')->on('users')->nullOnDelete();
                }
                if (!Schema::hasColumn('payments', 'processed_at')) {
                    $table->timestamp('processed_at')->nullable()->after('processed_by');
                }
                if (!Schema::hasColumn('payments', 'admin_note')) {
                    $table->string('admin_note', 500)->nullable()->after('processed_at');
                }
            });
        }

        if (Schema::hasTable('wallet_transactions')) {
            DB::statement("ALTER TABLE wallet_transactions MODIFY COLUMN `type` ENUM('deposit', 'withdraw', 'consignment', 'refund', 'purchase', 'admin_topup') NOT NULL");

            Schema::table('wallet_transactions', function (Blueprint $table) {
                if (!Schema::hasColumn('wallet_transactions', 'admin_id')) {
                    $table->unsignedBigInteger('admin_id')->nullable()->after('reference_id');
                    $table->foreign('admin_id')->references('id')->on('users')->nullOnDelete();
                }
                if (!Schema::hasColumn('wallet_transactions', 'note')) {
                    $table->string('note', 500)->nullable()->after('admin_id');
                }
                if (!Schema::hasColumn('wallet_transactions', 'metadata')) {
                    $table->json('metadata')->nullable()->after('note');
                }
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('wallet_transactions')) {
            Schema::table('wallet_transactions', function (Blueprint $table) {
                if (Schema::hasColumn('wallet_transactions', 'admin_id')) {
                    try {
                        $table->dropForeign(['admin_id']);
                    } catch (\Throwable $e) {
                    }
                    $table->dropColumn('admin_id');
                }
                foreach (['note', 'metadata'] as $col) {
                    if (Schema::hasColumn('wallet_transactions', $col)) {
                        $table->dropColumn($col);
                    }
                }
            });
        }

        if (Schema::hasTable('payments')) {
            Schema::table('payments', function (Blueprint $table) {
                if (Schema::hasColumn('payments', 'processed_by')) {
                    try {
                        $table->dropForeign(['processed_by']);
                    } catch (\Throwable $e) {
                    }
                    $table->dropColumn('processed_by');
                }
                foreach (['processed_at', 'admin_note'] as $col) {
                    if (Schema::hasColumn('payments', $col)) {
                        $table->dropColumn($col);
                    }
                }
            });
        }
    }
};
