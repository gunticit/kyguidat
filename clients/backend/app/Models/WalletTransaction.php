<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class WalletTransaction extends Model
{
    use HasFactory;

    protected $fillable = [
        'wallet_id',
        'type',
        'amount',
        'balance_before',
        'balance_after',
        'description',
        'reference_type',
        'reference_id',
        'admin_id',
        'note',
        'metadata',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'balance_before' => 'decimal:2',
        'balance_after' => 'decimal:2',
        'metadata' => 'array',
    ];

    const TYPE_DEPOSIT = 'deposit';
    const TYPE_WITHDRAW = 'withdraw';
    const TYPE_CONSIGNMENT = 'consignment';
    const TYPE_REFUND = 'refund';
    const TYPE_PURCHASE = 'purchase';
    const TYPE_ADMIN_TOPUP = 'admin_topup';

    /**
     * Get parent wallet
     */
    public function wallet()
    {
        return $this->belongsTo(Wallet::class);
    }

    /**
     * Get admin who initiated/approved the transaction
     */
    public function admin()
    {
        return $this->belongsTo(User::class, 'admin_id');
    }
}
