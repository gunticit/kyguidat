<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        if (Schema::hasTable('user_packages')) {
            Schema::table('user_packages', function (Blueprint $table) {
                if (!Schema::hasColumn('user_packages', 'cancelled_by')) {
                    $table->unsignedBigInteger('cancelled_by')->nullable()->after('transaction_id');
                    $table->foreign('cancelled_by')->references('id')->on('users')->nullOnDelete();
                }
                if (!Schema::hasColumn('user_packages', 'cancelled_at')) {
                    $table->timestamp('cancelled_at')->nullable()->after('cancelled_by');
                }
                if (!Schema::hasColumn('user_packages', 'cancel_reason')) {
                    $table->string('cancel_reason', 500)->nullable()->after('cancelled_at');
                }
                if (!Schema::hasColumn('user_packages', 'refund_mode')) {
                    $table->enum('refund_mode', ['none', 'prorated', 'full'])->nullable()->after('cancel_reason');
                }
                if (!Schema::hasColumn('user_packages', 'refund_amount')) {
                    $table->decimal('refund_amount', 15, 2)->nullable()->after('refund_mode');
                }
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('user_packages')) {
            Schema::table('user_packages', function (Blueprint $table) {
                if (Schema::hasColumn('user_packages', 'cancelled_by')) {
                    try {
                        $table->dropForeign(['cancelled_by']);
                    } catch (\Throwable $e) {
                    }
                    $table->dropColumn('cancelled_by');
                }
                foreach (['cancelled_at', 'cancel_reason', 'refund_mode', 'refund_amount'] as $col) {
                    if (Schema::hasColumn('user_packages', $col)) {
                        $table->dropColumn($col);
                    }
                }
            });
        }
    }
};
