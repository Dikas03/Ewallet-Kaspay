import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';

enum BillServiceType { pulsaKuota, tokenListrik, bpjs, games }

class BillsAndGamesScreen extends StatefulWidget {
  final BillServiceType serviceType;

  const BillsAndGamesScreen({super.key, required this.serviceType});

  @override
  State<BillsAndGamesScreen> createState() => _BillsAndGamesScreenState();
}

enum _PaymentStep { selectProduct, inputPin, receipt }

class _BillsAndGamesScreenState extends State<BillsAndGamesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinFormKey = GlobalKey<FormState>();
  final _customerCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  _PaymentStep _step = _PaymentStep.selectProduct;
  String _pulsaOrKuota = 'PULSA'; // PULSA or KUOTA
  late String _selectedProvider;
  Map<String, dynamic>? _selectedProduct;
  bool _isLoading = false;
  Map<String, dynamic>? _receiptResult;

  final List<String> _telcoProviders = ['Telkomsel', 'Indosat', 'XL Axiata', 'Tri', 'Smartfren'];

  final List<Map<String, dynamic>> _pulsaPackages = [
    {'name': 'Pulsa Rp 10.000', 'price': 11000},
    {'name': 'Pulsa Rp 25.000', 'price': 26000},
    {'name': 'Pulsa Rp 50.000', 'price': 51000},
    {'name': 'Pulsa Rp 100.000', 'price': 101000},
    {'name': 'Pulsa Rp 200.000', 'price': 201000},
  ];

  final List<Map<String, dynamic>> _kuotaPackages = [
    {'name': 'Kuota 3GB / 7 Hari', 'price': 15000},
    {'name': 'Kuota 10GB / 30 Hari', 'price': 45000},
    {'name': 'Kuota 25GB / 30 Hari', 'price': 80000},
    {'name': 'Kuota 50GB / 30 Hari', 'price': 125000},
    {'name': 'Unlimited Max / 30 Hari', 'price': 150000},
  ];

  final List<Map<String, dynamic>> _plnPackages = [
    {'name': 'Token Rp 20.000', 'price': 21500},
    {'name': 'Token Rp 50.000', 'price': 51500},
    {'name': 'Token Rp 100.000', 'price': 101500},
    {'name': 'Token Rp 200.000', 'price': 201500},
    {'name': 'Token Rp 500.000', 'price': 501500},
    {'name': 'Token Rp 1.000.000', 'price': 1001500},
  ];

  final List<Map<String, dynamic>> _bpjsPackages = [
    {'name': 'BPJS Kelas 3 (1 Bulan)', 'price': 35000},
    {'name': 'BPJS Kelas 2 (1 Bulan)', 'price': 100000},
    {'name': 'BPJS Kelas 1 (1 Bulan)', 'price': 150000},
    {'name': 'BPJS Kelas 1 (3 Bulan)', 'price': 450000},
  ];

  final Map<String, List<Map<String, dynamic>>> _gameCatalog = {
    'Mobile Legends': [
      {'name': '86 Diamonds', 'price': 22000},
      {'name': '172 Diamonds', 'price': 44000},
      {'name': '257 Diamonds', 'price': 65000},
      {'name': '514 Diamonds', 'price': 130000},
      {'name': 'Weekly Diamond Pass', 'price': 28000},
    ],
    'Free Fire': [
      {'name': '70 Diamonds', 'price': 10000},
      {'name': '140 Diamonds', 'price': 20000},
      {'name': '355 Diamonds', 'price': 50000},
      {'name': '720 Diamonds', 'price': 100000},
    ],
    'PUBG Mobile': [
      {'name': '60 UC', 'price': 15000},
      {'name': '325 UC', 'price': 75000},
      {'name': '660 UC', 'price': 150000},
      {'name': '1800 UC', 'price': 380000},
    ],
    'Roblox': [
      {'name': '80 Robux', 'price': 18000},
      {'name': '400 Robux', 'price': 79000},
      {'name': '800 Robux', 'price': 155000},
      {'name': '1700 Robux', 'price': 315000},
    ],
  };

  @override
  void initState() {
    super.initState();
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        _selectedProvider = _telcoProviders.first;
        _selectedProduct = _pulsaPackages.first;
        break;
      case BillServiceType.tokenListrik:
        _selectedProvider = 'PLN Prabayar';
        _selectedProduct = _plnPackages[1];
        break;
      case BillServiceType.bpjs:
        _selectedProvider = 'BPJS Kesehatan';
        _selectedProduct = _bpjsPackages[2];
        break;
      case BillServiceType.games:
        _selectedProvider = 'Mobile Legends';
        _selectedProduct = _gameCatalog['Mobile Legends']!.first;
        break;
    }
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  String get _apiCategory {
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        return _pulsaOrKuota;
      case BillServiceType.tokenListrik:
        return 'TOKEN_LISTRIK';
      case BillServiceType.bpjs:
        return 'BPJS';
      case BillServiceType.games:
        return 'GAME';
    }
  }

  String get _screenTitle {
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        return 'Pulsa & Kuota Internet';
      case BillServiceType.tokenListrik:
        return 'Token Listrik PLN';
      case BillServiceType.bpjs:
        return 'BPJS Kesehatan';
      case BillServiceType.games:
        return 'Top Up Games';
    }
  }

  String get _customerLabel {
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        return 'Nomor HP Tujuan';
      case BillServiceType.tokenListrik:
        return 'ID Pelanggan / Nomor Meter';
      case BillServiceType.bpjs:
        return 'Nomor Kartu / VA BPJS';
      case BillServiceType.games:
        return _selectedProvider == 'Mobile Legends'
            ? 'User ID (Server ID)'
            : (_selectedProvider == 'Roblox' ? 'Username Roblox' : 'User ID / Player ID');
    }
  }

  String get _customerHint {
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        return 'Contoh: 081234567890';
      case BillServiceType.tokenListrik:
        return 'Contoh: 142536475869';
      case BillServiceType.bpjs:
        return 'Contoh: 0001234567890';
      case BillServiceType.games:
        return _selectedProvider == 'Mobile Legends'
            ? 'Contoh: 12345678 (2024)'
            : (_selectedProvider == 'Roblox' ? 'Contoh: PlayerKaspay' : 'Contoh: 5123456789');
    }
  }

  List<Map<String, dynamic>> get _currentPackages {
    switch (widget.serviceType) {
      case BillServiceType.pulsaKuota:
        return _pulsaOrKuota == 'PULSA' ? _pulsaPackages : _kuotaPackages;
      case BillServiceType.tokenListrik:
        return _plnPackages;
      case BillServiceType.bpjs:
        return _bpjsPackages;
      case BillServiceType.games:
        return _gameCatalog[_selectedProvider] ?? [];
    }
  }

  void _goToPinStep() {
    if (!_formKey.currentState!.validate() || _selectedProduct == null) return;
    _pinCtrl.clear();
    setState(() => _step = _PaymentStep.inputPin);
  }

  Future<void> _submitPayment() async {
    if (!_pinFormKey.currentState!.validate() || _selectedProduct == null) return;
    setState(() => _isLoading = true);
    try {
      final result = await apiClient.payment(
        category: _apiCategory,
        provider: _selectedProvider,
        productName: _selectedProduct!['name'] as String,
        customerNumber: _customerCtrl.text.trim(),
        amount: (_selectedProduct!['price'] as num).toDouble(),
        pin: _pinCtrl.text,
      );
      if (mounted) {
        setState(() {
          _receiptResult = result;
          _step = _PaymentStep.receipt;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pembayaran gagal: ${ApiClient.extractErrorMessage(e)}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_step == _PaymentStep.receipt ? 'Bukti Pembayaran' : _screenTitle),
        automaticallyImplyLeading: _step != _PaymentStep.receipt,
        leading: _step == _PaymentStep.receipt
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (_step == _PaymentStep.inputPin) {
                    setState(() => _step = _PaymentStep.selectProduct);
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
      ),
      body: switch (_step) {
        _PaymentStep.selectProduct => _buildSelectStep(),
        _PaymentStep.inputPin => _buildPinStep(),
        _PaymentStep.receipt => _buildReceiptStep(),
      },
    );
  }

  Widget _buildSelectStep() {
    final packages = _currentPackages;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.serviceType == BillServiceType.pulsaKuota) ...[
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Pulsa')),
                      selected: _pulsaOrKuota == 'PULSA',
                      selectedColor: const Color(0xFF2948FF),
                      labelStyle: TextStyle(
                        color: _pulsaOrKuota == 'PULSA' ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _pulsaOrKuota = 'PULSA';
                          _selectedProduct = _pulsaPackages.first;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Kuota Internet')),
                      selected: _pulsaOrKuota == 'KUOTA',
                      selectedColor: const Color(0xFF2948FF),
                      labelStyle: TextStyle(
                        color: _pulsaOrKuota == 'KUOTA' ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _pulsaOrKuota = 'KUOTA';
                          _selectedProduct = _kuotaPackages.first;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedProvider,
                decoration: const InputDecoration(
                  labelText: 'Pilih Operator',
                  prefixIcon: Icon(Icons.sim_card_outlined),
                ),
                items: _telcoProviders.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedProvider = v);
                },
              ),
              const SizedBox(height: 14),
            ],

            if (widget.serviceType == BillServiceType.games) ...[
              const Text('Pilih Game', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _gameCatalog.keys.map((game) {
                  final isSelected = _selectedProvider == game;
                  return ChoiceChip(
                    avatar: Icon(
                      Icons.sports_esports,
                      size: 18,
                      color: isSelected ? Colors.white : const Color(0xFF651FFF),
                    ),
                    label: Text(game),
                    selected: isSelected,
                    selectedColor: const Color(0xFF651FFF),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedProvider = game;
                        _selectedProduct = _gameCatalog[game]!.first;
                        _customerCtrl.clear();
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  controller: _customerCtrl,
                  keyboardType: _selectedProvider == 'Roblox' ? TextInputType.text : TextInputType.text,
                  decoration: InputDecoration(
                    labelText: _customerLabel,
                    hintText: _customerHint,
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? '$_customerLabel wajib diisi' : null,
                ),
              ),
            ),
            const SizedBox(height: 18),

            const Text('Pilih Paket / Nominal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            ...packages.map((pkg) {
              final isSelected = _selectedProduct?['name'] == pkg['name'];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFF2948FF) : Colors.grey.shade200,
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: ListTile(
                  onTap: () => setState(() => _selectedProduct = pkg),
                  title: Text(pkg['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text(
                    _currencyFormat.format(pkg['price']),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isSelected ? const Color(0xFF2948FF) : Colors.black87,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _goToPinStep,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinStep() {
    final productName = _selectedProduct?['name'] as String? ?? '-';
    final price = (_selectedProduct?['price'] as num?)?.toDouble() ?? 0;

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
                    const Text('Ringkasan Pembayaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const Divider(height: 20),
                    _InfoRow('Layanan', _selectedProvider),
                    const SizedBox(height: 6),
                    _InfoRow('Produk', productName),
                    const SizedBox(height: 6),
                    _InfoRow('Nomor Tujuan', _customerCtrl.text.trim()),
                    const SizedBox(height: 6),
                    _InfoRow('Total Bayar', _currencyFormat.format(price), bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Icon(Icons.lock_outline, size: 48, color: Color(0xFF2948FF)),
            const SizedBox(height: 10),
            const Text('Masukkan PIN Transaksi', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            TextFormField(
              controller: _pinCtrl,
              autofocus: true,
              obscureText: true,
              maxLength: 6,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(labelText: 'PIN (6 Digit)', prefixIcon: Icon(Icons.pin_outlined)),
              validator: (v) => (v == null || v.length != 6) ? 'PIN harus 6 digit' : null,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _submitPayment,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Bayar Sekarang'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptStep() {
    final tokenNumber = _receiptResult?['token_number']?.toString();
    final tx = _receiptResult?['transaction'] as Map<String, dynamic>?;
    final txHash = tx?['transaction_hash']?.toString() ?? '-';
    final blockIndex = tx?['block']?['index']?.toString() ?? '-';
    final blockHash = tx?['block']?['hash']?.toString() ?? '-';
    final price = (_selectedProduct?['price'] as num?)?.toDouble() ?? 0;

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
          const Text('Pembayaran Berhasil!', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(height: 4),
          Text(_currencyFormat.format(price), textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),

          if (tokenNumber != null && tokenNumber.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.amber.shade400),
              ),
              child: Column(
                children: [
                  const Text('Kode Token Listrik PLN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                  const SizedBox(height: 8),
                  SelectableText(
                    tokenNumber,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: tokenNumber));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Token PLN disalin!')));
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin Token'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow('Layanan', _selectedProvider),
                  const SizedBox(height: 8),
                  _InfoRow('Produk', _selectedProduct?['name'] as String? ?? '-'),
                  const SizedBox(height: 8),
                  _InfoRow('Tujuan', _customerCtrl.text.trim()),
                  const Divider(height: 24),
                  const Text('Verifikasi Blockchain', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2948FF))),
                  const SizedBox(height: 6),
                  _InfoRow('Block Index', '#$blockIndex'),
                  const SizedBox(height: 4),
                  _InfoRow('Tx Hash', txHash, monospace: true),
                  const SizedBox(height: 4),
                  _InfoRow('Block Hash', blockHash, monospace: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  final bool bold, monospace;

  const _InfoRow(this.label, this.value, {this.bold = false, this.monospace = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: monospace ? 11 : 13,
              fontFamily: monospace ? 'monospace' : null,
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
