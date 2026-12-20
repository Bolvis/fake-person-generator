import 'dart:developer';
import 'dart:math' show Random;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/checksums.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/presets.dart';
import '../core/random_utils.dart';
import '../core/settings.dart';
import '../data/countries.dart';
import '../data/iban.dart';
import '../data/person.dart';
import 'copy_field.dart';
import 'filterable_dropdown.dart';
import 'preset_bar.dart';

/// The app's only screen: presets on top, then the person and IBAN
/// sections. They sit side by side when the window is wide enough.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _random = Random.secure();

  // Person settings
  CountryProfile _country = countries.first;
  GenderChoice _gender = GenderChoice.random;
  RangeValues _ages = const RangeValues(25, 54);
  late Person _person;
  late CountryProfile _personCountry; // country _person was generated for

  // IBAN settings
  CountryProfile _ibanCountry = countries.first;
  Bank? _bank; // null = random bank
  late IbanResult _iban;

  List<Preset> _presets = [];

  /// Set when the presets file exists but could not be read; saving is then
  /// refused so the unreadable file is not overwritten with an empty list.
  bool _presetsLoadFailed = false;

  Settings _settings = const Settings();

  /// Like [_presetsLoadFailed], for the settings file.
  bool _settingsLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _person = _newPerson();
    _iban = _newIban();
    _loadPresets();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await SettingsStore.instance.load();
      if (mounted) setState(() => _settings = settings);
    } catch (e, s) {
      log('Could not load settings', error: e, stackTrace: s);
      _settingsLoadFailed = true;
      _showError('Could not load settings: $e');
    }
  }

  Future<void> _setHiddenFields(Set<OutputField> hidden) async {
    final settings = Settings(hiddenFields: hidden);
    setState(() => _settings = settings);
    // An unreadable file is left as it is; the change lasts this session.
    if (_settingsLoadFailed) return;
    try {
      await SettingsStore.instance.save(settings);
    } catch (e, s) {
      log('Could not save settings', error: e, stackTrace: s);
      _showError('Could not save settings: $e');
    }
  }

  void _toggleField(OutputField field) => _setHiddenFields(
    _settings.isVisible(field)
        ? {..._settings.hiddenFields, field}
        : ({..._settings.hiddenFields}..remove(field)),
  );

  Future<void> _loadPresets() async {
    try {
      final presets = await PresetStore.instance.load();
      if (mounted) setState(() => _presets = presets);
    } catch (e, s) {
      log('Could not load presets', error: e, stackTrace: s);
      _presetsLoadFailed = true;
      _showError('Could not load presets: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: colors.onError)),
        backgroundColor: colors.error,
        duration: const Duration(seconds: 8),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Presets
  // ---------------------------------------------------------------------------

  Preset _currentSettings(String name) => Preset(
    name: name,
    personCountry: _country.code,
    gender: _gender,
    minAge: _ages.start.round(),
    maxAge: _ages.end.round(),
    ibanCountry: _ibanCountry.code,
    bank: _bank?.name,
  );

  int? get _activePresetIndex {
    final current = _currentSettings('');
    final i = _presets.indexWhere((p) => p.sameSettings(current));
    return i < 0 ? null : i;
  }

  static CountryProfile? _countryByCode(String code) =>
      countries.where((c) => c.code == code).firstOrNull;

  static String _describePreset(Preset p) {
    String country(String code) => _countryByCode(code)?.name ?? code;
    final gender = switch (p.gender) {
      GenderChoice.random => 'any gender',
      GenderChoice.male => 'male',
      GenderChoice.female => 'female',
    };
    final person =
        '${country(p.personCountry)}, $gender, age ${p.minAge}–${p.maxAge}';
    final iban = '${country(p.ibanCountry)}, ${p.bank ?? 'random bank'}';
    return '$person · IBAN: $iban';
  }

  /// Applies a preset's settings and generates fresh data for them: picking
  /// a preset is an explicit request for that kind of person.
  void _applyPreset(int index) {
    if (index >= _presets.length) return;
    final p = _presets[index];
    setState(() {
      _country = _countryByCode(p.personCountry) ?? _country;
      _gender = p.gender;
      final min = p.minAge.clamp(0, 100);
      final max = p.maxAge.clamp(min, 100);
      _ages = RangeValues(min.toDouble(), max.toDouble());
      _ibanCountry = _countryByCode(p.ibanCountry) ?? _ibanCountry;
      _bank = _ibanCountry.iban.banks
          .where((b) => b.name == p.bank)
          .firstOrNull;
      _person = _newPerson();
      _iban = _newIban();
    });
  }

  Future<void> _setPresets(List<Preset> presets) async {
    setState(() => _presets = presets);
    if (_presetsLoadFailed) {
      _showError(
        'Presets were not saved: the presets file could not be read at '
        'startup, and saving would overwrite it.',
      );
      return;
    }
    try {
      await PresetStore.instance.save(presets);
    } catch (e, s) {
      log('Could not save presets', error: e, stackTrace: s);
      _showError('Could not save presets: $e');
    }
  }

  Future<void> _saveNewPreset() async {
    final name = await askPresetName(
      context,
      title: 'Save preset',
      initial: '${_country.name}, ${_ages.start.round()}–${_ages.end.round()}',
      confirmLabel: 'Save',
    );
    if (name == null) return;
    final preset = _currentSettings(name);
    final existing = _presets.indexWhere((p) => p.name == name);
    await _setPresets([
      for (var i = 0; i < _presets.length; i++)
        i == existing ? preset : _presets[i],
      if (existing < 0) preset,
    ]);
  }

  Future<void> _onPresetAction(int index, PresetAction action) async {
    final p = _presets[index];
    switch (action) {
      case PresetAction.update:
        await _setPresets([..._presets]..[index] = _currentSettings(p.name));
      case PresetAction.rename:
        final name = await askPresetName(
          context,
          title: 'Rename preset',
          initial: p.name,
          confirmLabel: 'Rename',
        );
        if (name == null || !mounted) return;
        await _setPresets([..._presets]..[index] = p.copyWith(name: name));
      case PresetAction.delete:
        await _setPresets([..._presets]..removeAt(index));
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Deleted preset "${p.name}"'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () => _setPresets([..._presets]..insert(index, p)),
              ),
            ),
          );
    }
  }

  // ---------------------------------------------------------------------------
  // Generation
  // ---------------------------------------------------------------------------

  // Results are only regenerated on explicit request (Generate buttons or
  // the shortcut); changing a setting does not touch the shown data.
  Person _newPerson() {
    _personCountry = _country;
    return generatePerson(
      _random,
      _country,
      genderChoice: _gender,
      minAge: _ages.start.round(),
      maxAge: _ages.end.round(),
    );
  }

  IbanResult _newIban() =>
      generateIban(_random, _ibanCountry.code, _ibanCountry.iban, _bank);

  void _regeneratePerson() => setState(() => _person = _newPerson());

  void _regenerateIban() => setState(() => _iban = _newIban());

  void _regenerateAll() => setState(() {
    _person = _newPerson();
    _iban = _newIban();
  });

  /// Applies a typed age bound, keeping the range valid (the other bound
  /// moves along when the typed one crosses it).
  void _setAgeBound({int? min, int? max}) => setState(() {
    var start = (min ?? _ages.start.round()).clamp(0, 100);
    var end = (max ?? _ages.end.round()).clamp(0, 100);
    if (start > end) {
      if (min != null) {
        end = start;
      } else {
        start = end;
      }
    }
    _ages = RangeValues(start.toDouble(), end.toDouble());
  });

  @override
  Widget build(BuildContext context) {
    final showPerson = OutputField.person.any(_settings.isVisible);
    final showIban = OutputField.ibanFields.any(_settings.isVisible);
    final person = _PersonSection(
      visible: _settings.isVisible,
      person: _person,
      personCountry: _personCountry,
      country: _country,
      gender: _gender,
      ages: _ages,
      onCountryChanged: (c) => setState(() => _country = c),
      onGenderChanged: (g) => setState(() => _gender = g),
      onAgesChanged: (v) => setState(() => _ages = v),
      onAgeBound: _setAgeBound,
      onGenerate: _regeneratePerson,
    );
    final iban = _IbanSection(
      visible: _settings.isVisible,
      iban: _iban,
      country: _ibanCountry,
      bank: _bank,
      onCountryChanged: (c) => setState(() {
        _ibanCountry = c;
        _bank = null;
      }),
      onBankChanged: (b) => setState(() => _bank = b),
      onGenerate: _regenerateIban,
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyG, meta: true):
            _regenerateAll,
        const SingleActivator(LogicalKeyboardKey.keyG, control: true):
            _regenerateAll,
        for (final (i, key) in _digitKeys.indexed) ...{
          SingleActivator(key, meta: true): () => _applyPreset(i),
          SingleActivator(key, control: true): () => _applyPreset(i),
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= _wideLayoutWidth;
                final compact = constraints.maxWidth < _phoneWidth;
                // Scrolling is only a fallback for windows smaller than the
                // app is designed for.
                return _Compact(
                  compact,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        Row(
                          // The buttons stay on the first line however many
                          // lines the presets wrap onto.
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: PresetBar(
                                presets: _presets,
                                activeIndex: _activePresetIndex,
                                describe: _describePreset,
                                onApply: _applyPreset,
                                onSaveNew: _saveNewPreset,
                                onAction: _onPresetAction,
                              ),
                            ),
                            _RegenerateAllButton(
                              compact: compact,
                              onPressed: _regenerateAll,
                            ),
                            _FieldsMenu(
                              settings: _settings,
                              onToggle: _toggleField,
                              onShowAll: () => _setHiddenFields({}),
                            ),
                          ],
                        ),
                        if (wide && showPerson && showIban)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 8,
                            children: [
                              Expanded(flex: 6, child: person),
                              Expanded(flex: 5, child: iban),
                            ],
                          )
                        else ...[
                          if (showPerson) person,
                          if (showIban) iban,
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Window width from which the person and IBAN sections sit side by side.
const _wideLayoutWidth = 1100.0;

/// Window width below which the layout is tightened for phones.
const _phoneWidth = 600.0;

const _digitKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

class _PersonSection extends StatelessWidget {
  const _PersonSection({
    required this.visible,
    required this.person,
    required this.personCountry,
    required this.country,
    required this.gender,
    required this.ages,
    required this.onCountryChanged,
    required this.onGenderChanged,
    required this.onAgesChanged,
    required this.onAgeBound,
    required this.onGenerate,
  });

  /// Whether a field is shown.
  final bool Function(OutputField) visible;
  final Person person;

  /// The country [person] was generated for; [country] may differ until the
  /// next Generate.
  final CountryProfile personCountry;
  final CountryProfile country;
  final GenderChoice gender;
  final RangeValues ages;
  final ValueChanged<CountryProfile> onCountryChanged;
  final ValueChanged<GenderChoice> onGenderChanged;
  final ValueChanged<RangeValues> onAgesChanged;
  final void Function({int? min, int? max}) onAgeBound;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final age = ageOn(p.birthDate, DateTime.now());
    final birth =
        '${p.birthDate.year}-${pad(p.birthDate.month, 2)}-'
        '${pad(p.birthDate.day, 2)}';
    final ssnLabel = personCountry.ssnLabel;
    final ssnNote = personCountry.ssnUsesBirthDate
        ? p.ssn.note
        : '${p.ssn.note}\n\nDoes not encode a birth date, so the age range '
              'does not affect it.';

    return _Section(
      title: 'Person',
      icon: Icons.person_outline,
      controls: [
        _CountryDropdown(value: country, onChanged: onCountryChanged),
        _GenderSelector(value: gender, onChanged: onGenderChanged),
        _AgeRange(ages: ages, onChanged: onAgesChanged, onBound: onAgeBound),
      ],
      onGenerate: onGenerate,
      children: [
        if (visible(OutputField.fullName))
          CopyField(label: 'Full name', value: p.fullName),
        if (visible(OutputField.firstName))
          CopyField(label: 'First name', value: p.firstName),
        if (visible(OutputField.lastName))
          CopyField(label: 'Last name', value: p.lastName),
        if (visible(OutputField.birthDate))
          CopyField(
            label: 'Birth date',
            value: '$birth  (age $age)',
            copyText: birth,
          ),
        if (visible(OutputField.email))
          CopyField.generated(label: 'Email', generated: p.email),
        if (visible(OutputField.phone))
          CopyField(
            label: 'Phone',
            value: p.phone.value,
            copyText: p.phone.value.replaceAll(' ', ''),
            safety: p.phone.safety,
            note: p.phone.note,
          ),
        if (visible(OutputField.nationalId))
          CopyField(
            label: ssnLabel,
            labelTooltip: personCountry.ssnName,
            value: p.ssn.value,
            safety: p.ssn.safety,
            note: ssnNote,
          ),
      ],
    );
  }
}

