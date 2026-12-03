import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../providers/auth_provider.dart';
import 'transfer_screen.dart';

class QrCodeScreen extends ConsumerStatefulWidget {
  const QrCodeScreen({super.key});

  @override
  ConsumerState<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends ConsumerState<QrCodeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final MobileScannerController _scannerController = MobileScannerController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _hasScanned = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  String _extractPhoneFromQr(String rawValue) {
    final trimmed = rawValue.trim();
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['wallet_address'] != null) {
        return decoded['wallet_address'].toString();
      }
      if (decoded is Map && decoded['phone'] != null) {
        return decoded['phone'].toString();
      }
    } catch (_) {
      // Bukan JSON, gunakan nilai string langsung
    }
    return trimmed;
  }

  Future<void> _handleQrResult(String rawValue) async {
    if (_hasScanned) return;
    final receiverPhone = _extractPhoneFromQr(rawValue);
    if (receiverPhone.isEmpty) return;

    _hasScanned = true;
    await _scannerController.stop();

    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransferScreen(initialReceiverWallet: receiverPhone),
      ),
    );

    if (mounted) {
      _hasScanned = false;
      ref.read(authProvider.notifier).refreshProfile();
      await _scannerController.start();
    }
  }

  Future<void> _pickAndScanFromGallery() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final BarcodeCapture? capture = await _scannerController.analyzeImage(picked.path);
      if (capture != null && capture.barcodes.isNotEmpty) {
        final code = capture.barcodes.first.rawValue;
        if (code != null && code.isNotEmpty) {
          await _handleQrResult(code);
          return;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR Code / Barcode tidak ditemukan pada gambar tersebut.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memindai gambar dari galeri: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull;
    final walletAddress = user?.wallet?.walletAddress ?? user?.phone ?? '-';
    final qrPayload = jsonEncode({
      'type': 'ewallet_blockchain',
      'name': user?.name ?? '',
      'wallet_address': walletAddress,
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.qr_code_scanner), text: 'Scan QR'),
            Tab(icon: Icon(Icons.qr_code_2), text: 'QR Saya'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: SCAN QR (Kamera + Upload Galeri)
          Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _scannerController,
                      onDetect: (capture) {
                        for (final barcode in capture.barcodes) {
                          final value = barcode.rawValue;
                          if (value != null && value.isNotEmpty) {
                            _handleQrResult(value);
                            break;
                          }
                        }
                      },
                      errorBuilder: (context, error, child) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.videocam_off, size: 64, color: Colors.grey),
                                const SizedBox(height: 12),
                                const Text(
                                  'Kamera tidak tersedia atau izin ditolak.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Gunakan tombol "Upload dari Galeri" di bawah untuk memindai gambar QR Code.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    // Kotak panduan scan
                    Center(
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 2.5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    // Tombol Flash
                    Positioned(
                      top: 16,
                      right: 16,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off, color: Colors.white),
                          onPressed: () {
                            _scannerController.toggleTorch();
                            setState(() => _torchOn = !_torchOn);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _pickAndScanFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Upload QR / Barcode dari Galeri'),
                ),
              ),
            ],
          ),

          // TAB 2: TAMPILKAN QR SAYA (Metode Terima Bayar)
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Scan untuk Bayar / Transfer',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.name ?? '-',
                        style: const TextStyle(fontSize: 15, color: Colors.grey),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: QrImageView(
                          data: qrPayload,
                          version: QrVersions.auto,
                          size: 220,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'No. HP: $walletAddress',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: walletAddress));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Nomor HP disalin!')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Salin No. HP'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
