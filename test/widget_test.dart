import 'dart:ui' show Size;

import 'package:fake_person_generator/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app renders person and IBAN sections', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const FakePersonApp());
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('IBAN (compact)'), findsOneWidget);
    expect(find.textContaining('@example.'), findsOneWidget);
  });
}