class _IbanSection extends StatelessWidget {
  const _IbanSection({
    required this.visible,
    required this.iban,
    required this.country,
    required this.bank,
    required this.onCountryChanged,
    required this.onBankChanged,
    required this.onGenerate,
  });

  final bool Function(OutputField) visible;
  final IbanResult iban;
  final CountryProfile country;

  /// The selected bank; null means a random one.
  final Bank? bank;
  final ValueChanged<CountryProfile> onCountryChanged;
  final ValueChanged<Bank?> onBankChanged;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final banks = country.iban.banks;
    return _Section(
      title: 'IBAN',
      icon: Icons.account_balance_outlined,
      controls: [
        _CountryDropdown(value: country, onChanged: onCountryChanged),
        FilterableDropdown<Bank?>(
          key: ValueKey(country.code),
          label: 'Bank (optional)',
          width: 260,
          value: bank,
          enabled: banks.isNotEmpty,
          entries: [
            const DropdownMenuEntry<Bank?>(value: null, label: 'Random bank'),
            for (final b in banks)
              DropdownMenuEntry<Bank?>(value: b, label: b.name),
          ],
          onSelected: onBankChanged,
        ),
      ],
      onGenerate: onGenerate,
      children: [
        if (visible(OutputField.iban))
          CopyField(
            label: 'IBAN',
            value: groupIban(iban.iban),
            copyText: iban.iban,
            safety: iban.safety,
            note: iban.note,
          ),
        if (visible(OutputField.bank))
          CopyField(label: 'Bank', value: iban.bankName ?? '—'),
      ],
    );
  }
}

