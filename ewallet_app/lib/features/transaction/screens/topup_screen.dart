import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';

class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  String _selectedMethod = 'BANK_TRANSFER';
  bool _isLoading = false;

  final _methods = [
    {'value': 'BANK_TRANSFER', 'label': 'Transfer Bank', 'subtitle': 'BCA, BRI, BNI, Mandiri', 'icon': Icons.account_balance},
    {'value': 'CREDIT_CARD', 'label': 'Kartu Kredit', 'subtitle': 'Visa / Mastercard', 'icon': Icons.credit_card},
    {'value': 'VIRTUAL_ACCOUNT', 'label': 'Virtual Account', 'subtitle': 'Verifikasi otomatis', 'icon': Icons.qr_code},
    {'value': 'ALFAMART', 'label': 'Alfamart', 'subtitle': 'Bayar di kasir Alfamart', 'icon': Icons.storefront},
    {'value': 'INDOMARET', 'label': 'Indomaret', 'subtitle': 'Bayar di kasir Indomaret', 'icon': Icons.local_convenience_store},
  ];

  final _quickAmounts = [50000, 100000, 200000, 500000, 1000000];

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _topUp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final result = await apiClient.topUp(
        amount: double.parse(_amountCtrl.text.replaceAll('.', '')),
        method: _selectedMethod,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Top Up gagal: ${ApiClient.extractErrorMessage(e)}'),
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
      appBar: AppBar(title: const Text('Top Up Saldo')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Nominal Top Up', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Top Up',
                          prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                          prefixText: 'Rp ',
                          helperText: 'Minimal Top Up Rp 10.000',
                        ),
                        validator: (v) {
                          if (v!.isEmpty) return 'Jumlah wajib diisi';
                          final amount = double.tryParse(v.replaceAll('.', ''));
                          if (amount == null || amount < 10000) return 'Minimal Rp 10.000';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickAmounts.map((amount) {
                          final label = amount >= 1000000 ? 'Rp ${amount ~/ 1000000}jt' : 'Rp ${amount ~/ 1000}rb';
                          return ActionChip(
                            label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                            onPressed: () => setState(() => _amountCtrl.text = amount.toString()),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Pilih Metode Pembayaran', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ..._methods.map((m) {
                final val = m['value'] as String;
                final isSelected = _selectedMethod == val;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected ? const Color(0xFF2948FF) : Colors.grey.shade200,
                      width: isSelected ? 1.8 : 1,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => setState(() => _selectedMethod = val),
                    leading: CircleAvatar(
                      backgroundColor: isSelected ? const Color(0xFF2948FF).withOpacity(0.12) : Colors.grey.shade100,
                      child: Icon(
                        m['icon'] as IconData,
                        color: isSelected ? const Color(0xFF2948FF) : Colors.grey.shade700,
                      ),
                    ),
                    title: Text(m['label'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(m['subtitle'] as String, style: const TextStyle(fontSize: 12)),
                    trailing: Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: isSelected ? const Color(0xFF2948FF) : Colors.grey,
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isLoading ? null : _topUp,
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Top Up Sekarang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
