<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Block extends Model
{
    protected $fillable = [
        'index',
        'timestamp',
        'data',
        'previous_hash',
        'nonce',
        'hash',
        'is_valid',
    ];

    protected $casts = [
        'is_valid' => 'boolean',
        'nonce'    => 'integer',
        'index'    => 'integer',
    ];

    /**
     * Decode data JSON menjadi array
     */
    public function getDecodedDataAttribute(): array
    {
        return json_decode($this->data, true) ?? [];
    }
}
