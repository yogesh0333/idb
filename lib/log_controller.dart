import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'sync.dart';
import 'visits.dart';

class LogController extends ChangeNotifier {
  LogController(this.store) {
    endpoint = LocalEndpoint(store.db);
    queue = SyncQueue(store, endpoint.send)..onChange = refresh;
  }
  final VisitStore store;
  late final LocalEndpoint endpoint;
  late final SyncQueue queue;
  DateTime day = DateTime.now();
  List<Visit>? visits;
  int pending = 0;
  bool readFailed = false;
  int _revision = 0;

  void network(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    final restored = online && !queue.online;
    queue.online = online;
    notifyListeners();
    if (restored) sync();
  }

  void setUnavailable(bool value) {
    endpoint.unavailable = value;
    notifyListeners();
    if (!value) sync(force: true);
  }

  void tick() {
    if (!DateUtils.isSameDay(day, DateTime.now())) refresh();
    if (pending > 0 && queue.online) sync();
  }

  Future<void> sync({bool force = false}) async {
    try {
      if (force) await store.retryNow();
      await queue.run();
    } on Exception {
      // Storage errors leave the visit pending. Recheck the database.
      await refresh();
    }
  }

  Future<void> refresh() async {
    final revision = ++_revision;
    try {
      final today = DateTime.now();
      final items = await store.forDay(today);
      final count = await store.pendingCount();
      if (revision != _revision) return;
      day = today;
      visits = items;
      pending = count;
      readFailed = false;
    } on Exception {
      if (revision != _revision) return;
      readFailed = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _revision++;
    queue.onChange = null;
    queue.online = false;
    super.dispose();
  }
}
