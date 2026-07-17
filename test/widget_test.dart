import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gestao_car/main.dart';

void main() {
  testWidgets('App inicia e mostra o título GestãoCAR', (WidgetTester tester) async {
    await tester.pumpWidget(const GestaoCarApp());
    await tester.pumpAndSettle();

    expect(find.text('GestãoCAR'), findsWidgets);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
