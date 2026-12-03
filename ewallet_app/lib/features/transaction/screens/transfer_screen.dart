import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';

enum _TransferStep { pickDestination, inputDetails, inputPin, receipt }

class TransferScreen extends StatefulWidget {
  final String? initialReceiverWallet;

  const TransferScreen({super.key, this.initialReceiverWallet});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinFormKey = GlobalKey<FormState>();
  final _walletCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  _TransferStep _step = _TransferStep.pickDestination;
  String? _selectedType; // EWALLET, BANK, VIRTUAL_ACCOUNT
  String? _selectedProvider;
  String? _selectedLabel;
  bool _isLoading = false;
  Map<String, dynamic>? _receiptData;

  final List<Map<String, String>> _ewallets = [
    {'id': 'EWALLET_APP', 'label': 'Sesama EWallet Blockchain'},
    {'id': 'ShopeePay', 'label': 'ShopeePay'},
    {'id': 'GoPay', 'label': 'GoPay'},
    {'id': 'DANA', 'label': 'DANA'},
    {'id': 'OVO', 'label': 'OVO'},
  ];

  final List<String> _banks = [
    'BCA',
    'BRI',
    'BNI',
    'Mandiri',
    'BTN',
    'BSI Syariah',
    'CIMB Niaga',
  ];

