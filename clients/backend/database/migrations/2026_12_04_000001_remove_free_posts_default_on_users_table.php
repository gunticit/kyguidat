<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->integer('free_posts_remaining')->default(0)->change();
        });

        DB::table('users')
            ->where('free_posts_remaining', '>', 0)
            ->update(['free_posts_remaining' => 0]);
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->integer('free_posts_remaining')->default(3)->change();
        });
    }
};
