import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import 'visits.dart';

/// A local stand-in for PUT /visits/{id}. Only receipts are kept.
/// Replaying a request after a crash cannot create a second receipt.
class LocalEndpoint {
  LocalEndpoint(this.db);
  final Database db;
  bool unavailable = false;

  Future<void> send(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (unavailable) throw const SocketException('Simulated server outage');
    await db.insert('receipts', {
      'id': visit.id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}

class SyncQueue {
  SyncQueue(this.store, this.send, {this.now = DateTime.now});

  final VisitStore store;
  final Future<void> Function(Visit) send;
  final DateTime Function() now;
  bool online = false;
  bool _running = false;
  bool _requested = false;
  String? sendingId;
  void Function()? onChange;

  // A save or reconnect during the last query needs one more pass.
  Future<void> run() async {
    if (!online) return;
    _requested = true;
    if (_running) return;
    _running = true;
    try {
      while (online && _requested) {
        _requested = false;
        final visit = await store.nextDue(now());
        if (visit == null || !online) continue;
        sendingId = visit.id;
        onChange?.call();
        try {
          await send(visit).timeout(const Duration(seconds: 15));
          if (!online) return;
          await store.markSynced(visit.id);
        } on Exception {
          final seconds = min(300, 5 << min(visit.failures, 6));
          await store.reschedule(visit, now().add(Duration(seconds: seconds)));
        } finally {
          sendingId = null;
          onChange?.call();
        }
        _requested = true;
      }
    } finally {
      _running = false;
    }
  }
}
