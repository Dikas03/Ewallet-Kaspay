import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/api/api_client.dart';

class FinanceScreen extends StatefulWidget {
  final int initialTab; // 0: Tabungan, 1: Pinjaman, 2: Deposito

  const FinanceScreen({super.key, this.initialTab = 0});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isLoading = true;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await apiClient.getFinanceProducts();
      if (mounted) {
        setState(() {
          _summary = (data['summary'] as Map<String, dynamic>?) ?? {};
          _items = ((data['items'] as List?) ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data: ${ApiClient.extractErrorMessage(e)}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showCreateDialog(String category) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(
      text: category == 'SAVINGS'
          ? 'Tabungan Impian'
          : (category == 'LOAN' ? 'Pinjaman Dana Tunai' : 'Deposito Berjangka'),
    );
    final amountCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    int tenor = 3;
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            category == 'SAVINGS'
                ? 'Buat Tabungan Baru'
                : (category == 'LOAN' ? 'Ajukan Pinjaman' : 'Buka Deposito'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Nama / Tujuan'),
                    validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp '),
                    validator: (v) {
                      final n = double.tryParse(v!.replaceAll('.', ''));
                      if (n == null || n < 10000) return 'Minimal Rp 10.000';
                      return null;
                    },
                  ),
                  if (category != 'SAVINGS') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: tenor,
                      decoration: const InputDecoration(labelText: 'Tenor (Bulan)'),
                      items: (category == 'LOAN' ? [3, 6, 12] : [1, 3, 6, 12])
                          .map((m) => DropdownMenuItem(value: m, child: Text('$m Bulan')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => tenor = v);
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pinCtrl,
                    obscureText: true,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'PIN Transaksi (6 digit)'),
                    validator: (v) => v!.length != 6 ? 'PIN harus 6 digit' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => submitting = true);
                      try {
                        final res = await apiClient.createFinanceProduct(
                          category: category,
                          title: titleCtrl.text.trim(),
                          amount: double.parse(amountCtrl.text.replaceAll('.', '')),
                          tenorMonths: category == 'SAVINGS' ? null : tenor,
                          pin: pinCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(res['message'].toString()), backgroundColor: Colors.green),
                          );
                          _loadData();
                        }
                      } catch (e) {
                        setDialogState(() => submitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(ApiClient.extractErrorMessage(e)), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Konfirmasi'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showActionDialog(Map<String, dynamic> item, String action, String label, {bool askAmount = false}) async {
    final formKey = GlobalKey<FormState>();
    final amountCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(label),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item['title'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (askAmount) ...[
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nominal', prefixText: 'Rp '),
                    validator: (v) {
                      final n = double.tryParse(v!.replaceAll('.', ''));
                      if (n == null || n < 1000) return 'Nominal tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: pinCtrl,
                  obscureText: true,
                  maxLength: 6,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'PIN Transaksi (6 digit)'),
                  validator: (v) => v!.length != 6 ? 'PIN harus 6 digit' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => submitting = true);
                      try {
                        final res = await apiClient.financeAction(
                          id: item['id'] as int,
                          action: action,
                          amount: askAmount ? double.parse(amountCtrl.text.replaceAll('.', '')) : null,
                          pin: pinCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(res['message'].toString()), backgroundColor: Colors.green),
                          );
                          _loadData();
                        }
                      } catch (e) {
                        setDialogState(() => submitting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(ApiClient.extractErrorMessage(e)), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              child: submitting
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Proses'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Layanan Keuangan'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData)],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.savings_outlined), text: 'Tabungan'),
            Tab(icon: Icon(Icons.request_quote_outlined), text: 'Pinjaman'),
            Tab(icon: Icon(Icons.trending_up), text: 'Deposito'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCategoryTab('SAVINGS', 'Total Tabungan Aktif', _summary['savings_total'] ?? 0, const Color(0xFF00897B)),
                _buildCategoryTab('LOAN', 'Sisa Tagihan Pinjaman', _summary['loan_total'] ?? 0, const Color(0xFFE65100)),
                _buildCategoryTab('DEPOSIT', 'Total Deposito Aktif', _summary['deposit_total'] ?? 0, const Color(0xFF2948FF)),
              ],
            ),
    );
  }

  Widget _buildCategoryTab(String category, String summaryLabel, dynamic summaryTotal, Color color) {
    final list = _items.where((e) => e['category'] == category).toList();
    final total = double.tryParse(summaryTotal.toString()) ?? 0;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, color.withOpacity(0.75)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summaryLabel, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Text(
                  _currencyFormat.format(total),
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: color),
                  onPressed: () => _showCreateDialog(category),
                  icon: const Icon(Icons.add),
                  label: Text(
                    category == 'SAVINGS'
                        ? 'Buat Tabungan Baru'
                        : (category == 'LOAN' ? 'Ajukan Pinjaman' : 'Buka Deposito'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (list.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('Belum ada data ${category.toLowerCase()}', style: const TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...list.map((item) => _buildProductCard(item)),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item) {
    final category = item['category'] as String;
    final status = item['status'] as String;
    final isActive = status == 'ACTIVE';
    final amount = double.tryParse(
          (category == 'DEPOSIT' ? item['principal_amount'] : item['current_amount']).toString(),
        ) ??
        0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(item['title'].toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green.shade50 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.green.shade700 : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_currencyFormat.format(amount), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Bunga: ${item['interest_rate']}%${item['tenor_months'] != null ? ' • Tenor: ${item['tenor_months']} bulan' : ''}${item['maturity_date'] != null ? ' • Jatuh Tempo: ${item['maturity_date']}' : ''}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            if (isActive) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (category == 'SAVINGS') ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showActionDialog(item, 'topup', 'Setor Tambahan', askAmount: true),
                        child: const Text('Setor'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showActionDialog(item, 'withdraw', 'Tarik ke Saldo Utama'),
                        child: const Text('Tarik Dana'),
                      ),
                    ),
                  ] else if (category == 'LOAN') ...[
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showActionDialog(item, 'repay', 'Bayar / Lunasi Pinjaman'),
                        child: const Text('Lunasi Pinjaman'),
                      ),
                    ),
                  ] else if (category == 'DEPOSIT') ...[
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showActionDialog(item, 'withdraw', 'Cairkan Deposito + Bunga'),
                        child: const Text('Cairkan Deposito'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
