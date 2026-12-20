import 'dart:convert';
import 'dart:io';

import 'package:fake_person_generator/core/models.dart';
import 'package:fake_person_generator/core/preset_storage_io.dart';
import 'package:fake_person_generator/core/presets.dart';
import 'package:fake_person_generator/core/settings.dart';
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

/// In-memory stand-in for the settings file, in the same text format.
class _MemorySettingsStore implements SettingsStore {
  _MemorySettingsStore([this.text]);

  String? text;

  @override
  Future<Settings> load() async => switch (text) {
    final t? => decodeSettings(t),
    null => const Settings(),
  };

  @override
  Future<void> save(Settings settings) async => text = encodeSettings(settings);
}

late _MemoryStore _store;
late _MemorySettingsStore _settingsStore;

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Preset>? presets,
  Settings? settings,
  Size size = const Size(1400, 1000),
}) async {
  _store = _MemoryStore(presets == null ? null : encodePresets(presets));
  PresetStore.instance = _store;
  _settingsStore = _MemorySettingsStore(
    settings == null ? null : encodeSettings(settings),
  );
  SettingsStore.instance = _settingsStore;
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

GenderChoice _gender(WidgetTester tester) => tester
    .widget<SegmentedButton<GenderChoice>>(
      find.byType(SegmentedButton<GenderChoice>),
    )
    .selected
    .single;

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

    await tester.tap(find.byTooltip('Female'));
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

  testWidgets('gender icons select by tooltip', (tester) async {
    await _pumpApp(tester);
    expect(_gender(tester), GenderChoice.random);

    for (final (tooltip, choice) in [
      ('Male', GenderChoice.male),
      ('Female', GenderChoice.female),
      ('Random gender', GenderChoice.random),
    ]) {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(_gender(tester), choice);
    }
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
      await tester.tap(find.byTooltip('Male'));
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

  group('visible fields', () {
    Iterable<String> labels(WidgetTester tester) => tester
        .widgetList<CopyField>(find.byType(CopyField))
        .map((f) => f.label);

    Future<void> toggle(WidgetTester tester, String label) async {
      await tester.tap(find.widgetWithText(CheckboxMenuButton, label));
      await tester.pumpAndSettle();
    }

    test('settings round-trip through JSON', () {
      const s = Settings(hiddenFields: {OutputField.email, OutputField.bank});
      expect(decodeSettings(encodeSettings(s)).hiddenFields, s.hiddenFields);
      // Unknown names (e.g. from a newer version) are skipped.
      expect(
        decodeSettings('{"hiddenFields": ["email", "shoeSize", 3]}')
            .hiddenFields,
        {OutputField.email},
      );
      expect(decodeSettings('{}').hiddenFields, isEmpty);
    });

    testWidgets('the menu hides and shows fields and saves the choice', (
      tester,
    ) async {
      await _pumpApp(tester);
      await tester.tap(find.byTooltip('Visible fields'));
      await tester.pumpAndSettle();
      await toggle(tester, 'Email');
      await toggle(tester, 'First name');

      // The menu stays open for further toggles.
      expect(find.widgetWithText(CheckboxMenuButton, 'Phone'), findsOneWidget);
      expect(labels(tester), isNot(contains('Email')));
      expect(labels(tester), isNot(contains('First name')));
      expect(labels(tester), contains('Phone'));
      expect((await _settingsStore.load()).hiddenFields, {
        OutputField.email,
        OutputField.firstName,
      });

      await tester.tap(find.text('Show all'));
      await tester.pumpAndSettle();
      expect(labels(tester), containsAll(['Email', 'First name']));
      expect((await _settingsStore.load()).hiddenFields, isEmpty);
    });

    testWidgets('saved choices apply at startup', (tester) async {
      await _pumpApp(
        tester,
        settings: const Settings(hiddenFields: {OutputField.email}),
      );
      expect(labels(tester), isNot(contains('Email')));
      expect(labels(tester), contains('Phone'));
    });

    testWidgets('hiding every field of a section hides the section', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        settings: const Settings(
          hiddenFields: {OutputField.iban, OutputField.bank},
        ),
      );
      expect(find.text('Person'), findsOneWidget);
      expect(find.text('Bank (optional)'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Generate'), findsOneWidget);
    });
  });

  for (final size in const [Size(1400, 1000), Size(1024, 768)]) {
    testWidgets('Generate sits on its own line at $size', (tester) async {
      await _pumpApp(tester, size: size);
      final buttons = find.widgetWithText(FilledButton, 'Generate');
      final icons = [Icons.person_outline, Icons.account_balance_outlined];
      for (final (i, icon) in icons.indexed) {
        final button = tester.getRect(buttons.at(i));
        final title = tester.getRect(find.byIcon(icon));
        final card = find.ancestor(
          of: buttons.at(i),
          matching: find.byType(Card),
        );
        final divider = tester.getRect(
          find.descendant(of: card, matching: find.byType(Divider)),
        );
        // Ends the line, below the section's title row.
        expect(button.right, divider.right);
        expect(button.top, greaterThan(title.bottom));
      }
    });
  }

  testWidgets('top buttons stay put as presets wrap onto more lines', (
    tester,
  ) async {
    Future<(Rect, Rect)> buttons(int presets) async {
      await _pumpApp(
        tester,
        size: const Size(375, 667),
        presets: [
          for (var i = 0; i < presets; i++)
            Preset(
              name: 'Finland, $i–53',
              personCountry: 'FI',
              gender: GenderChoice.random,
              minAge: i,
              maxAge: 53,
              ibanCountry: 'FI',
            ),
        ],
      );
      return (
        tester.getRect(find.byIcon(Icons.refresh)),
        tester.getRect(find.byIcon(Icons.tune)),
      );
    }

    final none = await buttons(0);
    expect(await buttons(5), none);
  });

  for (final size in const [Size(375, 667), Size(1400, 1000)]) {
    testWidgets('selecting a preset moves no chip at $size', (tester) async {
      await _pumpApp(
        tester,
        size: size,
        presets: [
          for (final min in [0, 10, 20, 30])
            Preset(
              name: 'Finland, $min–53',
              personCountry: 'FI',
              gender: GenderChoice.random,
              minAge: min,
              maxAge: 53,
              ibanCountry: 'FI',
            ),
        ],
      );
      final chips = find.byWidgetPredicate(
        (w) => w is ChoiceChip || w is ActionChip,
      );
      List<Rect> rects() => [
        for (var i = 0; i < chips.evaluate().length; i++)
          tester.getRect(chips.at(i)),
      ];
      final before = rects();
      for (final name in ['Finland, 10–53', 'Finland, 0–53']) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(rects(), before, reason: 'after selecting $name');
      }
    });
  }

  testWidgets('Generate gets more room around it on a phone', (tester) async {
    /// Gaps above and below the IBAN card's Generate button.
    Future<(double, double)> gaps(Size size) async {
      await _pumpApp(tester, size: size);
      final button = tester.getRect(
        find.widgetWithText(FilledButton, 'Generate').last,
      );
      final bank = tester.getRect(find.text('Bank (optional)').first);
      final iban = tester.getRect(
        find.byWidgetPredicate((w) => w is CopyField && w.label == 'IBAN'),
      );
      return (button.top - bank.bottom, iban.top - button.bottom);
    }

    final (deskAbove, deskBelow) = await gaps(const Size(1024, 768));
    final (phoneAbove, phoneBelow) = await gaps(const Size(360, 740));
    expect(phoneAbove, greaterThanOrEqualTo(deskAbove + 8));
    expect(phoneBelow, greaterThanOrEqualTo(deskBelow + 16));
  });

  testWidgets('an unreadable presets file is reported, not overwritten', (
    tester,
  ) async {
    _store = _MemoryStore('not json');
    PresetStore.instance = _store;
    SettingsStore.instance = _MemorySettingsStore();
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

  for (final size in const [Size(360, 740), Size(412, 915)]) {
    testWidgets('fits a $size phone screen readably', (tester) async {
      await _pumpApp(tester, size: size);
      expect(tester.takeException(), isNull); // no overflow
      // The top bar keeps room for presets with an icon-only button.
      expect(find.text('Regenerate all'), findsNothing);
      expect(
        find.byTooltip('Regenerate person and IBAN (⌘/Ctrl+G)'),
        findsOneWidget,
      );
      // Values get most of the width instead of being squeezed by labels.
      final values = find.descendant(
        of: find.byType(CopyField),
        matching: find.byType(SelectableText),
      );
      expect(values, findsWidgets);
      for (var i = 0; i < values.evaluate().length; i++) {
        final width = tester.getSize(values.at(i)).width;
        expect(width, greaterThan(size.width * 0.6));
      }
    });
  }

  for (final (size, phone) in const [
    (Size(360, 740), true),
    (Size(1400, 1000), false),
  ]) {
    testWidgets('filters ${phone ? 'get a line each' : 'share a line'} at '
        '$size', (tester) async {
      await _pumpApp(tester, size: size);
      final card = find.ancestor(
        of: find.byType(RangeSlider),
        matching: find.byType(Card),
      );
      final country = tester.getRect(
        find
            .descendant(
              of: card,
              matching: find.byWidgetPredicate((w) => w is DropdownMenu),
            )
            .first,
      );
      final gender = tester.getRect(find.byType(SegmentedButton<GenderChoice>));
      if (phone) {
        final age = tester.getRect(find.byType(RangeSlider));
        expect(gender.top, greaterThanOrEqualTo(country.bottom));
        expect(age.top, greaterThanOrEqualTo(gender.bottom));
        // Dropdowns fill the line.
        expect(country.width, greaterThan(size.width * 0.8));
      } else {
        expect(gender.center.dy, closeTo(country.center.dy, 2));
      }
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

  testWidgets('a short ID label shows its full name on hover', (tester) async {
    await _pumpApp(tester);
    // FI is the default country: "HETU" stands for "Henkilötunnus".
    expect(find.text('HETU'), findsOneWidget);
    expect(find.byTooltip('Henkilötunnus (HETU)'), findsOneWidget);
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

  test('file settings store writes JSON and reads it back', () async {
    final dir = await Directory.systemTemp.createTemp('settings_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/sub/settings.json');
    final store = FileSettingsStore(() async => file);

    expect((await store.load()).hiddenFields, isEmpty);
    await store.save(const Settings(hiddenFields: {OutputField.phone}));
    expect(File('${file.path}.tmp').existsSync(), isFalse);
    final back = await FileSettingsStore(() async => file).load();
    expect(back.hiddenFields, {OutputField.phone});
  });
}
