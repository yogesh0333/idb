import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb/visit_form.dart';
import 'package:idb/visits.dart';

class _FailingStore extends Fake implements VisitStore {
  int attempts = 0;

  @override
  Future<void> add({
    required String shop,
    required Outcome outcome,
    required String note,
    required DateTime time,
    Uint8List? photo,
  }) async {
    attempts++;
    throw Exception('Storage full');
  }
}

void main() {
  testWidgets('invalid input blocks save and a failed write keeps the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _FailingStore();
    await tester.pumpWidget(MaterialApp(home: VisitForm(store: store)));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.text('Choose an outcome'), findsOneWidget);
    expect(store.attempts, 0);

    await tester.enterText(find.byType(TextField).first, 'Maple Foods');
    await tester.tap(find.text('Follow-up'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Visit Friday');
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(store.attempts, 1);
    expect(find.textContaining('Couldn’t save'), findsOneWidget);
    expect(find.text('Maple Foods'), findsOneWidget);
    expect(find.text('Visit Friday'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });
}
