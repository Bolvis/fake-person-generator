import 'package:material_ui/material_ui.dart';

import 'ui/home_page.dart';
import 'ui/safety_colors.dart';

void main() => runApp(const FakePersonApp());

/// The app. Its density is compact everywhere, so that everything fits in a
/// small window without scrolling.
class FakePersonApp extends StatelessWidget {
  const FakePersonApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Colors.indigo;
    return MaterialApp(
      title: 'Fake Person Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: seed,
        visualDensity: VisualDensity.compact,
        extensions: [SafetyColors.light],
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: seed,
        brightness: Brightness.dark,
        visualDensity: VisualDensity.compact,
        extensions: [SafetyColors.dark],
      ),
      home: const HomePage(),
    );
  }
}
