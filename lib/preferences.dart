import 'package:essentiel/theme.dart';
import 'package:material_ui/material_ui.dart';

const _themeNames = {
  ThemeMode.system: 'Système',
  ThemeMode.light: 'Clair',
  ThemeMode.dark: 'Sombre',
};

Future<void> showPreferencesDialog(BuildContext context) => showDialog(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Préférences'),
    contentPadding: const EdgeInsets.symmetric(vertical: 16),
    content: SingleChildScrollView(
      child: ValueListenableBuilder(
        valueListenable: themeMode,
        builder: (context, mode, _) => RadioGroup<ThemeMode>(
          groupValue: mode,
          onChanged: (chosen) async {
            final messenger = ScaffoldMessenger.of(context);
            if (await saveThemeMode(chosen!)) return;
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Le thème n’a pas pu être enregistré.'),
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Text('Thème', style: TextStyle(fontSize: 18)),
              ),
              for (final MapEntry(:key, :value) in _themeNames.entries)
                RadioListTile(value: key, title: Text(value)),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Fermer'),
      ),
    ],
  ),
);
