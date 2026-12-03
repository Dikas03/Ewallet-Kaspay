import 'package:flutter/material.dart';
import '../../../core/api/api_client.dart';
import '../../../models/user_model.dart';

class BlockchainExplorerScreen extends StatefulWidget {
  const BlockchainExplorerScreen({super.key});

  @override
  State<BlockchainExplorerScreen> createState() => _BlockchainExplorerScreenState();
}

class _BlockchainExplorerScreenState extends State<BlockchainExplorerScreen> {
  List<BlockModel> _blocks = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  bool _isValidating = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final blocksData = await apiClient.getBlocks();
      final statsData = await apiClient.getBlockchainStats();
      final blocks = (blocksData['data'] as List)
          .map((e) => BlockModel.fromJson(e))
          .toList();
      if (mounted) {
        setState(() {
          _blocks = blocks;
          _stats = statsData;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _validateChain() async {
    setState(() => _isValidating = true);
    try {
      final result = await apiClient.validateBlockchain();
      await _loadData();
      if (mounted) _showValidationDialog(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isValidating = false);
    }
  }

  void _showValidationDialog(Map<String, dynamic> result) {
    final isValid = result['chain_valid'] as bool;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              isValid ? Icons.verified_rounded : Icons.warning_amber_rounded,
              color: isValid ? Colors.green : Colors.red,
              size: 28,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isValid ? 'Blockchain Valid!' : 'Manipulasi Terdeteksi!',
                style: TextStyle(color: isValid ? Colors.green.shade800 : Colors.red.shade800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(result['message']),
            const SizedBox(height: 10),
            Text('Total blok diperiksa: ${result['total_blocks']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            if (!isValid) ...[
              const SizedBox(height: 10),
              const Text('Blok yang bermasalah:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              ...(result['blocks'] as List)
                  .where((b) => b['tampered'] == true)
                  .map((b) => Text('• Block #${b['index']}', style: const TextStyle(color: Colors.red))),
            ],
          ],
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blockchain Explorer'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE9EEFF), Color(0xFFF5F8FF), Color(0xFFE7FAF5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
              children: [
                if (_stats != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2948FF), Color(0xFF651FFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(label: 'Total Blok', value: '${_stats!['total_blocks']}', icon: Icons.view_in_ar_rounded),
                        _StatItem(label: 'Blok Valid', value: '${_stats!['valid_blocks']}', icon: Icons.check_circle, color: Colors.greenAccent),
                        _StatItem(label: 'Terubah', value: '${_stats!['invalid_blocks']}', icon: Icons.error, color: Colors.orangeAccent),
                      ],
                    ),
                  ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ElevatedButton.icon(
                    onPressed: _isValidating ? null : _validateChain,
                    icon: _isValidating
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.verified_user_rounded),
                    label: Text(_isValidating ? 'Memvalidasi Chain...' : 'Validasi Integritas Blockchain'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF651FFF),
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _blocks.length,
                      itemBuilder: (_, i) => _BlockTile(block: _blocks[i]),
                    ),
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;

  const _StatItem({required this.label, required this.value, required this.icon, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}

class _BlockTile extends StatelessWidget {
  final BlockModel block;

  const _BlockTile({required this.block});

  @override
  Widget build(BuildContext context) {
    final isValid = block.isValid;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isValid ? Colors.green.shade200 : Colors.red.shade400, width: 1.5),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isValid ? Colors.green.shade50 : Colors.red.shade50,
          child: Text(
            '#${block.index}',
            style: TextStyle(
              color: isValid ? Colors.green.shade700 : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        title: Row(
          children: [
            Text('Block #${block.index}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isValid ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isValid ? 'VALID' : 'TAMPERED',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isValid ? Colors.green.shade700 : Colors.red,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(block.timestamp, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HashRow('Hash:', block.hash),
                  const SizedBox(height: 6),
                  _HashRow('Prev Hash:', block.previousHash),
                  const SizedBox(height: 6),
                  Text('Nonce: ${block.nonce}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('Data: ${block.data}', style: const TextStyle(fontSize: 11, color: Colors.black87)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HashRow extends StatelessWidget {
  final String label, value;
  const _HashRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: Color(0xFF2948FF)),
          ),
        ),
      ],
    );
  }
}
