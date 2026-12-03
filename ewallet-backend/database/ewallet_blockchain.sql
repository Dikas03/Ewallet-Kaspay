-- ============================================================
-- EWallet Blockchain - Database Setup Script
-- MySQL 8.0+
-- ============================================================

CREATE DATABASE IF NOT EXISTS ewallet_blockchain
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ewallet_blockchain;

-- ============================================================
-- TABEL USERS
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name            VARCHAR(255) NOT NULL,
  email           VARCHAR(255) NOT NULL UNIQUE,
  phone           VARCHAR(20) NOT NULL UNIQUE,
  password        VARCHAR(255) NOT NULL,
  pin             VARCHAR(255) NOT NULL COMMENT 'Hashed 6-digit PIN',
  is_verified     TINYINT(1) DEFAULT 0,
  email_verified_at TIMESTAMP NULL,
  remember_token  VARCHAR(100) NULL,
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABEL WALLETS
-- ============================================================
CREATE TABLE IF NOT EXISTS wallets (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id         BIGINT UNSIGNED NOT NULL,
  wallet_address  VARCHAR(100) NOT NULL UNIQUE COMMENT 'Format: 0x + 40 hex chars',
  balance         DECIMAL(15,2) DEFAULT 0.00,
  is_active       TINYINT(1) DEFAULT 1,
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABEL BLOCKS (INTI BLOCKCHAIN)
-- ============================================================
CREATE TABLE IF NOT EXISTS blocks (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  `index`         INT NOT NULL UNIQUE COMMENT 'Nomor urut blok dalam chain',
  `timestamp`     VARCHAR(50) NOT NULL COMMENT 'ISO 8601 timestamp saat mining',
  data            LONGTEXT NOT NULL COMMENT 'JSON data transaksi yang direkam',
  previous_hash   VARCHAR(64) NOT NULL COMMENT 'Hash blok sebelumnya',
  nonce           BIGINT NOT NULL COMMENT 'Nilai yang membuat hash valid (Proof of Work)',
  hash            VARCHAR(64) NOT NULL UNIQUE COMMENT 'SHA-256 hash blok ini',
  is_valid        TINYINT(1) DEFAULT 1 COMMENT 'Hasil validasi terakhir',
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABEL TRANSACTIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS transactions (
  id                  BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sender_id           BIGINT UNSIGNED NULL,
  receiver_id         BIGINT UNSIGNED NULL,
  amount              DECIMAL(15,2) NOT NULL,
  type                ENUM('TRANSFER','TOP_UP','WITHDRAW','PAYMENT') NOT NULL,
  description         VARCHAR(255) NULL,
  status              ENUM('PENDING','SUCCESS','FAILED') DEFAULT 'PENDING',
  block_id            BIGINT UNSIGNED NULL COMMENT 'Referensi ke blok yang menyimpan transaksi ini',
  transaction_hash    VARCHAR(64) NOT NULL UNIQUE COMMENT 'Hash unik transaksi',
  created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (sender_id)   REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (receiver_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (block_id)    REFERENCES blocks(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
-- TABEL PERSONAL ACCESS TOKENS (Laravel Sanctum)
-- ============================================================
CREATE TABLE IF NOT EXISTS personal_access_tokens (
  id              BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tokenable_type  VARCHAR(255) NOT NULL,
  tokenable_id    BIGINT UNSIGNED NOT NULL,
  name            VARCHAR(255) NOT NULL,
  token           VARCHAR(64) NOT NULL UNIQUE,
  abilities       TEXT NULL,
  last_used_at    TIMESTAMP NULL,
  expires_at      TIMESTAMP NULL,
  created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABEL FINANCIAL PRODUCTS (Tabungan, Pinjaman, Deposito)
-- ============================================================
CREATE TABLE IF NOT EXISTS financial_products (
  id               BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id          BIGINT UNSIGNED NOT NULL,
  category         ENUM('SAVINGS', 'LOAN', 'DEPOSIT') NOT NULL,
  title            VARCHAR(120) NOT NULL,
  principal_amount DECIMAL(15,2) NOT NULL,
  current_amount   DECIMAL(15,2) NOT NULL,
  interest_rate    DECIMAL(5,2) DEFAULT 0.00,
  tenor_months     INT NULL,
  maturity_date    DATE NULL,
  status           ENUM('ACTIVE', 'PAID', 'WITHDRAWN') DEFAULT 'ACTIVE',
  created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- INDEX untuk performa query
-- ============================================================
CREATE INDEX idx_blocks_index     ON blocks(`index`);
CREATE INDEX idx_blocks_hash      ON blocks(hash);
CREATE INDEX idx_blocks_is_valid  ON blocks(is_valid);
CREATE INDEX idx_tx_sender        ON transactions(sender_id);
CREATE INDEX idx_tx_receiver      ON transactions(receiver_id);
CREATE INDEX idx_tx_block         ON transactions(block_id);
CREATE INDEX idx_tx_type_status   ON transactions(type, status);
