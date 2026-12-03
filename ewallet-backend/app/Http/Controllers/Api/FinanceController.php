<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Services\BlockchainService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class FinanceController extends Controller
{
    public function __construct(private BlockchainService $blockchain) {}

    /**
     * Pastikan tabel financial_products tersedia di MySQL
     */
    private function ensureTableExists(): void
    {
        DB::statement("
            CREATE TABLE IF NOT EXISTS financial_products (
                id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                user_id BIGINT UNSIGNED NOT NULL,
                category ENUM('SAVINGS', 'LOAN', 'DEPOSIT') NOT NULL,
                title VARCHAR(120) NOT NULL,
                principal_amount DECIMAL(15,2) NOT NULL,
                current_amount DECIMAL(15,2) NOT NULL,
                interest_rate DECIMAL(5,2) DEFAULT 0.00,
                tenor_months INT NULL,
                maturity_date DATE NULL,
                status ENUM('ACTIVE', 'PAID', 'WITHDRAWN') DEFAULT 'ACTIVE',
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            ) ENGINE=InnoDB
        ");
    }

    /**
     * Ambil daftar Tabungan, Pinjaman, dan Deposito milik user
     */
    public function index(Request $request): JsonResponse
    {
        $this->ensureTableExists();

        $items = DB::table('financial_products')
            ->where('user_id', $request->user()->id)
            ->orderByDesc('id')
            ->get();

        $savingsTotal = $items->where('category', 'SAVINGS')->where('status', 'ACTIVE')->sum('current_amount');
        $loanTotal    = $items->where('category', 'LOAN')->where('status', 'ACTIVE')->sum('current_amount');
        $depositTotal = $items->where('category', 'DEPOSIT')->where('status', 'ACTIVE')->sum('principal_amount');

        return response()->json([
            'summary' => [
                'savings_total' => $savingsTotal,
                'loan_total'    => $loanTotal,
                'deposit_total' => $depositTotal,
            ],
            'items' => $items,
        ]);
    }

    /**
     * Buat Tabungan baru / Ajukan Pinjaman / Buka Deposito
     */
    public function store(Request $request): JsonResponse
    {
        $this->ensureTableExists();

        $request->validate([
            'category'     => 'required|in:SAVINGS,LOAN,DEPOSIT',
            'title'        => 'required|string|max:120',
            'amount'       => 'required|numeric|min:10000',
            'tenor_months' => 'nullable|integer|min:1|max:36',
            'pin'          => 'required|digits:6',
        ]);

        $user = $request->user();
        if (! Hash::check($request->pin, $user->pin)) {
            return response()->json(['message' => 'PIN salah'], 403);
        }

        $wallet   = $user->wallet;
        $category = $request->category;
        $amount   = (float) $request->amount;
        $tenor    = $request->input('tenor_months');

        if (in_array($category, ['SAVINGS', 'DEPOSIT'], true) && $wallet->balance < $amount) {
            return response()->json(['message' => 'Saldo utama tidak mencukupi'], 400);
        }

        $interestRate = match ($category) {
            'SAVINGS' => 2.50,
            'LOAN'    => 1.50,
            'DEPOSIT' => match ((int) ($tenor ?? 3)) {
                1       => 4.00,
                3       => 4.75,
                6       => 5.50,
                default => 6.25,
            },
        };

        $currentAmount = $category === 'LOAN'
            ? round($amount + ($amount * ($interestRate / 100) * ($tenor ?? 3)), 2)
            : $amount;

        $maturityDate = $tenor ? now()->addMonths((int) $tenor)->toDateString() : null;

        return DB::transaction(function () use ($user, $wallet, $category, $request, $amount, $currentAmount, $interestRate, $tenor, $maturityDate) {
            if ($category === 'LOAN') {
                $wallet->increment('balance', $amount);
                $txType = Transaction::TYPE_TOP_UP;
                $desc   = "Pencairan Pinjaman: {$request->title} ({$tenor} bulan)";
                $senderId   = null;
                $receiverId = $user->id;
            } else {
                $wallet->decrement('balance', $amount);
                $txType = Transaction::TYPE_PAYMENT;
                $prefix = $category === 'SAVINGS' ? 'Setor Tabungan' : 'Buka Deposito';
                $desc   = "{$prefix}: {$request->title}";
                $senderId   = $user->id;
                $receiverId = null;
            }

            $productId = DB::table('financial_products')->insertGetId([
                'user_id'          => $user->id,
                'category'         => $category,
                'title'            => $request->title,
                'principal_amount' => $amount,
                'current_amount'   => $currentAmount,
                'interest_rate'    => $interestRate,
                'tenor_months'     => $tenor,
                'maturity_date'    => $maturityDate,
                'status'           => 'ACTIVE',
                'created_at'       => now(),
                'updated_at'       => now(),
            ]);

            $txData = [
                'type'          => $txType,
                'finance_type'  => $category,
                'product_id'    => $productId,
                'title'         => $request->title,
                'sender_id'     => $senderId,
                'receiver_id'   => $receiverId,
                'amount'        => $amount,
                'interest_rate' => $interestRate,
                'tenor_months'  => $tenor,
                'description'   => $desc,
            ];

            $block  = $this->blockchain->addBlock($txData);
            $txHash = hash('sha256', json_encode($txData) . now()->toISOString());

            Transaction::create([
                'sender_id'        => $senderId,
                'receiver_id'      => $receiverId,
                'amount'           => $amount,
                'type'             => $txType,
                'description'      => $desc,
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            $product = DB::table('financial_products')->where('id', $productId)->first();

            return response()->json([
                'message'     => match ($category) {
                    'SAVINGS' => 'Tabungan berhasil dibuat',
                    'LOAN'    => 'Pinjaman disetujui & langsung cair ke saldo',
                    'DEPOSIT' => 'Deposito berhasil dibuka',
                },
                'product'     => $product,
                'new_balance' => $wallet->fresh()->balance,
            ], 201);
        });
    }

    /**
     * Aksi produk keuangan: setor/tarik tabungan, bayar pinjaman, atau cairkan deposito
     */
    public function action(Request $request, int $id): JsonResponse
    {
        $this->ensureTableExists();

        $request->validate([
            'action' => 'required|in:topup,withdraw,repay',
            'amount' => 'nullable|numeric|min:1000',
            'pin'    => 'required|digits:6',
        ]);

        $user = $request->user();
        if (! Hash::check($request->pin, $user->pin)) {
            return response()->json(['message' => 'PIN salah'], 403);
        }

        $product = DB::table('financial_products')
            ->where('id', $id)
            ->where('user_id', $user->id)
            ->first();

        if (! $product || $product->status !== 'ACTIVE') {
            return response()->json(['message' => 'Produk keuangan tidak ditemukan atau sudah selesai'], 404);
        }

        $wallet = $user->wallet;
        $action = $request->action;

        return DB::transaction(function () use ($request, $user, $wallet, $product, $action) {
            if ($product->category === 'SAVINGS' && $action === 'topup') {
                $amount = (float) ($request->amount ?? 0);
                if ($amount < 10000) {
                    return response()->json(['message' => 'Minimal setor Rp 10.000'], 422);
                }
                if ($wallet->balance < $amount) {
                    return response()->json(['message' => 'Saldo utama tidak mencukupi'], 400);
                }
                $wallet->decrement('balance', $amount);
                DB::table('financial_products')->where('id', $product->id)->update([
                    'current_amount' => $product->current_amount + $amount,
                    'updated_at'     => now(),
                ]);
                $txType     = Transaction::TYPE_PAYMENT;
                $desc       = "Tambah Tabungan: {$product->title}";
                $senderId   = $user->id;
                $receiverId = null;
                $msg        = 'Setor tabungan berhasil';
            } elseif ($product->category === 'SAVINGS' && $action === 'withdraw') {
                $amount = (float) ($request->amount ?? $product->current_amount);
                if ($amount <= 0 || $amount > $product->current_amount) {
                    return response()->json(['message' => 'Nominal melebihi saldo tabungan'], 400);
                }
                $remaining = $product->current_amount - $amount;
                $wallet->increment('balance', $amount);
                DB::table('financial_products')->where('id', $product->id)->update([
                    'current_amount' => $remaining,
                    'status'         => $remaining <= 0 ? 'WITHDRAWN' : 'ACTIVE',
                    'updated_at'     => now(),
                ]);
                $txType     = Transaction::TYPE_TOP_UP;
                $desc       = "Tarik Tabungan: {$product->title}";
                $senderId   = null;
                $receiverId = $user->id;
                $msg        = 'Dana tabungan berhasil dicairkan ke saldo utama';
            } elseif ($product->category === 'LOAN' && $action === 'repay') {
                $amount = (float) ($request->amount ?? $product->current_amount);
                if ($amount > $product->current_amount) {
                    $amount = (float) $product->current_amount;
                }
                if ($wallet->balance < $amount) {
                    return response()->json(['message' => 'Saldo utama tidak mencukupi'], 400);
                }
                $remaining = $product->current_amount - $amount;
                $wallet->decrement('balance', $amount);
                DB::table('financial_products')->where('id', $product->id)->update([
                    'current_amount' => $remaining,
                    'status'         => $remaining <= 0 ? 'PAID' : 'ACTIVE',
                    'updated_at'     => now(),
                ]);
                $txType     = Transaction::TYPE_PAYMENT;
                $desc       = "Bayar Pinjaman: {$product->title}";
                $senderId   = $user->id;
                $receiverId = null;
                $msg        = $remaining <= 0 ? 'Pinjaman berhasil dilunasi!' : 'Pembayaran cicilan berhasil';
            } elseif ($product->category === 'DEPOSIT' && $action === 'withdraw') {
                $tenor  = (int) ($product->tenor_months ?? 3);
                $bonus  = round($product->principal_amount * ($product->interest_rate / 100) * ($tenor / 12), 2);
                $amount = $product->principal_amount + $bonus;
                $wallet->increment('balance', $amount);
                DB::table('financial_products')->where('id', $product->id)->update([
                    'current_amount' => 0,
                    'status'         => 'WITHDRAWN',
                    'updated_at'     => now(),
                ]);
                $txType     = Transaction::TYPE_TOP_UP;
                $desc       = "Pencairan Deposito: {$product->title} (+Bunga)";
                $senderId   = null;
                $receiverId = $user->id;
                $msg        = 'Deposito & imbal hasil berhasil dicairkan ke saldo utama';
            } else {
                return response()->json(['message' => 'Aksi tidak valid untuk produk ini'], 422);
            }

            $txData = [
                'type'         => $txType,
                'finance_type' => $product->category,
                'action'       => $action,
                'product_id'   => $product->id,
                'sender_id'    => $senderId,
                'receiver_id'  => $receiverId,
                'amount'       => $amount,
                'description'  => $desc,
            ];

            $block  = $this->blockchain->addBlock($txData);
            $txHash = hash('sha256', json_encode($txData) . now()->toISOString());

            Transaction::create([
                'sender_id'        => $senderId,
                'receiver_id'      => $receiverId,
                'amount'           => $amount,
                'type'             => $txType,
                'description'      => $desc,
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            return response()->json([
                'message'     => $msg,
                'new_balance' => $wallet->fresh()->balance,
            ]);
        });
    }
}
