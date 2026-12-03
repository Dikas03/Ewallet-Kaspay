import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/feature_icon_badge.dart';
import '../../../core/widgets/kaspay_logo.dart';
import '../../../models/user_model.dart';
import '../../../providers/auth_provider.dart';
import '../../blockchain/screens/blockchain_explorer_screen.dart';
import '../../finance/screens/finance_screen.dart';
import '../../transaction/screens/bills_and_games_screen.dart';
import '../../transaction/screens/history_screen.dart';
import '../../transaction/screens/qr_code_screen.dart';
import '../../transaction/screens/topup_screen.dart';
import '../../transaction/screens/transfer_screen.dart';
import '../../transaction/screens/withdraw_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  bool _balanceVisible = true;

  final _currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return authState.when(
      data: (user) {
        if (user == null) return const SizedBox();
        return Scaffold(
          body: IndexedStack(
            index: _currentIndex,
            children: [
              _buildHomeTab(user),
              const HistoryScreen(),
              const BlockchainExplorerScreen(),
              _buildProfileTab(user),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (i) => setState(() => _currentIndex = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Beranda'),
                NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded), label: 'Riwayat'),
                NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield_rounded), label: 'Blockchain'),
                NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'Profil'),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }

  Widget _buildHomeTab(UserModel user) {
    final phoneAccount = user.wallet?.walletAddress ?? user.phone;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE9EEFF), Color(0xFFF5F8FF), Color(0xFFE7FAF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: RefreshIndicator(
        onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Stack(
            children: [
              // Latar melengkung gradien di bagian atas
              Container(
                height: 225,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E3CFF), Color(0xFF5E35B1), Color(0xFF00897B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(36),
                    bottomRight: Radius.circular(36),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -40,
                      top: -30,
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      left: -30,
                      bottom: 10,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Konten utama
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Brand + User
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.25),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const KaspayLogo(size: 42),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'Kaspay',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF64FFDA).withOpacity(0.22),
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: const Color(0xFF64FFDA).withOpacity(0.5)),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.verified_user, size: 11, color: Color(0xFF64FFDA)),
                                            SizedBox(width: 4),
                                            Text(
                                              'Blockchain Secured',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF64FFDA),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Halo, ${user.name}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              tooltip: 'Segarkan Saldo',
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                              onPressed: () => ref.read(authProvider.notifier).refreshProfile(),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Kartu Saldo Premium
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF312E81)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white.withOpacity(0.16)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E3CFF).withOpacity(0.28),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -25,
                              top: -25,
                              child: Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFF38BDF8).withOpacity(0.28),
                                      Colors.transparent,
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          // Aksen chip EMV kartu
                                          Container(
                                            width: 30,
                                            height: 22,
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                                              ),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          const Text(
                                            'SALDO KASPAY',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.1,
                                            ),
                                          ),
                                        ],
                                      ),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(20),
                                        onTap: () => setState(() => _balanceVisible = !_balanceVisible),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.14),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                _balanceVisible ? Icons.visibility : Icons.visibility_off,
                                                color: Colors.white,
                                                size: 15,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                _balanceVisible ? 'Sembunyi' : 'Lihat',
                                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    _balanceVisible
                                        ? _currencyFormat.format(user.wallet?.balance ?? 0)
                                        : 'Rp ••••••••',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: phoneAccount));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Nomor HP disalin!')),
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: Colors.white.withOpacity(0.15)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.phone_android, color: Color(0xFF64FFDA), size: 14),
                                              const SizedBox(width: 6),
                                              Text(
                                                'No. HP: $phoneAccount',
                                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                              ),
                                              const SizedBox(width: 6),
                                              const Icon(Icons.copy, color: Colors.white70, size: 13),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF10B981).withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          'SHA-256',
                                          style: TextStyle(
                                            color: Color(0xFF34D399),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Panel Menu Utama (5 Aksi Glossy)
                      _SectionCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _QuickActionButton(
                              icon: Icons.send_rounded,
                              label: 'Transfer',
                              colors: const [Color(0xFF2948FF), Color(0xFF00B0FF)],
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const TransferScreen()));
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.add_card_rounded,
                              label: 'Top Up',
                              colors: const [Color(0xFF00BFA5), Color(0xFF1DE9B6)],
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const TopUpScreen()));
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.payments_rounded,
                              label: 'Tarik Tunai',
                              colors: const [Color(0xFFE91E63), Color(0xFFFF5252)],
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const WithdrawScreen()));
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.qr_code_scanner_rounded,
                              label: 'QR Code',
                              colors: const [Color(0xFF651FFF), Color(0xFFD500F9)],
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const QrCodeScreen()));
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.shield_rounded,
                              label: 'Blockchain',
                              colors: const [Color(0xFFFF6D00), Color(0xFFFFC400)],
                              onTap: () => setState(() => _currentIndex = 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section: Tagihan & Hiburan
                      const _SectionHeader(
                        title: 'Tagihan & Hiburan',
                        subtitle: 'Bayar cepat tercatat di Blockchain',
                        icon: Icons.bolt_rounded,
                        color: Color(0xFF2948FF),
                      ),
                      const SizedBox(height: 10),
                      _SectionCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _QuickActionButton(
                              icon: Icons.wifi_tethering_rounded,
                              label: 'Pulsa & Kuota',
                              colors: const [Color(0xFF0288D1), Color(0xFF3D5AFE)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BillsAndGamesScreen(serviceType: BillServiceType.pulsaKuota),
                                  ),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.electric_bolt_rounded,
                              label: 'Token Listrik',
                              colors: const [Color(0xFFF57C00), Color(0xFFFFD600)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BillsAndGamesScreen(serviceType: BillServiceType.tokenListrik),
                                  ),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.health_and_safety_rounded,
                              label: 'BPJS',
                              colors: const [Color(0xFF2E7D32), Color(0xFF00E676)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BillsAndGamesScreen(serviceType: BillServiceType.bpjs),
                                  ),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.sports_esports_rounded,
                              label: 'Top Up Game',
                              colors: const [Color(0xFF7B1FA2), Color(0xFFFF4081)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const BillsAndGamesScreen(serviceType: BillServiceType.games),
                                  ),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section: Layanan Keuangan
                      const _SectionHeader(
                        title: 'Layanan Keuangan',
                        subtitle: 'Kelola tabungan, pinjaman & deposito',
                        icon: Icons.account_balance_rounded,
                        color: Color(0xFF00897B),
                      ),
                      const SizedBox(height: 10),
                      _SectionCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _QuickActionButton(
                              icon: Icons.savings_rounded,
                              label: 'Tabungan',
                              colors: const [Color(0xFF00897B), Color(0xFF26C6DA)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const FinanceScreen(initialTab: 0)),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.request_quote_rounded,
                              label: 'Pinjaman',
                              colors: const [Color(0xFFE65100), Color(0xFFFF9100)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const FinanceScreen(initialTab: 1)),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                            _QuickActionButton(
                              icon: Icons.trending_up_rounded,
                              label: 'Deposito',
                              colors: const [Color(0xFF283593), Color(0xFF448AFF)],
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const FinanceScreen(initialTab: 2)),
                                );
                                ref.read(authProvider.notifier).refreshProfile();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Cyber Web3 Banner: Validasi & Audit Blockchain
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _currentIndex = 2),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF1D4ED8)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF312E81).withOpacity(0.25),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const FeatureIconBadge(
                                icon: Icons.verified_user_rounded,
                                colors: [Color(0xFF00BFA5), Color(0xFF38BDF8)],
                                size: 50,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          'Validasi & Audit Blockchain',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF34D399).withOpacity(0.2),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'LIVE',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF34D399),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Cek integritas blok SHA-256 & deteksi perubahan data secara real-time.',
                                      style: TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Shortcut Riwayat Transaksi
                      _SectionCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: const FeatureIconBadge(
                            icon: Icons.receipt_long_rounded,
                            colors: [Color(0xFF00897B), Color(0xFF26A69A)],
                            size: 44,
                          ),
                          title: const Text('Riwayat Transaksi', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text('Lihat semua mutasi & hash transaksi Anda', style: TextStyle(fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => setState(() => _currentIndex = 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTab(UserModel user) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE9EEFF), Color(0xFFF5F8FF), Color(0xFFE7FAF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3CFF), Color(0xFF651FFF), Color(0xFF00BFA5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2948FF).withOpacity(0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: Colors.white,
                    child: Text(
                      user.name[0].toUpperCase(),
                      style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Color(0xFF2948FF)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(user.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const FeatureIconBadge(
                      icon: Icons.phone_android_rounded,
                      colors: [Color(0xFF2948FF), Color(0xFF00B0FF)],
                      size: 40,
                    ),
                    title: const Text('Nomor HP', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(user.phone),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: FeatureIconBadge(
                      icon: Icons.verified_user_rounded,
                      colors: [Color(0xFF00BFA5), Color(0xFF1DE9B6)],
                      size: 40,
                    ),
                    title: Text('Keamanan Akun', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('PIN 6-Digit & Ledger SHA-256 Aktif'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const FeatureIconBadge(
                  icon: Icons.logout_rounded,
                  colors: [Color(0xFFD32F2F), Color(0xFFFF5252)],
                  size: 40,
                ),
                title: const Text('Keluar dari Kaspay', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                onTap: () => ref.read(authProvider.notifier).logout(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
            Text(subtitle, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
          ],
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SectionCard({
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3CFF).withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          children: [
            FeatureIconBadge(icon: icon, colors: colors, size: 50),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
