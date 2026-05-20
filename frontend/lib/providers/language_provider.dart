// FILE: lib/providers/language_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supported application languages.
enum AppLanguage { english, kriol }

/// Global provider holding the user's selected language.
/// Defaults to English until explicitly set on the language selection screen.
final languageProvider = StateProvider<AppLanguage>(
  (ref) => AppLanguage.english,
);
