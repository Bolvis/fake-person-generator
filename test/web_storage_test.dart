@TestOn('browser')
library;

import 'package:fake_person_generator/core/models.dart';
import 'package:fake_person_generator/core/preset_storage.dart';
import 'package:fake_person_generator/core/presets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

void main() {
  test('the web build stores presets in localStorage', () async {
    web.window.localStorage.clear();
    final store = createPlatformPresetStore();
    expect(await store.load(), isEmpty);

    const p = Preset(
      name: 'PL teen',
      personCountry: 'PL',
      gender: GenderChoice.random,
      minAge: 10,
      maxAge: 15,
      ibanCountry: 'PL',
      bank: 'PKO Bank Polski',
    );
    await store.save([p]);

    // A fresh store (as after a page reload) reads the same data back.
    final back = await createPlatformPresetStore().load();
    expect(back.single.name, 'PL teen');
    expect(back.single.sameSettings(p), isTrue);
  });
}
