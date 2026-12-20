import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb/sync.dart';
import 'package:idb/visits.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory temp;
  late VisitStore store;
  late DateTime now;
  Future<VisitStore> open() =>
      VisitStore.open(databaseFactoryFfi, '${temp.path}/test.db');

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('fieldlog');
    store = await open();
    now = DateTime(2026, 6, 1, 10);
  });
  tearDown(() async {
    await store.db.close();
    await temp.delete(recursive: true);
  });

  Future<void> save(String shop) => store.add(
    shop: shop,
    outcome: Outcome.order,
    note: 'Two cases',
    time: now,
    photo: Uint8List.fromList([1, 2, 3]),
  );

  test(
    'offline visit and photo survive restart and sync across midnight',
    () async {
      await save('Corner Store');
      await SyncQueue(store, (_) async => fail('offline')).run();
      await store.db.close();
      store = await open();
      final visit = (await store.forDay(now)).single;
      expect(visit.synced, isFalse);
      expect(visit.note, 'Two cases');
      expect(visit.photo, [1, 2, 3]);
      final yesterday = now;
      now = DateTime(2026, 6, 2);
      await save('New shop');
      expect((await store.forDay(now)).single.shop, 'New shop');
      final sent = <String>[];
      final queue = SyncQueue(store, (v) async => sent.add(v.shop))
        ..online = true;
      await queue.run();
      await queue.run();
      expect(sent, ['Corner Store', 'New shop']);
      expect((await store.forDay(yesterday)).single.synced, isTrue);
      expect(await store.pendingCount(), 0);
    },
  );

  test(
    'failure backs off across restarts without blocking another shop',
    () async {
      await save('One');
      await save('Two');
      final attempts = <String>[];
      SyncQueue worker() => SyncQueue(store, (v) async {
        attempts.add(v.shop);
        if (v.shop == 'One' && attempts.length < 4) {
          throw const SocketException('down');
        }
      }, now: () => now)..online = true;
      await worker().run();
      expect(attempts, ['One', 'Two']);
      await store.db.close();
      store = await open();
      final queue = worker();
      now = now.add(const Duration(seconds: 4));
      await queue.run();
      expect(attempts.length, 2);
      now = now.add(const Duration(seconds: 1));
      await queue.run();
      now = now.add(const Duration(seconds: 9));
      await queue.run();
      expect(attempts.length, 3);
      now = now.add(const Duration(seconds: 1));
      await queue.run();
      expect(attempts, ['One', 'Two', 'One', 'One']);
      expect(await store.pendingCount(), 0);
    },
  );

  test('concurrent triggers and new saves use a single sender', () async {
    await save('One');
    final started = Completer<void>();
    final release = Completer<void>();
    final sent = <String>[];
    final queue = SyncQueue(store, (v) async {
      sent.add(v.shop);
      if (!started.isCompleted) started.complete();
      await release.future;
    })..online = true;
    final running = queue.run();
    await started.future;
    await save('Two');
    await queue.run();
    release.complete();
    await running;
    expect(sent, ['One', 'Two']);
  });

  test('a lost acknowledgement can safely be replayed', () async {
    await save('One');
    final endpoint = LocalEndpoint(store.db);
    await endpoint.send((await store.forDay(now)).single);
    final queue = SyncQueue(store, endpoint.send)..online = true;
    await queue.run();
    expect(await store.db.query('receipts'), hasLength(1));
    expect(await store.pendingCount(), 0);
  });
}
