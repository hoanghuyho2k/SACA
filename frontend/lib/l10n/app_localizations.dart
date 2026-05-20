// FILE: lib/l10n/app_localizations.dart
import '../providers/language_provider.dart';
import 'translations_english.dart';
import 'translations_kriol.dart';

/// Lightweight localization service that returns the correct string
/// based on the currently selected [AppLanguage].
class AppLocalizations {
  const AppLocalizations._(this._strings);

  final Map<String, String> _strings;

  /// Factory that picks the right translation map.
  factory AppLocalizations.of(AppLanguage language) {
    switch (language) {
      case AppLanguage.english:
        return const AppLocalizations._(translationsEnglish);
      case AppLanguage.kriol:
        return const AppLocalizations._(translationsKriol);
    }
  }

  /// Look up a string by [key]. Supports simple `{placeholder}` replacement
  /// via the optional [args] map.
  String t(String key, {Map<String, String>? args}) {
    String value = _strings[key] ?? key;
    if (args != null) {
      args.forEach((placeholder, replacement) {
        value = value.replaceAll('{$placeholder}', replacement);
      });
    }
    return value;
  }
}
