import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/paged_list.dart';
import '../widgets/empty_state.dart';
import '../widgets/paged_footer.dart';
import 'invoice_view_screen.dart';
import '../utils/live_refresh.dart';

/// Payments received this month: the list behind the dashboard card.
class CollectionsScreen extends StatefulWidget {
  final String? currencyId;
  const CollectionsScreen({super.key, this.currencyId});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen>
    with LiveRefresh<CollectionsScreen> {
  @override
  void onDataChanged() => _list.refresh(silent: true);

  late final PagedList _list = PagedList((offset, limit) =>
      ApiService.getCollections(
          offset: offset, limit: limit, currency: widget.currencyId));
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _list.addListener(() {
      if (mounted) setState(() {});
    });
    _list.refresh();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) _list.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Collected this month')),
      body: _list.loading
          ? const Center(child: CircularProgressIndicator())
          : _list.error != null
              ? EmptyState(
                  icon: Icons.cloud_off_outlined,
                  message: _list.error!,
                  actionLabel: 'Retry',
                  onAction: () => _list.refresh())
              : _list.items.isEmpty
                  ? const EmptyState(
                      icon: Icons.payments_outlined,
                      message: 'No payments received this month')
                  : RefreshIndicator(
                      onRefresh: () => _list.refresh(silent: true),
                      child: ListView.builder(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _list.items.length + 1,
                        itemBuilder: (context, index) {
                          if (index == _list.items.length) {
                            return PagedFooter(list: _list);
                          }
                          final p = _list.items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              title: Text((p['company'] ?? '').toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                  '${p['invoice_number']} · ${p['date']}'),
                              trailing: Text('${p['symbol']}${p['amount']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => InvoiceViewScreen(
                                        invoiceId: p['invoice_id'].toString())),
                              ).then((_) => _list.refresh(silent: true)),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
