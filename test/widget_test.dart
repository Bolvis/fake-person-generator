import 'package:fake_person_generator/main.dart';
import 'package:fake_person_generator/ui/copy_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const FakePersonApp());
}

/// Menu items actually shown on screen (DropdownMenu also lays out an
/// offstage copy of every entry to size itself).
Finder _menuItem(String text) =>
    find.widgetWithText(MenuItemButton, text).hitTestable();

void main() {
  testWidgets('app renders person and IBAN sections', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('IBAN (compact)'), findsOneWidget);
    expect(find.textContaining('@example.'), findsOneWidget);
  });

  testWidgets('typing in the country dropdown filters and selects', (
    tester,
  ) async {
    await _pumpApp(tester);
    final field = find
        .descendant(
          of: find.byWidgetPredicate((w) => w is DropdownMenu).first,
          matching: find.byType(TextField),
        )
        .first;

    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'swe');
    await tester.pumpAndSettle();

    expect(_menuItem('Sweden (SE)'), findsOneWidget);
    expect(_menuItem('Finland (FI)'), findsNothing);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    // Selecting a country does not regenerate; Generate does.
    expect(find.text('Personnummer'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Generate').first);
    await tester.pumpAndSettle();
    expect(find.text('Personnummer'), findsWidgets);
  });

  testWidgets('changing settings does not regenerate the data', (
    tester,
  ) async {
    await _pumpApp(tester);
    String email() => tester
        .widgetList<CopyField>(find.byType(CopyField))
        .firstWhere((f) => f.label == 'Email')
        .value;
    final before = email();

    await tester.tap(find.text('Female'));
    await tester.pumpAndSettle();
    final ageFields = find.byWidgetPredicate(
      (w) => w is TextField && w.textAlign == TextAlign.center,
    );
    await tester.enterText(ageFields.at(0), '40');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(email(), before);

    await tester.tap(find.widgetWithText(FilledButton, 'Generate').first);
    await tester.pumpAndSettle();
    expect(email(), isNot(before));
  });

  testWidgets('focusing selects the text; leaving restores the label', (
    tester,
  ) async {
    await _pumpApp(tester);
    final field = find
        .descendant(
          of: find.byWidgetPredicate((w) => w is DropdownMenu).first,
          matching: find.byType(TextField),
        )
        .first;
    TextEditingController controller() =>
        tester.widget<TextField>(field).controller!;
    final original = controller().text;

    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(controller().selection.textInside(original), original);

    await tester.enterText(field, 'no such country');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(controller().text, original);
  });

  testWidgets('age range can be typed in', (tester) async {
    await _pumpApp(tester);
    final ageFields = find.byWidgetPredicate(
      (w) => w is TextField && w.textAlign == TextAlign.center,
    );
    expect(ageFields, findsNWidgets(2));

    await tester.enterText(ageFields.at(0), '70');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Min crossed the old max (54), so max follows it.
    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(slider.values, const RangeValues(70, 70));

    await tester.enterText(ageFields.at(1), '150');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
      const RangeValues(70, 100),
    );
    expect(tester.widget<TextField>(ageFields.at(1)).controller!.text, '100');
  });
}
