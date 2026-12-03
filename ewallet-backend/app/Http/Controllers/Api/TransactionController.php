<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Transaction;
use App\Models\User;
use App\Models\Wallet;
use App\Services\BlockchainService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class TransactionController extends Controller
{
    public function __construct(private BlockchainService $blockchain) {}

    /**
     * Riwayat transaksi user yang login
     */
    public function history(Request $request): JsonResponse
    {
        $transactions = Transaction::where('sender_id', $request->user()->id)
            ->orWhere('receiver_id', $request->user()->id)
            ->with(['sender:id,name,email', 'receiver:id,name,email', 'block:id,hash,index'])
            ->latest()
            ->paginate(15);

        return response()->json($transactions);
    }

    /**
     * Transfer saldo (Sesama E-Wallet, Bank, atau Virtual Account)
     */
    public function transfer(Request $request): JsonResponse
    {
        $request->validate([
            'receiver_wallet'      => 'required|string',
            'amount'               => 'required|numeric|min:1',
            'pin'                  => 'required|digits:6',
            'description'          => 'nullable|string|max:255',
            'transfer_type'        => 'nullable|in:EWALLET,BANK,VIRTUAL_ACCOUNT',
            'destination_provider' => 'nullable|string|max:50',
        ]);

        $sender         = $request->user();
        $transferType   = $request->input('transfer_type', 'EWALLET');
        $provider       = $request->input('destination_provider');
        $isInternalApp  = ($transferType === 'EWALLET' && (! $provider || $provider === 'EWALLET_APP'));

        // Validasi PIN
        if (! Hash::check($request->pin, $sender->pin)) {
            return response()->json(['message' => 'PIN salah'], 403);
        }

        $senderWallet   = $sender->wallet;
        $receiverWallet = null;

        if ($isInternalApp) {
            $receiverWallet = Wallet::where('wallet_address', $request->receiver_wallet)->first();

            if (! $receiverWallet) {
                return response()->json(['message' => 'Nomor HP tujuan tidak ditemukan'], 404);
            }

            if ($receiverWallet->id === $senderWallet->id) {
                return response()->json(['message' => 'Tidak dapat transfer ke nomor HP sendiri'], 400);
            }
        }

        if ($senderWallet->balance < $request->amount) {
            return response()->json(['message' => 'Saldo tidak mencukupi'], 400);
        }

        return DB::transaction(function () use ($request, $sender, $senderWallet, $receiverWallet, $transferType, $provider, $isInternalApp) {
            // Kurangi saldo pengirim
            $senderWallet->decrement('balance', $request->amount);

            // Tambah saldo penerima jika sesama E-Wallet internal
            if ($receiverWallet) {
                $receiverWallet->increment('balance', $request->amount);
            }

            $defaultDesc = match ($transferType) {
                'BANK'            => 'Transfer Bank ' . ($provider ? "$provider " : '') . "({$request->receiver_wallet})",
                'VIRTUAL_ACCOUNT' => 'Bayar VA ' . ($provider ? "$provider " : '') . "({$request->receiver_wallet})",
                default           => $isInternalApp
                    ? "Transfer ke {$request->receiver_wallet}"
                    : "Transfer E-Wallet " . ($provider ? "$provider " : '') . "({$request->receiver_wallet})",
            };

            $desc = ($request->description !== null && trim($request->description) !== '')
                ? $request->description
                : $defaultDesc;

            $txType = $transferType === 'VIRTUAL_ACCOUNT'
                ? Transaction::TYPE_PAYMENT
                : Transaction::TYPE_TRANSFER;

            // Buat record blok blockchain
            $txData = [
                'type'                 => $txType,
                'transfer_type'        => $transferType,
                'destination_provider' => $provider,
                'destination_number'   => $request->receiver_wallet,
                'sender_id'            => $sender->id,
                'receiver_id'          => $receiverWallet?->user_id,
                'amount'               => $request->amount,
                'description'          => $desc,
            ];

            $block = $this->blockchain->addBlock($txData);

            $txHash = hash('sha256', json_encode($txData) . now()->toISOString());

            $transaction = Transaction::create([
                'sender_id'        => $sender->id,
                'receiver_id'      => $receiverWallet?->user_id,
                'amount'           => $request->amount,
                'type'             => $txType,
                'description'      => $desc,
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            return response()->json([
                'message'     => 'Transfer berhasil',
                'transaction' => $transaction->load(['sender:id,name', 'receiver:id,name', 'block:id,hash,index']),
                'new_balance' => $senderWallet->fresh()->balance,
            ], 201);
        });
    }

    /**
     * Top Up saldo
     */
    public function topUp(Request $request): JsonResponse
    {
        $request->validate([
            'amount' => 'required|numeric|min:10000',
            'method' => 'required|in:BANK_TRANSFER,CREDIT_CARD,VIRTUAL_ACCOUNT,ALFAMART,INDOMARET',
        ]);

        $user   = $request->user();
        $wallet = $user->wallet;

        return DB::transaction(function () use ($request, $user, $wallet) {
            $wallet->increment('balance', $request->amount);

            $txData = [
                'type'        => Transaction::TYPE_TOP_UP,
                'receiver_id' => $user->id,
                'sender_id'   => null,
                'amount'      => $request->amount,
                'method'      => $request->method,
                'description' => "Top Up via {$request->method}",
            ];

            $block   = $this->blockchain->addBlock($txData);
            $txHash  = hash('sha256', json_encode($txData) . now()->toISOString());

            $transaction = Transaction::create([
                'sender_id'        => null,
                'receiver_id'      => $user->id,
                'amount'           => $request->amount,
                'type'             => Transaction::TYPE_TOP_UP,
                'description'      => "Top Up via {$request->method}",
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            return response()->json([
                'message'     => 'Top Up berhasil',
                'transaction' => $transaction->load('block:id,hash,index'),
                'new_balance' => $wallet->fresh()->balance,
            ], 201);
        });
    }

    /**
     * Tarik tunai (Alfamart, Indomaret, ATM BCA) - min Rp 50.000 & kelipatan Rp 50.000
     */
    public function withdraw(Request $request): JsonResponse
    {
        $request->validate([
            'channel' => 'required|in:ALFAMART,INDOMARET,ATM_BCA',
            'amount'  => 'required|numeric|min:50000',
            'pin'     => 'required|digits:6',
        ]);

        $amount = (int) $request->amount;
        if ($amount % 50000 !== 0) {
            return response()->json([
                'message' => 'Nominal tarik tunai harus kelipatan Rp 50.000',
            ], 422);
        }

        $user = $request->user();

        if (! Hash::check($request->pin, $user->pin)) {
            return response()->json(['message' => 'PIN salah'], 403);
        }

        $wallet = $user->wallet;
        if ($wallet->balance < $amount) {
            return response()->json(['message' => 'Saldo tidak mencukupi'], 400);
        }

        $channelLabel = match ($request->channel) {
            'ALFAMART'  => 'Alfamart',
            'INDOMARET' => 'Indomaret',
            'ATM_BCA'   => 'ATM BCA',
        };

        $withdrawCode = (string) random_int(100000, 999999) . '-' . (string) random_int(1000, 9999);

        return DB::transaction(function () use ($request, $user, $wallet, $amount, $channelLabel, $withdrawCode) {
            $wallet->decrement('balance', $amount);

            $txData = [
                'type'          => Transaction::TYPE_WITHDRAW,
                'sender_id'     => $user->id,
                'receiver_id'   => null,
                'amount'        => $amount,
                'channel'       => $request->channel,
                'withdraw_code' => $withdrawCode,
                'description'   => "Tarik Tunai via {$channelLabel} (Kode: {$withdrawCode})",
            ];

            $block  = $this->blockchain->addBlock($txData);
            $txHash = hash('sha256', json_encode($txData) . now()->toISOString());

            $transaction = Transaction::create([
                'sender_id'        => $user->id,
                'receiver_id'      => null,
                'amount'           => $amount,
                'type'             => Transaction::TYPE_WITHDRAW,
                'description'      => "Tarik Tunai via {$channelLabel} (Kode: {$withdrawCode})",
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            return response()->json([
                'message'       => 'Kode tarik tunai berhasil dibuat',
                'withdraw_code' => $withdrawCode,
                'channel'       => $channelLabel,
                'amount'        => $amount,
                'expires_at'    => now()->addHour()->toISOString(),
                'transaction'   => $transaction->load('block:id,hash,index'),
                'new_balance'   => $wallet->fresh()->balance,
            ], 201);
        });
    }

    /**
     * Pembelian & Tagihan (Pulsa, Kuota, Token Listrik, BPJS Kesehatan, Top Up Games)
     */
    public function payment(Request $request): JsonResponse
    {
        $request->validate([
            'category'        => 'required|in:PULSA,KUOTA,TOKEN_LISTRIK,BPJS,GAME',
            'provider'        => 'required|string|max:60',
            'product_name'    => 'required|string|max:100',
            'customer_number' => 'required|string|max:80',
            'amount'          => 'required|numeric|min:1000',
            'pin'             => 'required|digits:6',
        ]);

        $user = $request->user();

        if (! Hash::check($request->pin, $user->pin)) {
            return response()->json(['message' => 'PIN salah'], 403);
        }

        $wallet = $user->wallet;
        if ($wallet->balance < $request->amount) {
            return response()->json(['message' => 'Saldo tidak mencukupi'], 400);
        }

        $tokenNumber = null;
        if ($request->category === 'TOKEN_LISTRIK') {
            $parts = [];
            for ($i = 0; $i < 5; $i++) {
                $parts[] = (string) random_int(1000, 9999);
            }
            $tokenNumber = implode('-', $parts);
        }

        $desc = "{$request->provider} - {$request->product_name} ({$request->customer_number})";

        return DB::transaction(function () use ($request, $user, $wallet, $tokenNumber, $desc) {
            $wallet->decrement('balance', $request->amount);

            $txData = [
                'type'            => Transaction::TYPE_PAYMENT,
                'category'        => $request->category,
                'provider'        => $request->provider,
                'product_name'    => $request->product_name,
                'customer_number' => $request->customer_number,
                'sender_id'       => $user->id,
                'receiver_id'     => null,
                'amount'          => $request->amount,
                'token_number'    => $tokenNumber,
                'description'     => $desc,
            ];

            $block  = $this->blockchain->addBlock($txData);
            $txHash = hash('sha256', json_encode($txData) . now()->toISOString());

            $transaction = Transaction::create([
                'sender_id'        => $user->id,
                'receiver_id'      => null,
                'amount'           => $request->amount,
                'type'             => Transaction::TYPE_PAYMENT,
                'description'      => $desc,
                'status'           => Transaction::STATUS_SUCCESS,
                'block_id'         => $block->id,
                'transaction_hash' => $txHash,
            ]);

            return response()->json([
                'message'      => 'Pembayaran berhasil',
                'token_number' => $tokenNumber,
                'transaction'  => $transaction->load('block:id,hash,index'),
                'new_balance'  => $wallet->fresh()->balance,
            ], 201);
        });
    }

    /**
     * Detail transaksi
     */
    public function show(Transaction $transaction): JsonResponse
    {
        return response()->json(
            $transaction->load(['sender:id,name,email', 'receiver:id,name,email', 'block'])
        );
    }
}
