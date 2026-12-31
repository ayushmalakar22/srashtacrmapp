import 'dart:async';
import 'package:flutter/widgets.dart';
import '../services/api_service.dart';

/// Reloads a screen by itself after anything was saved or deleted anywhere in
/// the app, and when the app comes back to the foreground (changes made in the
/// web panel). [onDataChanged] should reload quietly, without a spinner.
mixin LiveRefresh<T extends StatefulWidget> on State<T> {
  Timer? _liveTimer;
  late final AppLifecycleListener _lifecycle;

  void onDataChanged();

  void _schedule() {
    // several saves in one action end in a single reload
    _liveTimer?.cancel();
    _liveTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) onDataChanged();
    });
  }

  @override
  void initState() {
    super.initState();
    ApiService.dataVersion.addListener(_schedule);
    _lifecycle = AppLifecycleListener(onResume: _schedule);
  }

  @override
  void dispose() {
    ApiService.dataVersion.removeListener(_schedule);
    _lifecycle.dispose();
    _liveTimer?.cancel();
    super.dispose();
  }
}