/// Regenerates both sections; icon-only on a phone, where the label would
/// crowd out the presets beside it.
class _RegenerateAllButton extends StatelessWidget {
  const _RegenerateAllButton({required this.compact, required this.onPressed});

  final bool compact;
  final VoidCallback onPressed;

  static const _tooltip = 'Regenerate person and IBAN (⌘/Ctrl+G)';

  @override
  Widget build(BuildContext context) => compact
      ? IconButton.filledTonal(
          tooltip: _tooltip,
          onPressed: onPressed,
          icon: const Icon(Icons.refresh),
        )
      : Tooltip(
          message: _tooltip,
          child: FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: const Icon(Icons.refresh),
            label: const Text('Regenerate all'),
          ),
        );
}

/// The "Visible fields" menu: a checkbox per field. A section whose fields
/// are all hidden disappears, controls included.
class _FieldsMenu extends StatelessWidget {
  const _FieldsMenu({
    required this.settings,
    required this.onToggle,
    required this.onShowAll,
  });

  final Settings settings;
  final ValueChanged<OutputField> onToggle;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    Widget item(OutputField f) => CheckboxMenuButton(
      value: settings.isVisible(f),
      // Stay open so several fields can be toggled in one go.
      closeOnActivate: false,
      onChanged: (_) => onToggle(f),
      child: Text(f.label),
    );
    return MenuAnchor(
      menuChildren: [
        for (final f in OutputField.person) item(f),
        const Divider(height: 8),
        for (final f in OutputField.ibanFields) item(f),
        const Divider(height: 8),
        MenuItemButton(
          onPressed: settings.hiddenFields.isEmpty ? null : onShowAll,
          leadingIcon: const Icon(Icons.visibility_outlined),
          child: const Text('Show all'),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: 'Visible fields',
        isSelected: settings.hiddenFields.isNotEmpty,
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.tune),
      ),
    );
  }
}

