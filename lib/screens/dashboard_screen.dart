import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../widgets/animated_entry.dart';
import '../widgets/app_drawer.dart';
import '../widgets/currency_selector.dart';
import 'collections_screen.dart';
import 'customers_screen.dart';
import 'invoices_screen.dart';
import '../utils/live_refresh.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with LiveRefresh<DashboardScreen> {
  @override
  void onDataChanged() => _fetchStats();

  Map<String, dynamic>? _stats;
  String? _currencyId; // null = the base currency
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    if (mounted)
      Provider.of<AuthProvider>(context, listen: false).fetchPermissions();
    try {
      _currencyId ??= await CurrencyPref.load();
      final data = await ApiService.getDashboardStats(currency: _currencyId);
      if (data['status'] == true) {
        setState(() {
          _stats = data['data'];
          _currencyId = data['data']['currency_id']?.toString();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = data['message'] ?? 'Unknown error from API';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Cannot reach the server. Check Wi-Fi and the server '
              'address (login screen > Server), then pull down to retry.';
          _isLoading = false;
        });
      }
    }
  }

  /// Opens the list behind a card, then reloads the totals on return.
  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        ;
  }

  void _openInvoices(String status, String title) => _open(InvoicesScreen(
      initialStatus: status, currencyId: _currencyId, title: title));

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedEntry(
                        index: 0,
                        child: _buildHero(theme, authProvider.userName)),
                    const SizedBox(height: 20),
                    if (_stats != null)
                      CurrencySelector(
                        currencies: (_stats!['currencies'] as List?) ?? [],
                        selectedId: _currencyId ?? '',
                        onSelected: (id) {
                          setState(() => _currencyId = id);
                          CurrencyPref.save(id);
                          _fetchStats();
                        },
                      ),
                    if (_stats != null) _buildStats(theme),
                    if (_stats == null && _error != null)
                      Text(
                        'Error loading dashboard:\n$_error',
                        style: const TextStyle(color: Colors.red),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHero(ThemeData theme, String? userName) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.colorScheme.primary, const Color(0xFF1A5FD0)],
        ),
        boxShadow: [
          BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '${userName ?? ''} 👋',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text("Here's how your business is doing",
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle),
            child: const Icon(Icons.insights_rounded,
                color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(ThemeData theme) {
    final s = _stats!;
    // no symbol set for this currency: show its code (e.g. "AED ") instead of
    // a wrong "$"
    var sym = (s['currency_symbol'] ?? '').toString().trim();
    if (sym.isEmpty) {
      final cur = (s['currencies'] as List? ?? []).firstWhere(
          (c) => c['id'].toString() == '${s['currency_id']}',
          orElse: () => null);
      final name = (cur?['name'] ?? '').toString().trim();
      sym = name.isEmpty ? '' : '$name ';
    }
    // the server sends only the cards this role may see
    final cards = <_Stat>[
      if (s.containsKey('total_active_customers'))
        _Stat('Active Customers', s['total_active_customers'],
            Icons.people_alt_outlined, theme.colorScheme.primary,
            onTap: () => _open(const CustomersScreen(initialStatus: '1'))),
      if (s.containsKey('collected_this_month'))
        _Stat('Collected this month', s['collected_this_month'],
            Icons.payments_outlined, const Color(0xFF0F9D58),
            money: true,
            symbol: sym,
            onTap: () => _open(CollectionsScreen(currencyId: _currencyId))),
      if (s.containsKey('unpaid_invoices_count')) ...[
        _Stat(
            '${s['unpaid_invoices_count']} Unpaid Invoices',
            s['unpaid_invoices_amount'],
            Icons.receipt_long_outlined,
            const Color(0xFFF9AB00),
            money: true,
            symbol: sym,
            onTap: () => _openInvoices('open', 'Unpaid Invoices')),
        _Stat(
            '${s['paid_invoices_count']} Paid Invoices',
            s['paid_invoices_amount'],
            Icons.check_circle_outline,
            const Color(0xFF34A853),
            money: true,
            symbol: sym,
            onTap: () => _openInvoices('2', 'Paid Invoices')),
        _Stat(
            '${s['overdue_invoices_count']} Overdue Invoices',
            s['overdue_invoices_amount'],
            Icons.warning_amber_rounded,
            theme.colorScheme.error,
            money: true,
            symbol: sym,
            onTap: () => _openInvoices('4', 'Overdue Invoices')),
        _Stat(
            '${s['draft_invoices_count']} Draft Invoices',
            s['draft_invoices_amount'],
            Icons.edit_document,
            Colors.grey.shade600,
            money: true,
            symbol: sym,
            onTap: () => _openInvoices('6', 'Draft Invoices')),
      ],
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final cols = constraints.maxWidth >= 900
            ? 4
            : (constraints.maxWidth >= 600 ? 3 : 2);
        final cardWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < cards.length; i++)
              SizedBox(
                width: cardWidth,
                child: AnimatedEntry(
                    index: i + 1, child: _buildStatCard(cards[i])),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(_Stat stat) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE6E8EC)),
      ),
      child: InkWell(
        onTap: stat.onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: stat.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(stat.icon, color: stat.color, size: 22),
          ),
          const SizedBox(height: 14),
          _CountUp(raw: stat.value, money: stat.money, symbol: stat.symbol),
          const SizedBox(height: 4),
          Text(
            stat.title,
            style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
        ),
      ),
    );
  }
}

/// 1,234.56 up to 999,999.99; from a million on 1.23M / 4.50B / 3.20T, so a
/// huge total stays readable on a narrow card instead of shrinking to nothing.
String formatAmount(double v) {
  final abs = v.abs();
  const units = [(1e12, 'T'), (1e9, 'B'), (1e6, 'M')];
  for (final (size, suffix) in units) {
    if (abs >= size) return '${(v / size).toStringAsFixed(2)}$suffix';
  }
  final parts = abs.toStringAsFixed(2).split('.');
  final grouped =
      parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${v < 0 ? '-' : ''}$grouped.${parts[1]}';
}

class _Stat {
  final String title;
  final dynamic value;
  final IconData icon;
  final Color color;
  final bool money;
  final String symbol;
  final VoidCallback onTap;
  const _Stat(this.title, this.value, this.icon, this.color,
      {required this.onTap, this.money = false, this.symbol = '\$'});
}

/// Number that counts up from zero when it first appears.
class _CountUp extends StatelessWidget {
  final dynamic raw;
  final bool money;
  final String symbol;
  const _CountUp({required this.raw, required this.money, this.symbol = '\$'});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
        fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF1F2937));
    final target = double.tryParse(raw.toString());
    if (target == null) {
      return Text(money ? '$symbol$raw' : raw.toString(), style: style);
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: target),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text(
            money ? '$symbol${formatAmount(v)}' : v.round().toString(),
            style: style),
      ),
    );
  }
}
