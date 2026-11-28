import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:apotek_owner_mobile/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ApotekOwnerApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
