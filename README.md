# EWallet Blockchain 🔗💰

Aplikasi dompet digital (e-wallet) yang diamankan menggunakan teknologi **Custom Private Blockchain** berbasis **SHA-256 + Proof of Work**.

## 🏗️ Teknologi yang Digunakan

| Layer | Teknologi |
|-------|-----------|
| Mobile App | Flutter (Riverpod + Dio) |
| Backend API | Laravel 11 + Sanctum |
| Database | MySQL 8.0 |
| Blockchain Engine | Custom (SHA-256 + PoW) |

## 📁 Struktur Project

```
Ewallet-Blockchain/
├── ewallet-backend/          ← Laravel REST API + Blockchain Engine
│   ├── app/
│   │   ├── Http/Controllers/Api/
│   │   │   ├── AuthController.php
│   │   │   ├── TransactionController.php
│   │   │   └── BlockchainController.php
│   │   ├── Models/
│   │   │   ├── User.php, Wallet.php
│   │   │   ├── Transaction.php, Block.php
│   │   └── Services/
│   │       └── BlockchainService.php  ← INTI BLOCKCHAIN
│   ├── config/blockchain.php
│   ├── database/
│   │   ├── migrations/
│   │   └── ewallet_blockchain.sql
│   └── routes/api.php
│
└── ewallet_app/              ← Flutter Mobile App
    └── lib/
        ├── main.dart
        ├── core/
        │   ├── api/api_client.dart
        │   └── theme/app_theme.dart
        ├── models/user_model.dart
        ├── providers/auth_provider.dart
        └── features/
            ├── auth/screens/
            ├── home/screens/
            ├── transaction/screens/
            └── blockchain/screens/   ← Blockchain Explorer
```

## 🚀 Cara Menjalankan

### 1. Setup Database MySQL

```bash
# Buka phpMyAdmin atau MySQL client, lalu jalankan:
mysql -u root -p < ewallet-backend/database/ewallet_blockchain.sql
```

### 2. Setup Laravel Backend

```bash
cd ewallet-backend

# Install dependencies
composer install

# Copy .env
cp .env.example .env

# Generate app key
php artisan key:generate

# Jalankan migrasi
php artisan migrate

# Jalankan server
php artisan serve
# → Server berjalan di http://localhost:8000
```

### 3. Setup Flutter App

```bash
cd ewallet_app

# Install packages
flutter pub get

# Jalankan di emulator/device
flutter run
```

> **Catatan:** Pastikan `api_client.dart` menggunakan `http://10.0.2.2:8000` untuk emulator Android, atau `http://localhost:8000` untuk iOS Simulator.

## 🔗 Cara Kerja Blockchain

```
Blok Genesis (index=1)
  ↓
  hash = SHA256(1 + timestamp + data + "0" + nonce)
  → "0000a3f7..."  ← hash dimulai dengan 4 nol (difficulty=4)
  ↓
Blok ke-2
  ↓
  hash = SHA256(2 + timestamp + data + "0000a3f7..." + nonce)
  → "00008b2c..."
  ↓
Blok ke-3 ... dst
```

## ✅ Fitur Deteksi Manipulasi Data

Jika ada **1 karakter saja** yang diubah di tabel `blocks` via phpMyAdmin:

1. Buka endpoint `GET /api/v1/blockchain/validate`  
2. Atau tekan tombol **"Validasi Blockchain"** di aplikasi Flutter
3. Sistem akan iterasi semua blok & menghitung ulang hash
4. Blok yang dimanipulasi langsung terdeteksi → `"tampered": true`
5. Semua blok setelahnya juga ikut invalid (efek **chain reaction**)

## 📡 API Endpoints

| Method | Endpoint | Keterangan |
|--------|----------|------------|
| POST | `/api/v1/auth/register` | Daftar & buat wallet otomatis |
| POST | `/api/v1/auth/login` | Login & dapat token |
| GET | `/api/v1/blockchain` | Lihat semua blok |
| GET | `/api/v1/blockchain/validate` | **Validasi & deteksi manipulasi** |
| GET | `/api/v1/blockchain/stats` | Statistik blockchain |
| POST | `/api/v1/transactions/transfer` | Transfer antar wallet |
| POST | `/api/v1/transactions/top-up` | Top up saldo |

## 🛡️ Keamanan

- Token autentikasi: **Laravel Sanctum** (Bearer Token)
- PIN transaksi: **bcrypt hashed** di database
- Password: **bcrypt hashed** di database
- Wallet address: **Random 20-byte hex** (format `0x...`)
- Blockchain tamper detection: **SHA-256 chain verification**
