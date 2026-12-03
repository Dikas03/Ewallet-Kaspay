<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Transaction extends Model
{
    protected $fillable = [
        'sender_id',
        'receiver_id',
        'amount',
        'type',
        'description',
        'status',
        'block_id',
        'transaction_hash',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
    ];

    // Tipe transaksi
    const TYPE_TRANSFER  = 'TRANSFER';
    const TYPE_TOP_UP    = 'TOP_UP';
    const TYPE_WITHDRAW  = 'WITHDRAW';
    const TYPE_PAYMENT   = 'PAYMENT';

    // Status transaksi
    const STATUS_PENDING  = 'PENDING';
    const STATUS_SUCCESS  = 'SUCCESS';
    const STATUS_FAILED   = 'FAILED';

    public function sender(): BelongsTo
    {
        return $this->belongsTo(User::class, 'sender_id');
    }

    public function receiver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'receiver_id');
    }

    public function block(): BelongsTo
    {
        return $this->belongsTo(Block::class);
    }
}