  final List<String> _vaProviders = [
    'BCA VA',
    'BRI VA',
    'BNI VA',
    'Mandiri VA',
    'BTN VA',
    'BSI Syariah VA',
    'Permata VA',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialReceiverWallet != null) {
      _selectedType = 'EWALLET';
      _selectedProvider = 'EWALLET_APP';
      _selectedLabel = 'Sesama EWallet Blockchain';
      _walletCtrl.text = widget.initialReceiverWallet!;
      _step = _TransferStep.inputDetails;
    }
  }

  @override
  void dispose() {
    _walletCtrl.dispose();
    _amountCtrl.dispose();
    _pinCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _selectDestination(String type, String provider, String label) {
    setState(() {
      _selectedType = type;
      _selectedProvider = provider;
      _selectedLabel = label;
      _walletCtrl.clear();
      _step = _TransferStep.inputDetails;
    });
  }

  double get _parsedAmount => double.tryParse(_amountCtrl.text.replaceAll('.', '')) ?? 0;

  String get _destinationFieldLabel {
    switch (_selectedType) {
      case 'BANK':
        return 'Nomor Rekening $_selectedLabel';
      case 'VIRTUAL_ACCOUNT':
        return 'Nomor $_selectedLabel';
      default:
        return 'Nomor HP $_selectedLabel';
    }
  }

  String get _destinationHint {
    switch (_selectedType) {
      case 'BANK':
        return 'Contoh: 1234567890';
      case 'VIRTUAL_ACCOUNT':
        return 'Contoh: 8801234567890';
      default:
        return 'Contoh: 081234567890';
    }
  }

  void _goToPinStep() {
    if (!_formKey.currentState!.validate()) return;
    _pinCtrl.clear();
    setState(() => _step = _TransferStep.inputPin);
  }

  Future<void> _submitTransfer() async {
    if (!_pinFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final result = await apiClient.transfer(
        receiverWallet: _walletCtrl.text.trim(),
        amount: _parsedAmount,
        pin: _pinCtrl.text,
        description: _descCtrl.text,
        transferType: _selectedType ?? 'EWALLET',
        destinationProvider: _selectedProvider,
      );
      if (mounted) {
        setState(() {
          _receiptData = result['transaction'] as Map<String, dynamic>?;
          _step = _TransferStep.receipt;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Transfer gagal: ${ApiClient.extractErrorMessage(e)}'),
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
      case _TransferStep.pickDestination:
        return 'Pilih Tujuan Transfer';
      case _TransferStep.inputDetails:
        return 'Transfer ke $_selectedLabel';
      case _TransferStep.inputPin:
        return 'Masukkan PIN Anda';
      case _TransferStep.receipt:
        return 'Bukti Transfer';
    }
  }

  void _handleBack() {
    if (_step == _TransferStep.inputPin) {
      setState(() => _step = _TransferStep.inputDetails);
    } else if (_step == _TransferStep.inputDetails && widget.initialReceiverWallet == null) {
      setState(() {
        _selectedType = null;
        _selectedProvider = null;
        _selectedLabel = null;
        _step = _TransferStep.pickDestination;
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
        automaticallyImplyLeading: _step != _TransferStep.receipt,
        leading: _step == _TransferStep.receipt
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _handleBack,
              ),
      ),
      body: switch (_step) {
        _TransferStep.pickDestination => _buildDestinationPicker(),
        _TransferStep.inputDetails => _buildDetailsForm(),
        _TransferStep.inputPin => _buildPinStep(),
        _TransferStep.receipt => _buildReceiptStep(),
      },
    );
  }

  // TAHAP 1: PILIH TUJUAN TRANSFER
  Widget _buildDestinationPicker() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('E-Wallet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: _ewallets.map((ew) {
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8EAF6),
                  child: Icon(Icons.account_balance_wallet, color: Color(0xFF3D5AFE)),
                ),
                title: Text(ew['label']!),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _selectDestination('EWALLET', ew['id']!, ew['label']!),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),

        const Text('Transfer Bank', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: _banks.map((bank) {
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE0F2F1),
                  child: Icon(Icons.account_balance, color: Color(0xFF00897B)),
                ),
                title: Text('Bank $bank'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _selectDestination('BANK', bank, 'Bank $bank'),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),

        const Text('Virtual Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: _vaProviders.map((va) {
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEDE7F6),
                  child: Icon(Icons.receipt_long, color: Color(0xFF5E35B1)),
                ),
                title: Text(va),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _selectDestination('VIRTUAL_ACCOUNT', va, va),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // TAHAP 2: INPUT NO REK / NO HP, NOMINAL, KETERANGAN -> LANJUTKAN
  Widget _buildDetailsForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFFE8EAF6),
              child: ListTile(
                leading: Icon(
                  _selectedType == 'BANK'
                      ? Icons.account_balance
                      : (_selectedType == 'VIRTUAL_ACCOUNT'
                          ? Icons.receipt_long
                          : Icons.account_balance_wallet),
                  color: const Color(0xFF3D5AFE),
                ),
                title: Text(_selectedLabel ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  _selectedType == 'EWALLET'
                      ? 'Transfer E-Wallet'
                      : (_selectedType == 'BANK' ? 'Transfer Bank' : 'Pembayaran Virtual Account'),
                ),
                trailing: TextButton(
                  onPressed: () => setState(() => _step = _TransferStep.pickDestination),
                  child: const Text('Ganti'),
                ),
              ),
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _walletCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _destinationFieldLabel,
                prefixIcon: Icon(
                  _selectedType == 'EWALLET'
                      ? Icons.phone_outlined
                      : (_selectedType == 'BANK' ? Icons.credit_card : Icons.qr_code),
                ),
                hintText: _destinationHint,
              ),
              validator: (v) => v!.trim().isEmpty ? '$_destinationFieldLabel wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Transfer',
                prefixIcon: Icon(Icons.money),
                prefixText: 'Rp ',
              ),
              validator: (v) {
                if (v!.isEmpty) return 'Nominal wajib diisi';
                final parsed = double.tryParse(v.replaceAll('.', ''));
                if (parsed == null || parsed < 1) return 'Nominal tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
                prefixIcon: Icon(Icons.note_outlined),
              ),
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

  // TAHAP 3: HALAMAN MASUKKAN PIN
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
                    const Text('Ringkasan Transfer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const Divider(height: 20),
                    _ReceiptRow('Tujuan', _selectedLabel ?? '-'),
                    const SizedBox(height: 6),
                    _ReceiptRow('Nomor Tujuan', _walletCtrl.text.trim()),
                    const SizedBox(height: 6),
                    _ReceiptRow('Nominal', _currencyFormat.format(_parsedAmount), boldValue: true),
                    if (_descCtrl.text.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _ReceiptRow('Keterangan', _descCtrl.text.trim()),
                    ],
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
              'Demi keamanan, masukkan 6 digit PIN untuk mengonfirmasi transfer ini.',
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
              onPressed: _isLoading ? null : _submitTransfer,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Konfirmasi & Kirim', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // TAHAP 4: BUKTI TRANSFER (STRUK)
  Widget _buildReceiptStep() {
    final txHash = _receiptData?['transaction_hash']?.toString() ?? '-';
    final blockIndex = _receiptData?['block']?['index']?.toString() ?? '-';
    final blockHash = _receiptData?['block']?['hash']?.toString() ?? '-';
    final desc = _receiptData?['description']?.toString() ??
        (_descCtrl.text.trim().isNotEmpty ? _descCtrl.text.trim() : '-');
    final nowText = DateFormat('dd MMM yyyy, HH:mm:ss').format(DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          const CircleAvatar(
            radius: 38,
            backgroundColor: Color(0xFFE8F5E9),
            child: Icon(Icons.check_circle, color: Colors.green, size: 54),
          ),
          const SizedBox(height: 16),
          const Text(
            'Transfer Berhasil!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
          ),
          const SizedBox(height: 4),
          Text(
            _currencyFormat.format(_parsedAmount),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Detail Bukti Transfer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const Divider(height: 24),
                  _ReceiptRow('Status', 'BERHASIL', valueColor: Colors.green, boldValue: true),
                  const SizedBox(height: 10),
                  _ReceiptRow('Waktu', nowText),
                  const SizedBox(height: 10),
                  _ReceiptRow('Tujuan', _selectedLabel ?? '-'),
                  const SizedBox(height: 10),
                  _ReceiptRow('Nomor Tujuan', _walletCtrl.text.trim()),
                  const SizedBox(height: 10),
                  _ReceiptRow('Nominal', _currencyFormat.format(_parsedAmount), boldValue: true),
                  const SizedBox(height: 10),
                  _ReceiptRow('Keterangan', desc),
                  const Divider(height: 24),
                  const Text('Verifikasi Blockchain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF3D5AFE))),
                  const SizedBox(height: 8),
                  _ReceiptRow('Block Index', '#$blockIndex'),
                  const SizedBox(height: 6),
                  _ReceiptRow('Tx Hash', txHash, monospace: true),
                  const SizedBox(height: 6),
                  _ReceiptRow('Block Hash', blockHash, monospace: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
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

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool boldValue;
  final bool monospace;
  final Color? valueColor;

  const _ReceiptRow(
    this.label,
    this.value, {
    this.boldValue = false,
    this.monospace = false,
    this.valueColor,
  });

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
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
