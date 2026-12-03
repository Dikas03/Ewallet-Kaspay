<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\Wallet;
use App\Services\BlockchainService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private BlockchainService $blockchain) {}

    /**
     * Register user baru & jadikan Nomor HP sebagai nomor rekening (wallet_address)
     */
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name'     => 'required|string|max:255',
            'email'    => 'required|email|unique:users',
            'phone'    => 'required|string|max:20|unique:users|unique:wallets,wallet_address',
            'password' => 'required|string|min:8|confirmed',
            'pin'      => 'required|digits:6',
        ]);

        return DB::transaction(function () use ($validated) {
            $user = User::create([
                'name'     => $validated['name'],
                'email'    => $validated['email'],
                'phone'    => $validated['phone'],
                'password' => $validated['password'],
                'pin'      => $validated['pin'],
            ]);

            // Nomor HP menjadi nomor rekening (wallet_address)
            $wallet = Wallet::create([
                'user_id'        => $user->id,
                'wallet_address' => $validated['phone'],
                'balance'        => 0.00,
                'is_active'      => true,
            ]);

            // Catat ke blockchain sebagai blok baru
            $this->blockchain->addBlock([
                'type'        => 'REGISTER',
                'user_id'     => $user->id,
                'wallet'      => $wallet->wallet_address,
                'description' => "New user registered: {$user->phone}",
                'amount'      => 0,
            ]);

            $token = $user->createToken('ewallet-token')->plainTextToken;

            return response()->json([
                'message' => 'Registrasi berhasil',
                'user'    => $user->load('wallet'),
                'token'   => $token,
            ], 201);
        });
    }

    /**
     * Login user menggunakan Nomor HP dan Password
     */
    public function login(Request $request): JsonResponse
    {
        $request->validate([
            'phone'    => 'required|string',
            'password' => 'required|string',
        ]);

        $user = User::where('phone', $request->phone)->first();

        if (! $user || ! Hash::check($request->password, $user->password)) {
            throw ValidationException::withMessages([
                'phone' => ['Nomor HP atau password salah.'],
            ]);
        }

        // Hapus token lama & buat yang baru
        $user->tokens()->delete();
        $token = $user->createToken('ewallet-token')->plainTextToken;

        return response()->json([
            'message' => 'Login berhasil',
            'user'    => $user->load('wallet'),
            'token'   => $token,
        ]);
    }

    /**
     * Login cepat menggunakan PIN (6 digit)
     */
    public function loginWithPin(Request $request): JsonResponse
    {
        $request->validate([
            'phone' => 'nullable|string',
            'pin'   => 'required|digits:6',
        ]);

        $user = null;

        if ($request->filled('phone')) {
            $candidate = User::where('phone', $request->phone)->first();
            if ($candidate && Hash::check($request->pin, $candidate->pin)) {
                $user = $candidate;
            }
        } else {
            // Cari akun berdasarkan PIN yang cocok (untuk login langsung pakai PIN saja)
            foreach (User::latest('id')->get() as $candidate) {
                if (Hash::check($request->pin, $candidate->pin)) {
                    $user = $candidate;
                    break;
                }
            }
        }

        if (! $user) {
            throw ValidationException::withMessages([
                'pin' => ['PIN salah atau akun belum terdaftar.'],
            ]);
        }

        // Hapus token lama & buat yang baru
        $user->tokens()->delete();
        $token = $user->createToken('ewallet-token')->plainTextToken;

        return response()->json([
            'message' => 'Login berhasil',
            'user'    => $user->load('wallet'),
            'token'   => $token,
        ]);
    }

    /**
     * Logout user
     */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Logout berhasil']);
    }

    /**
     * Profil user yang sedang login
     */
    public function profile(Request $request): JsonResponse
    {
        return response()->json($request->user()->load('wallet'));
    }
}
