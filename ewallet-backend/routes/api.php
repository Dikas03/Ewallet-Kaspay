<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\TransactionController;
use App\Http\Controllers\Api\BlockchainController;
use App\Http\Controllers\Api\FinanceController;

/*
|--------------------------------------------------------------------------
| API Routes - EWallet Blockchain
|--------------------------------------------------------------------------
*/

// Public routes
Route::prefix('v1')->group(function () {

    // Auth
    Route::prefix('auth')->group(function () {
        Route::post('/register',  [AuthController::class, 'register']);
        Route::post('/login',     [AuthController::class, 'login']);
        Route::post('/login-pin', [AuthController::class, 'loginWithPin']);
    });

    // Blockchain explorer (public - untuk demo validasi)
    Route::prefix('blockchain')->group(function () {
        Route::get('/',          [BlockchainController::class, 'index']);
        Route::get('/stats',     [BlockchainController::class, 'stats']);
        Route::get('/validate',  [BlockchainController::class, 'validate']);
        Route::get('/{block}',   [BlockchainController::class, 'show']);
    });

    // Protected routes (membutuhkan token Sanctum)
    Route::middleware('auth:sanctum')->group(function () {

        // Auth
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/profile', [AuthController::class, 'profile']);

        // Transaksi
        Route::prefix('transactions')->group(function () {
            Route::get('/',           [TransactionController::class, 'history']);
            Route::post('/transfer',  [TransactionController::class, 'transfer']);
            Route::post('/top-up',    [TransactionController::class, 'topUp']);
            Route::post('/withdraw',  [TransactionController::class, 'withdraw']);
            Route::post('/payment',   [TransactionController::class, 'payment']);
            Route::get('/{transaction}', [TransactionController::class, 'show']);
        });

        // Produk Keuangan (Tabungan, Pinjaman, Deposito)
        Route::prefix('finance')->group(function () {
            Route::get('/',              [FinanceController::class, 'index']);
            Route::post('/',             [FinanceController::class, 'store']);
            Route::post('/{id}/action',  [FinanceController::class, 'action']);
        });

        // Wallet
        Route::prefix('wallet')->group(function () {
            Route::get('/', function (Request $request) {
                return response()->json($request->user()->load('wallet'));
            });
        });
    });
});
