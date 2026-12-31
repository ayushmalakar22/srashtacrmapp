import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/form_section.dart';

/// Admin only: the company logo, the notes/terms printed on new invoices and
/// estimates, and the exchange rates used to convert item prices.
class CompanySettingsScreen extends StatefulWidget {
  const CompanySettingsScreen({super.key});

  @override
  State<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends State<CompanySettingsScreen> {
  static const _types = ['invoice', 'estimate'];
  static const _keys = ['clientnote', 'terms'];

  bool _loading = true;
  bool _saving = false;
  bool _uploading = false;
  String? _error;
  String _logoPath = '';
  List _currencies = [];
  final _texts = {
    for (final t in _types)
      for (final k in _keys) '$t.$k': TextEditingController()
  };
  final Map<String, TextEditingController> _rates = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [..._texts.values, ..._rates.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.getCompanySettings();
      if (!mounted) return;
      if (res['status'] != true) {
        _error = res['message']?.toString() ?? 'Failed to load';
      } else {
        final d = res['data'];
        _logoPath = '${d['logo_path'] ?? ''}';
        for (final t in _types) {
          for (final k in _keys) {
            _texts['$t.$k']!.text = '${d['texts']?[t]?[k] ?? ''}';
          }
        }
        _currencies = (d['currencies'] as List? ?? []);
        final saved = d['exchange_rates'] is Map ? d['exchange_rates'] : {};
        for (final c in _currencies) {
          final id = c['id'].toString();
          (_rates[id] ??= TextEditingController()).text = '${saved[id] ?? ''}';
        }
      }
    } catch (_) {
      _error = 'Cannot reach the server. Check Wi-Fi and try again.';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _snack(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickLogo() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final res = await ApiService.uploadCompanyLogo(picked.path);
      if (!mounted) return;
      if (res['status'] == true) _logoPath = '${res['data']['logo_path']}';
      _snack('${res['message']}');
    } catch (_) {
      if (mounted) _snack('Could not upload the logo');
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final res = await ApiService.saveCompanySettings({
        'texts': {
          for (final t in _types)
            t: {for (final k in _keys) k: _texts['$t.$k']!.text}
        },
        'exchange_rates': {
          for (final e in _rates.entries) e.key: e.value.text.trim()
        },
      });
      if (mounted) _snack('${res['message']}');
    } catch (_) {
      if (mounted) _snack('Could not save. Check Wi-Fi and try again.');
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _text(String id, String label) => TextField(
        controller: _texts[id],
        minLines: 2,
        maxLines: 8,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label),
      );

  @override
  Widget build(BuildContext context) {
    final server = ApiService.baseUrl.replaceFirst(RegExp(r'/mobile_api$'), '');
    final base = _currencies.where((c) => '${c['isdefault']}' == '1');
    final baseSymbol = base.isEmpty ? '' : '${base.first['symbol']}';

    return Scaffold(
      appBar: AppBar(title: const Text('Company Settings')),
      bottomNavigationBar: _loading || _error != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyState(
                  icon: Icons.cloud_off_outlined,
                  message: _error!,
                  actionLabel: 'Retry',
                  onAction: _load)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FormSection(
                        index: 0,
                        title: 'Company Logo',
                        icon: Icons.image_outlined,
                        children: [
                          SizedBox(
                            height: 90,
                            child: _logoPath.isEmpty
                                ? const Center(child: Text('No logo yet'))
                                : Image.network('$server/$_logoPath',
                                    errorBuilder: (_, __, ___) => const Center(
                                        child: Text('Could not show logo'))),
                          ),
                          OutlinedButton.icon(
                            onPressed: _uploading ? null : _pickLogo,
                            icon: const Icon(Icons.upload_outlined),
                            label: Text(_uploading
                                ? 'Uploading...'
                                : (_logoPath.isEmpty
                                    ? 'Add logo'
                                    : 'Change logo')),
                          ),
                        ],
                      ),
                      FormSection(
                        index: 1,
                        title: 'Exchange Rates',
                        icon: Icons.currency_exchange,
                        children: [
                          for (final c in _currencies)
                            if ('${c['isdefault']}' != '1')
                              TextField(
                                controller: _rates[c['id'].toString()],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                    labelText:
                                        '1 ${c['name']} = how many $baseSymbol?'),
                              ),
                        ],
                      ),
                      FormSection(
                        index: 2,
                        title: 'Invoice PDF',
                        icon: Icons.receipt_long_outlined,
                        children: [
                          _text('invoice.clientnote', 'Default Client Note'),
                          _text('invoice.terms', 'Default Terms & Conditions'),
                        ],
                      ),
                      FormSection(
                        index: 3,
                        title: 'Estimate PDF',
                        icon: Icons.request_quote_outlined,
                        children: [
                          _text('estimate.clientnote', 'Default Client Note'),
                          _text('estimate.terms', 'Default Terms & Conditions'),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }
}
