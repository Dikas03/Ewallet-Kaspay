<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Tabel users
        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('phone')->unique();
            $table->string('password');
            $table->string('pin'); // 6 digit PIN (hashed)
            $table->boolean('is_verified')->default(false);
            $table->timestamp('email_verified_at')->nullable();
            $table->rememberToken();
            $table->timestamps();
        });

        // Tabel wallets
        Schema::create('wallets', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->onDelete('cascade');
            $table->string('wallet_address')->unique(); // Format: 0x + 40 hex chars
            $table->decimal('balance', 15, 2)->default(0.00);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        // Tabel blocks (inti blockchain)
        Schema::create('blocks', function (Blueprint $table) {
            $table->id();
            $table->integer('index')->unique();
            $table->string('timestamp');
            $table->longText('data');           // JSON data transaksi
            $table->string('previous_hash', 64);
            $table->bigInteger('nonce');
            $table->string('hash', 64)->unique();
            $table->boolean('is_valid')->default(true);
            $table->timestamps();
        });

        // Tabel transactions
        Schema::create('transactions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('sender_id')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('receiver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->decimal('amount', 15, 2);
            $table->enum('type', ['TRANSFER', 'TOP_UP', 'WITHDRAW', 'PAYMENT']);
            $table->string('description')->nullable();
            $table->enum('status', ['PENDING', 'SUCCESS', 'FAILED'])->default('PENDING');
            $table->foreignId('block_id')->nullable()->constrained('blocks')->nullOnDelete();
            $table->string('transaction_hash', 64)->unique();
            $table->timestamps();
        });

        // Tabel personal_access_tokens (Sanctum)
        Schema::create('personal_access_tokens', function (Blueprint $table) {
            $table->id();
            $table->morphs('tokenable');
            $table->string('name');
            $table->string('token', 64)->unique();
            $table->text('abilities')->nullable();
            $table->timestamp('last_used_at')->nullable();
            $table->timestamp('expires_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('transactions');
        Schema::dropIfExists('blocks');
        Schema::dropIfExists('wallets');
        Schema::dropIfExists('users');
        Schema::dropIfExists('personal_access_tokens');
    }
};
