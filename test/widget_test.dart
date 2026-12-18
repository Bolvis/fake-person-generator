import 'dart:convert';
import 'dart:io';

import 'package:fake_person_generator/core/models.dart';
import 'package:fake_person_generator/core/preset_storage_io.dart';
import 'package:fake_person_generator/core/presets.dart';
import 'package:fake_person_generator/main.dart';
import 'package:fake_person_generator/ui/copy_field.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// In-memory stand-in for the presets file, in the same text format.
class _MemoryStore implements PresetStore {
  _MemoryStore([this.text]);

  String? text;

  @override
  Future<List<Preset>> load() async => switch (text) {
    final t? => decodePresets(t),
    null => [],
  };

  @override
  Future<void> save(List<Preset> presets) async =>
      text = encodePresets(presets);
}

late _MemoryStore _store;

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Preset>? presets,
  Size size = const Size(1400, 1000),
}) async {
  _store = _MemoryStore(presets == null ? null : encodePresets(presets));
  PresetStore.instance = _store;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const FakePersonApp());
  await tester.pumpAndSettle(); // presets load asynchronously
}

String _field(WidgetTester tester, String label) => tester
    .widgetList<CopyField>(find.byType(CopyField))
    .firstWhere((f) => f.label == label)
    .value;

RangeValues _ages(WidgetTester tester) =>
    tester.widget<RangeSlider>(find.byType(RangeSlider)).values;

/// Menu items actually shown on screen (DropdownMenu also lays out an
/// offstage copy of every entry to size itself).
Finder _menuItem(String text) =>
    find.widgetWithText(MenuItemButton, text).hitTestable();

void main() {
  testWidgets('app renders person and IBAN sections', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Person'), findsOneWidget);
    final iban = tester
        .widgetList<CopyField>(find.byType(CopyField))
        .firstWhere((f) => f.label == 'IBAN');
    expect(iban.value, contains(' '));
    expect(iban.copyText, isNot(contains(' ')));
    expect(find.text('IBAN (compact)'), findsNothing);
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

  testWidgets('changing settings does not regenerate the data', (tester) async {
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

  group('presets', () {
    const teen = Preset(
      name: 'PL teen',
      personCountry: 'PL',
      gender: GenderChoice.female,
      minAge: 10,
      maxAge: 15,
      ibanCountry: 'PL',
      bank: 'PKO Bank Polski',
    );

    test('round-trip through JSON', () {
      final back = Preset.fromJson(jsonDecode(jsonEncode(teen.toJson())))!;
      expect(back.name, teen.name);
      expect(back.sameSettings(teen), isTrue);
      expect(Preset.fromJson({'name': 'broken'}), isNull);
    });

    testWidgets('applying a preset sets the settings and regenerates', (
      tester,
    ) async {
      await _pumpApp(tester, presets: [teen]);
      final before = _field(tester, 'Email');

      await tester.tap(find.widgetWithText(ChoiceChip, 'PL teen'));
      await tester.pumpAndSettle();

      expect(_ages(tester), const RangeValues(10, 15));
      expect(find.text('PESEL'), findsOneWidget);
      expect(_field(tester, 'Email'), isNot(before));
      expect(_field(tester, 'Bank'), 'PKO Bank Polski');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'PL teen'))
            .selected,
        isTrue,
      );

      // Changing a setting deselects the chip.
      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'PL teen'))
            .selected,
        isFalse,
      );
    });

    testWidgets('saving stores the current settings', (tester) async {
      await _pumpApp(tester);
      final ageFields = find.byWidgetPredicate(
        (w) => w is TextField && w.textAlign == TextAlign.center,
      );
      await tester.enterText(ageFields.at(0), '30');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save preset'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Thirties',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ChoiceChip, 'Thirties'), findsOneWidget);
      final stored = await _store.load();
      expect(stored.single.name, 'Thirties');
      expect(stored.single.minAge, 30);
    });

    testWidgets('delete can be undone', (tester) async {
      await _pumpApp(tester, presets: [teen]);
      await tester.tap(
        find.widgetWithText(ChoiceChip, 'PL teen'),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'PL teen'), findsNothing);
      expect(await _store.load(), isEmpty);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'PL teen'), findsOneWidget);
      expect((await _store.load()).single.name, 'PL teen');
    });
  });

  testWidgets('an unreadable presets file is reported, not overwritten', (
    tester,
  ) async {
    _store = _MemoryStore('not json');
    PresetStore.instance = _store;
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FakePersonApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not load presets'), findsOneWidget);

    await tester.tap(find.text('Save preset'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(_store.text, 'not json');
  });

  for (final brightness in Brightness.values) {
    testWidgets('fits a 1024×768 window without scrolling ($brightness)', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpApp(tester, size: const Size(1024, 768));
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scroll.position.maxScrollExtent, 0);
    });
  }

  testWidgets('IBAN and ID number show their safety badges', (tester) async {
    await _pumpApp(tester);
    final iban = tester
        .widgetList<CopyField>(find.byType(CopyField))
        .firstWhere((f) => f.label == 'IBAN');
    expect(iban.safety, Safety.formatOnly);
    expect(iban.note, contains('MOD-97'));
    // FI HETU (the default country) is from the test range.
    expect(find.text('Test range'), findsOneWidget);
  });

  test('file store writes JSON and reads it back', () async {
    final dir = await Directory.systemTemp.createTemp('presets_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/sub/presets.json');
    final store = FilePresetStore(() async => file);

    expect(await store.load(), isEmpty);
    const p = Preset(
      name: 'DE adult',
      personCountry: 'DE',
      gender: GenderChoice.random,
      minAge: 30,
      maxAge: 40,
      ibanCountry: 'DE',
    );
    await store.save([p]);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    final back = await FilePresetStore(() async => file).load();
    expect(back.single.name, 'DE adult');
    expect(back.single.sameSettings(p), isTrue);
  });
}
