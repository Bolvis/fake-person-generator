import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/checksums.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/presets.dart';
import '../core/random_utils.dart';
import '../data/countries.dart';
import '../data/iban.dart';
import '../data/person.dart';
import 'copy_field.dart';
import 'filterable_dropdown.dart';
import 'preset_bar.dart';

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
  late CountryProfile _ibanResultCountry; // country _iban was generated for

  List<Preset> _presets = [];

  @override
  void initState() {
    super.initState();
    _person = _newPerson();
    _iban = _newIban();
    PresetStore.instance.load().then(
      (p) {
        if (mounted) setState(() => _presets = p);
      },
      onError: (Object e) {
        _presetsLoadFailed = true;
        _showError('Could not load presets: $e');
      },
    );
  }

  /// Set when the presets file exists but could not be read; saving is then
  /// refused so the unreadable file is not overwritten with an empty list.
  bool _presetsLoadFailed = false;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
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

  String _describePreset(Preset p) {
    String country(String code) =>
        countries.where((c) => c.code == code).firstOrNull?.name ?? code;
    final gender = switch (p.gender) {
      GenderChoice.random => 'any gender',
      GenderChoice.male => 'male',
      GenderChoice.female => 'female',
    };
    return '${country(p.personCountry)}, $gender, age ${p.minAge}–${p.maxAge} · '
        'IBAN: ${country(p.ibanCountry)}, ${p.bank ?? 'random bank'}';
  }

  /// Applies a preset's settings and generates fresh data for them: picking
  /// a preset is an explicit request for that kind of person.
  void _applyPreset(int index) {
    if (index >= _presets.length) return;
    final p = _presets[index];
    CountryProfile? byCode(String code) =>
        countries.where((c) => c.code == code).firstOrNull;
    setState(() {
      _country = byCode(p.personCountry) ?? _country;
      _gender = p.gender;
      final min = p.minAge.clamp(0, 100);
      final max = p.maxAge.clamp(min, 100);
      _ages = RangeValues(min.toDouble(), max.toDouble());
      _ibanCountry = byCode(p.ibanCountry) ?? _ibanCountry;
      _bank = _ibanCountry.iban.banks
          .where((b) => b.name == p.bank)
          .firstOrNull;
      _person = _newPerson();
      _iban = _newIban();
    });
  }

  void _setPresets(List<Preset> presets) {
    setState(() => _presets = presets);
    if (_presetsLoadFailed) {
      _showError(
        'Presets were not saved: the presets file could not be read at '
        'startup, and saving would overwrite it.',
      );
      return;
    }
    PresetStore.instance
        .save(presets)
        .catchError((Object e) => _showError('Could not save presets: $e'));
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
    _setPresets([
      for (var i = 0; i < _presets.length; i++)
        i == existing ? preset : _presets[i],
      if (existing < 0) preset,
    ]);
  }

  Future<void> _onPresetAction(int index, PresetAction action) async {
    final p = _presets[index];
    switch (action) {
      case PresetAction.update:
        _setPresets([..._presets]..[index] = _currentSettings(p.name));
      case PresetAction.rename:
        final name = await askPresetName(
          context,
          title: 'Rename preset',
          initial: p.name,
          confirmLabel: 'Rename',
        );
        if (name == null || !mounted) return;
        _setPresets([..._presets]..[index] = p.copyWith(name: name));
      case PresetAction.delete:
        _setPresets([..._presets]..removeAt(index));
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

  IbanResult _newIban() {
    _ibanResultCountry = _ibanCountry;
    return generateIban(_random, _ibanCountry.code, _ibanCountry.iban, _bank);
  }

  void _regeneratePerson() => setState(() => _person = _newPerson());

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
  void _regenerateIban() => setState(() => _iban = _newIban());
  void _regenerateAll() => setState(() {
    _person = _newPerson();
    _iban = _newIban();
  });

  @override
  Widget build(BuildContext context) {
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
          appBar: AppBar(
            title: const Text('Fake Person Generator'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _regenerateAll,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Regenerate all  (⌘/Ctrl+G)'),
                ),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final person = _personCard(context);
              final iban = _ibanCard(context);
              final wide = constraints.maxWidth >= 1100;
              final cards = wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: person),
                        const SizedBox(width: 16),
                        Expanded(flex: 5, child: iban),
                      ],
                    )
                  : Column(
                      children: [person, const SizedBox(height: 16), iban],
                    );
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PresetBar(
                      presets: _presets,
                      activeIndex: _activePresetIndex,
                      describe: _describePreset,
                      onApply: _applyPreset,
                      onSaveNew: _saveNewPreset,
                      onAction: _onPresetAction,
                    ),
                    const SizedBox(height: 16),
                    cards,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Person
  // ---------------------------------------------------------------------------

  Widget _personCard(BuildContext context) {
    final p = _person;
    final age = ageOn(p.birthDate, DateTime.now());
    final birth =
        '${p.birthDate.year}-${pad(p.birthDate.month, 2)}-${pad(p.birthDate.day, 2)}';
    final ssnLabel = _personCountry.ssnLabel;

    final allText = [
      'Name: ${p.fullName}',
      'Gender: ${p.gender.name}',
      'Birth date: $birth',
      'Email: ${p.email.value}',
      'Phone: ${p.phone.value}',
      '$ssnLabel: ${p.ssn.value}',
    ].join('\n');

    return _Section(
      title: 'Person',
      icon: Icons.person_outline,
      controls: [
        _countryDropdown(
          label: 'Country',
          value: _country,
          onChanged: (c) => setState(() {
            _country = c;
          }),
        ),
        SegmentedButton<GenderChoice>(
          segments: const [
            ButtonSegment(value: GenderChoice.random, label: Text('Random')),
            ButtonSegment(value: GenderChoice.male, label: Text('Male')),
            ButtonSegment(value: GenderChoice.female, label: Text('Female')),
          ],
          selected: {_gender},
          onSelectionChanged: (s) => setState(() {
            _gender = s.first;
          }),
        ),
        SizedBox(
          width: 420,
          child: Row(
            children: [
              const Text('Age'),
              const SizedBox(width: 8),
              _AgeField(
                label: 'Min age',
                value: _ages.start.round(),
                onCommit: (v) => _setAgeBound(min: v),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('–'),
              ),
              _AgeField(
                label: 'Max age',
                value: _ages.end.round(),
                onCommit: (v) => _setAgeBound(max: v),
              ),
              Expanded(
                child: RangeSlider(
                  values: _ages,
                  min: 0,
                  max: 100,
                  divisions: 100,
                  labels: RangeLabels(
                    '${_ages.start.round()}',
                    '${_ages.end.round()}',
                  ),
                  onChanged: (v) => setState(() => _ages = v),
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: _regeneratePerson,
          icon: const Icon(Icons.casino_outlined),
          label: const Text('Generate'),
        ),
      ],
      children: [
        CopyField(label: 'Full name', value: p.fullName),
        CopyField(label: 'First name', value: p.firstName),
        CopyField(label: 'Last name', value: p.lastName),
        CopyField(
          label: 'Birth date',
          value: '$birth  (age $age)',
          copyText: birth,
        ),
        CopyField.generated(label: 'Email', generated: p.email),
        CopyField(
          label: 'Phone',
          value: p.phone.value,
          copyText: p.phone.value.replaceAll(RegExp(r'\s'), ''),
          safety: p.phone.safety,
          note: p.phone.note,
        ),
        CopyField.generated(label: ssnLabel, generated: p.ssn),
        if (!_personCountry.ssnUsesBirthDate)
          Padding(
            padding: const EdgeInsets.only(left: 170, top: 2),
            child: Text(
              '${_personCountry.ssnLabel} does not encode a birth date, so the age range does not affect it.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () =>
                copyToClipboard(context, 'all person fields', allText),
            icon: const Icon(Icons.copy_all),
            label: const Text('Copy all'),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // IBAN
  // ---------------------------------------------------------------------------

  Widget _ibanCard(BuildContext context) {
    final spec = _ibanCountry.iban;
    final resultSpec = _ibanResultCountry.iban;
    final valid = isValidIban(_iban.iban);
    return _Section(
      title: 'IBAN',
      icon: Icons.account_balance_outlined,
      controls: [
        _countryDropdown(
          label: 'Country',
          value: _ibanCountry,
          onChanged: (c) => setState(() {
            _ibanCountry = c;
            _bank = null;
          }),
        ),
        FilterableDropdown<Bank?>(
          key: ValueKey(_ibanCountry.code),
          label: 'Bank (optional)',
          width: 260,
          value: _bank,
          enabled: spec.banks.isNotEmpty,
          entries: [
            const DropdownMenuEntry<Bank?>(value: null, label: 'Random bank'),
            for (final b in spec.banks)
              DropdownMenuEntry<Bank?>(value: b, label: b.name),
          ],
          onSelected: (b) => setState(() {
            _bank = b;
          }),
        ),
        FilledButton.icon(
          onPressed: _regenerateIban,
          icon: const Icon(Icons.casino_outlined),
          label: const Text('Generate'),
        ),
      ],
      children: [
        CopyField(
          label: 'IBAN',
          value: groupIban(_iban.iban),
          copyText: _iban.iban,
        ),
        CopyField(label: 'Bank', value: _iban.bankName ?? '—'),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              valid ? Icons.check_circle_outline : Icons.error_outline,
              size: 16,
              color: valid ? Colors.green : Colors.red,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                valid
                    ? 'Passes the IBAN MOD-97 check and the national check digits where they exist. '
                          'The account number is random and almost certainly does not exist.'
                    : 'Checksum failed. Please report this.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (resultSpec.note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              resultSpec.note!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _countryDropdown({
    required String label,
    required CountryProfile value,
    required ValueChanged<CountryProfile> onChanged,
  }) {
    return FilterableDropdown<CountryProfile>(
      label: label,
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
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _text.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _text.text.length,
        );
      } else {
        _commit();
      }
    });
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
    _focus.dispose();
    _text.dispose();
    super.dispose();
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

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.controls,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> controls;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: controls,
            ),
            const Divider(height: 32),
            ...children,
          ],
        ),
      ),
    );
  }
}
