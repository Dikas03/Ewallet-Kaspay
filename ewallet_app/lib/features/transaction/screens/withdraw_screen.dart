import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';

enum _WithdrawStep { pickChannel, inputAmount, inputPin, showCode }

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _amountFormKey = GlobalKey<FormState>();
  final _pinFormKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  _WithdrawStep _step = _WithdrawStep.pickChannel;
  String? _selectedChannel; // ALFAMART, INDOMARET, ATM_BCA
  String? _selectedLabel;
  bool _isLoading = false;
  Map<String, dynamic>? _withdrawResult;

  final List<Map<String, dynamic>> _channels = [
    {
      'id': 'ALFAMART',
      'label': 'Alfamart',
      'subtitle': 'Tarik tunai di kasir Alfamart terdekat',
      'icon': Icons.storefront,
      'color': const Color(0xFFD32F2F),
    },
    {
      'id': 'INDOMARET',
      'label': 'Indomaret',
      'subtitle': 'Tarik tunai di kasir Indomaret terdekat',
      'icon': Icons.local_convenience_store,
      'color': const Color(0xFF1976D2),
    },
    {
      'id': 'ATM_BCA',
      'label': 'ATM BCA',
      'subtitle': 'Tarik tunai tanpa kartu di mesin ATM BCA',
      'icon': Icons.atm,
      'color': const Color(0xFF00529C),
    },
  ];

  final List<int> _quickAmounts = [50000, 100000, 150000, 200000, 300000, 500000];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  int get _parsedAmount => int.tryParse(_amountCtrl.text.replaceAll('.', '')) ?? 0;

  void _selectChannel(String id, String label) {
    setState(() {
      _selectedChannel = id;
      _selectedLabel = label;
      _amountCtrl.clear();
      _step = _WithdrawStep.inputAmount;
    });
  }

  void _goToPinStep() {
    if (!_amountFormKey.currentState!.validate()) return;
    _pinCtrl.clear();
    setState(() => _step = _WithdrawStep.inputPin);
  }

  Future<void> _submitWithdraw() async {
    if (!_pinFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final result = await apiClient.withdraw(
        channel: _selectedChannel!,
        amount: _parsedAmount.toDouble(),
        pin: _pinCtrl.text,
      );
      if (mounted) {
        setState(() {
          _withdrawResult = result;
          _step = _WithdrawStep.showCode;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tarik tunai gagal: ${ApiClient.extractErrorMessage(e)}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String get _appBarTitle {
    switch (_step) {
      case _WithdrawStep.pickChannel:
        return 'Pilih Tempat Tarik Tunai';
      case _WithdrawStep.inputAmount:
        return 'Tarik Tunai $_selectedLabel';
      case _WithdrawStep.inputPin:
        return 'Masukkan PIN Anda';
      case _WithdrawStep.showCode:
        return 'Kode Tarik Tunai';
    }
  }

  void _handleBack() {
    if (_step == _WithdrawStep.inputPin) {
      setState(() => _step = _WithdrawStep.inputAmount);
    } else if (_step == _WithdrawStep.inputAmount) {
      setState(() {
        _selectedChannel = null;
        _selectedLabel = null;
        _step = _WithdrawStep.pickChannel;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitle),
        automaticallyImplyLeading: _step != _WithdrawStep.showCode,
        leading: _step == _WithdrawStep.showCode
            ? null
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: _handleBack),
      ),
      body: switch (_step) {
        _WithdrawStep.pickChannel => _buildChannelPicker(),
        _WithdrawStep.inputAmount => _buildAmountStep(),
        _WithdrawStep.inputPin => _buildPinStep(),
        _WithdrawStep.showCode => _buildCodeStep(),
      },
    );
  }

  // TAHAP 1: PILIH TEMPAT TARIK TUNAI
  Widget _buildChannelPicker() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Minimum tarik tunai Rp 50.000 dan wajib kelipatan Rp 50.000.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Pilih Metode / Tempat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ..._channels.map((ch) {
          final color = ch['color'] as Color;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: color.withOpacity(0.12),
                child: Icon(ch['icon'] as IconData, color: color),
              ),
              title: Text(ch['label'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(ch['subtitle'] as String, style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectChannel(ch['id'] as String, ch['label'] as String),
            ),
          );
        }),
      ],
    );
  }

  // TAHAP 2: MASUKKAN NOMINAL (MIN 50K & KELIPATAN 50K)
  Widget _buildAmountStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _amountFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFFE8EAF6),
              child: ListTile(
                leading: const Icon(Icons.payments_outlined, color: Color(0xFF3D5AFE)),
                title: Text(_selectedLabel ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Min. Rp 50.000 • Kelipatan Rp 50.000'),
                trailing: TextButton(
                  onPressed: () => setState(() => _step = _WithdrawStep.pickChannel),
                  child: const Text('Ganti'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Pilih Nominal Cepat', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickAmounts.map((amount) {
                return ActionChip(
                  label: Text(_currencyFormat.format(amount)),
                  onPressed: () => setState(() => _amountCtrl.text = amount.toString()),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Tarik Tunai',
                prefixIcon: Icon(Icons.money),
                prefixText: 'Rp ',
                helperText: 'Minimal Rp 50.000 dan kelipatan Rp 50.000',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Nominal wajib diisi';
                final parsed = int.tryParse(v.replaceAll('.', ''));
                if (parsed == null) return 'Nominal tidak valid';
                if (parsed < 50000) return 'Minimum tarik tunai adalah Rp 50.000';
                if (parsed % 50000 != 0) return 'Nominal harus kelipatan Rp 50.000';
                return null;
              },
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _goToPinStep,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: const Text('Lanjutkan', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // TAHAP 3: MASUKKAN PIN UNTUK MENDAPATKAN KODE TARIK TUNAI
  Widget _buildPinStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _pinFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ringkasan Tarik Tunai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const Divider(height: 20),
                    _DetailRow('Tempat Tarik Tunai', _selectedLabel ?? '-'),
                    const SizedBox(height: 6),
                    _DetailRow('Nominal', _currencyFormat.format(_parsedAmount), boldValue: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Icon(Icons.lock_outline, size: 48, color: Color(0xFF3D5AFE)),
            const SizedBox(height: 12),
            const Text(
              'Masukkan PIN Transaksi Anda',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Masukkan 6 digit PIN untuk membuat kode tarik tunai.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _pinCtrl,
              autofocus: true,
              obscureText: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(
                labelText: 'PIN (6 Digit)',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
              validator: (v) => v!.length != 6 ? 'PIN harus 6 digit' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isLoading ? null : _submitWithdraw,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Konfirmasi & Buat Kode', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // TAHAP 4: TAMPILKAN KODE TARIK TUNAI
  Widget _buildCodeStep() {
    final code = _withdrawResult?['withdraw_code']?.toString() ?? '-';
    final channel = _withdrawResult?['channel']?.toString() ?? (_selectedLabel ?? '-');
    final tx = _withdrawResult?['transaction'] as Map<String, dynamic>?;
    final txHash = tx?['transaction_hash']?.toString() ?? '-';
    final blockIndex = tx?['block']?['index']?.toString() ?? '-';
    final blockHash = tx?['block']?['hash']?.toString() ?? '-';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CircleAvatar(
            radius: 36,
            backgroundColor: Color(0xFFE8F5E9),
            child: Icon(Icons.check_circle, color: Colors.green, size: 50),
          ),
          const SizedBox(height: 14),
          const Text(
            'Kode Tarik Tunai Siap!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 4),
          Text(
            _currencyFormat.format(_parsedAmount),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),

          // Kotak Kode Tarik Tunai
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EAF6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF3D5AFE), width: 1.5),
            ),
            child: Column(
              children: [
                Text('Kode Tarik Tunai ($channel)', style: const TextStyle(color: Color(0xFF3D5AFE), fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SelectableText(
                  code,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                    fontFamily: 'monospace',
                    color: Color(0xFF1A237E),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kode tarik tunai disalin!')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Salin Kode'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cara Penarikan', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    _selectedChannel == 'ATM_BCA'
                        ? '1. Kunjungi ATM BCA terdekat.\n2. Pilih menu Transaksi Tanpa Kartu.\n3. Masukkan nomor HP terdaftar & kode tarik tunai di atas.'
                        : '1. Kunjungi kasir $channel terdekat.\n2. Sampaikan ingin Tarik Tunai EWallet.\n3. Tunjukkan kode tarik tunai di atas & nomor HP Anda.',
                    style: const TextStyle(fontSize: 13, height: 1.5),
                  ),
                  const Divider(height: 24),
                  const Text('Verifikasi Blockchain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF3D5AFE))),
                  const SizedBox(height: 6),
                  _DetailRow('Block Index', '#$blockIndex'),
                  const SizedBox(height: 4),
                  _DetailRow('Tx Hash', txHash, monospace: true),
                  const SizedBox(height: 4),
                  _DetailRow('Block Hash', blockHash, monospace: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: const Text('Selesai', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool boldValue;
  final bool monospace;

  const _DetailRow(this.label, this.value, {this.boldValue = false, this.monospace = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: monospace ? 11 : 13,
              fontFamily: monospace ? 'monospace' : null,
              fontWeight: boldValue ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