/// Icon-only segments keep the toolbar narrow while still showing every
/// choice at a glance; tooltips carry the labels.
class _GenderSelector extends StatelessWidget {
  const _GenderSelector({required this.value, required this.onChanged});

  final GenderChoice value;
  final ValueChanged<GenderChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<GenderChoice>(
      // The check mark would widen the selected segment.
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      segments: const [
        ButtonSegment(
          value: GenderChoice.random,
          icon: Icon(Icons.shuffle),
          tooltip: 'Random gender',
        ),
        ButtonSegment(
          value: GenderChoice.male,
          icon: Icon(Icons.male),
          tooltip: 'Male',
        ),
        ButtonSegment(
          value: GenderChoice.female,
          icon: Icon(Icons.female),
          tooltip: 'Female',
        ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _CountryDropdown extends StatelessWidget {
  const _CountryDropdown({required this.value, required this.onChanged});

  final CountryProfile value;
  final ValueChanged<CountryProfile> onChanged;

  @override
  Widget build(BuildContext context) {
    return FilterableDropdown<CountryProfile>(
      label: 'Country',
      width: 230,
      value: value,
      entries: [
        for (final c in countries)
          DropdownMenuEntry(value: c, label: '${c.name} (${c.code})'),
      ],
      onSelected: onChanged,
    );
  }
}

/// The age range as two typeable bounds plus a slider.
class _AgeRange extends StatelessWidget {
  const _AgeRange({
    required this.ages,
    required this.onChanged,
    required this.onBound,
  });

  final RangeValues ages;
  final ValueChanged<RangeValues> onChanged;
  final void Function({int? min, int? max}) onBound;

  @override
  Widget build(BuildContext context) {
    final min = ages.start.round();
    final max = ages.end.round();
    return SizedBox(
      width: 400,
      child: Row(
        children: [
          const Text('Age'),
          const SizedBox(width: 8),
          _AgeField(
            label: 'Min age',
            value: min,
            onCommit: (v) => onBound(min: v),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('–'),
          ),
          _AgeField(
            label: 'Max age',
            value: max,
            onCommit: (v) => onBound(max: v),
          ),
          Expanded(
            child: RangeSlider(
              values: ages,
              min: 0,
              max: 100,
              divisions: 100,
              labels: RangeLabels('$min', '$max'),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small numeric field for one end of the age range. The typed value is
/// applied on Enter or when the field loses focus; while the field is not
/// being edited it follows [value] (e.g. when the slider moves).
class _AgeField extends StatefulWidget {
  const _AgeField({
    required this.label,
    required this.value,
    required this.onCommit,
  });

  final String label;
  final int value;
  final ValueChanged<int> onCommit;

  @override
  State<_AgeField> createState() => _AgeFieldState();
}

class _AgeFieldState extends State<_AgeField> {
  late final _text = TextEditingController(text: '${widget.value}');
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_AgeField old) {
    super.didUpdateWidget(old);
    final changed = old.value != widget.value;
    if ((changed || !_focus.hasFocus) && _text.text != '${widget.value}') {
      _text.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    } else {
      _commit();
    }
  }

  void _commit() {
    final parsed = int.tryParse(_text.text)?.clamp(0, 100);
    if (parsed != null && parsed != widget.value) {
      widget.onCommit(parsed);
    } else {
      // Empty, out of range or unchanged: show the value actually in use.
      _text.text = '${widget.value}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.label,
      child: SizedBox(
        width: 56,
        child: TextField(
          controller: _text,
          focusNode: _focus,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          decoration: const InputDecoration(
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _commit(),
        ),
      ),
    );
  }
}

/// Tells the [_Section]s below whether the window is phone sized.
class _Compact extends InheritedWidget {
  const _Compact(this.compact, {required super.child});

  final bool compact;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Compact>()?.compact ?? false;

  @override
  bool updateShouldNotify(_Compact old) => compact != old.compact;
}

/// A flat card whose title shares one wrapping row with its [controls], so
/// that no vertical space goes to a header.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.controls,
    required this.onGenerate,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> controls;

  /// Drives the Generate button, which always sits on its own line below
  /// [controls] so it stays in the same place whatever the window width.
  final VoidCallback onGenerate;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        Text(title, style: theme.textTheme.titleMedium),
      ],
    );
    // A phone scrolls anyway, so Generate can have more room around it.
    final compact = _Compact.of(context);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact)
              // On a phone every control gets a full-width line of its own.
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Align(alignment: Alignment.centerLeft, child: heading),
                  ...controls,
                ],
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [heading, ...controls],
              ),
            SizedBox(height: compact ? 12 : 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                onPressed: onGenerate,
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Generate'),
              ),
            ),
            Divider(height: compact ? 28 : 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
