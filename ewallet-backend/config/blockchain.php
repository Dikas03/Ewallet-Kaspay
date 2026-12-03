<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Blockchain Configuration
    |--------------------------------------------------------------------------
    */

    // Jumlah leading zeros yang diperlukan pada hash (semakin tinggi = semakin lambat)
    'difficulty' => env('BLOCKCHAIN_DIFFICULTY', 4),

    // Reward untuk miner (tidak dipakai di private chain ini)
    'mining_reward' => env('BLOCKCHAIN_MINING_REWARD', 10),
];
