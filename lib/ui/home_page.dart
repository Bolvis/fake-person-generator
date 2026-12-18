import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/checksums.dart';
import '../core/models.dart';
import '../core/random_utils.dart';
import '../data/countries.dart';
import '../data/iban.dart';
import '../data/person.dart';
import 'copy_field.dart';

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

  // IBAN settings
  CountryProfile _ibanCountry = countries.first;
  Bank? _bank; // null = random bank
  late IbanResult _iban;

  @override
  void initState() {
    super.initState();
    _person = _newPerson();
    _iban = _newIban();
  }

  Person _newPerson() => generatePerson(
    _random,
    _country,
    genderChoice: _gender,
    minAge: _ages.start.round(),
    maxAge: _ages.end.round(),
  );

  IbanResult _newIban() =>
      generateIban(_random, _ibanCountry.code, _ibanCountry.iban, _bank);

  void _regeneratePerson() => setState(() => _person = _newPerson());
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
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: wide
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
    final ssnLabel = _country.ssnLabel;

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
            _person = _newPerson();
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
            _person = _newPerson();
          }),
        ),
        SizedBox(
          width: 360,
          child: Row(
            children: [
              Text('Age ${_ages.start.round()}–${_ages.end.round()}'),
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
                  onChangeEnd: (_) => _regeneratePerson(),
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
        CopyField.generated(label: 'Phone', generated: p.phone),
        CopyField(
          label: 'Phone (digits)',
          value: p.phone.value.replaceAll(' ', ''),
          safety: p.phone.safety,
          note: p.phone.note,
        ),
        CopyField.generated(label: ssnLabel, generated: p.ssn),
        if (!_country.ssnUsesBirthDate)
          Padding(
            padding: const EdgeInsets.only(left: 170, top: 2),
            child: Text(
              '${_country.ssnLabel} does not encode a birth date, so the age range does not affect it.',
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
            _iban = _newIban();
          }),
        ),
        DropdownMenu<Bank?>(
          key: ValueKey(_ibanCountry.code),
          label: const Text('Bank (optional)'),
          width: 260,
          initialSelection: _bank,
          enabled: spec.banks.isNotEmpty,
          dropdownMenuEntries: [
            const DropdownMenuEntry<Bank?>(value: null, label: 'Random bank'),
            for (final b in spec.banks)
              DropdownMenuEntry<Bank?>(value: b, label: b.name),
          ],
          onSelected: (b) => setState(() {
            _bank = b;
            _iban = _newIban();
          }),
        ),
        FilledButton.icon(
          onPressed: _regenerateIban,
          icon: const Icon(Icons.casino_outlined),
          label: const Text('Generate'),
        ),
      ],
      children: [
        CopyField(label: 'IBAN', value: groupIban(_iban.iban)),
        CopyField(label: 'IBAN (compact)', value: _iban.iban),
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
        if (spec.note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              spec.note!,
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
    return DropdownMenu<CountryProfile>(
      label: Text(label),
      width: 230,
      initialSelection: value,
      requestFocusOnTap: false,
      dropdownMenuEntries: [
        for (final c in countries)
          DropdownMenuEntry(value: c, label: '${c.name} (${c.code})'),
      ],
      onSelected: (c) {
        if (c != null) onChanged(c);
      },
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
