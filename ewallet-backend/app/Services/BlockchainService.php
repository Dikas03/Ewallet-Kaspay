<?php

namespace App\Services;

use App\Models\Block;
use Illuminate\Support\Facades\DB;

class BlockchainService
{
    /**
     * Tingkat kesulitan mining (jumlah leading zeros pada hash)
     */
    private int $difficulty;

    public function __construct()
    {
        $this->difficulty = (int) config('blockchain.difficulty', 4);
    }

    /**
     * Membuat Genesis Block (blok pertama di dalam blockchain)
     */
    public function createGenesisBlock(): Block
    {
        return $this->createBlock([
            'type'          => 'GENESIS',
            'amount'        => 0,
            'sender_id'     => null,
            'receiver_id'   => null,
            'description'   => 'Genesis Block - EWallet Blockchain System',
        ], '0');
    }

    /**
     * Menambahkan blok baru ke blockchain
     */
    public function addBlock(array $data): Block
    {
        $lastBlock = Block::latest('index')->first();
        $previousHash = $lastBlock ? $lastBlock->hash : '0';

        return $this->createBlock($data, $previousHash);
    }

    /**
     * Membuat dan menyimpan blok baru dengan proses mining (Proof of Work)
     */
    private function createBlock(array $data, string $previousHash): Block
    {
        $index     = Block::count() + 1;
        $timestamp = now()->toISOString();
        $nonce     = 0;
        $hash      = '';

        // Proof of Work: cari nonce hingga hash memenuhi difficulty
        do {
            $nonce++;
            $hash = $this->calculateHash($index, $timestamp, $data, $previousHash, $nonce);
        } while (substr($hash, 0, $this->difficulty) !== str_repeat('0', $this->difficulty));

        return Block::create([
            'index'         => $index,
            'timestamp'     => $timestamp,
            'data'          => json_encode($data),
            'previous_hash' => $previousHash,
            'nonce'         => $nonce,
            'hash'          => $hash,
            'is_valid'      => true,
        ]);
    }

    /**
     * Menghitung hash SHA-256 dari komponen blok
     */
    public function calculateHash(
        int    $index,
        string $timestamp,
        array  $data,
        string $previousHash,
        int    $nonce
    ): string {
        $content = $index . $timestamp . json_encode($data) . $previousHash . $nonce;
        return hash('sha256', $content);
    }

    /**
     * Validasi seluruh rantai blockchain
     * Mengembalikan array berisi status valid/invalid per blok
     */
    public function validateChain(): array
    {
        $blocks  = Block::orderBy('index')->get();
        $results = [];
        $isChainValid = true;

        foreach ($blocks as $i => $block) {
            $data     = json_decode($block->data, true);
            $expected = $this->calculateHash(
                $block->index,
                $block->timestamp,
                $data,
                $block->previous_hash,
                $block->nonce
            );

            $hashValid    = ($block->hash === $expected);
            $linkValid    = ($i === 0) ? true : ($block->previous_hash === $blocks[$i - 1]->hash);
            $blockValid   = $hashValid && $linkValid;

            if (!$blockValid) {
                $isChainValid = false;
                // Update status blok menjadi tidak valid di DB
                $block->update(['is_valid' => false]);
            } else {
                $block->update(['is_valid' => true]);
            }

            $results[] = [
                'index'          => $block->index,
                'hash'           => $block->hash,
                'expected_hash'  => $expected,
                'previous_hash'  => $block->previous_hash,
                'hash_valid'     => $hashValid,
                'link_valid'     => $linkValid,
                'block_valid'    => $blockValid,
                'tampered'       => !$blockValid,
            ];
        }

        return [
            'chain_valid' => $isChainValid,
            'total_blocks' => count($results),
            'blocks'      => $results,
        ];
    }

    /**
     * Mendapatkan hash blok terakhir
     */
    public function getLastHash(): string
    {
        $lastBlock = Block::latest('index')->first();
        return $lastBlock ? $lastBlock->hash : '0';
    }
}
