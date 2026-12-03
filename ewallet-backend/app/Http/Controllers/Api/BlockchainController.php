<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Block;
use App\Services\BlockchainService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class BlockchainController extends Controller
{
    public function __construct(private BlockchainService $blockchain) {}

    /**
     * Tampilkan semua blok di blockchain
     */
    public function index(Request $request): JsonResponse
    {
        $blocks = Block::orderBy('index')
            ->paginate($request->get('per_page', 20));

        return response()->json($blocks);
    }

    /**
     * Detail satu blok
     */
    public function show(Block $block): JsonResponse
    {
        return response()->json($block);
    }

    /**
     * Validasi seluruh rantai blockchain
     * Endpoint utama untuk demo deteksi perubahan/tamper data
     */
    public function validate(): JsonResponse
    {
        $result = $this->blockchain->validateChain();

        return response()->json([
            'chain_valid'   => $result['chain_valid'],
            'total_blocks'  => $result['total_blocks'],
            'message'       => $result['chain_valid']
                ? '✅ Blockchain valid. Tidak ada manipulasi data terdeteksi.'
                : '❌ PERINGATAN! Terdeteksi perubahan data pada blockchain!',
            'blocks'        => $result['blocks'],
        ]);
    }

    /**
     * Statistik blockchain
     */
    public function stats(): JsonResponse
    {
        return response()->json([
            'total_blocks'       => Block::count(),
            'valid_blocks'       => Block::where('is_valid', true)->count(),
            'invalid_blocks'     => Block::where('is_valid', false)->count(),
            'last_hash'          => $this->blockchain->getLastHash(),
            'last_block'         => Block::latest('index')->first(),
        ]);
    }
}
