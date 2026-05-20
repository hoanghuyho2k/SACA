// FILE: lib/core/widgets/bilingual_text.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../theme/app_text_styles.dart';

/// Displays a heading in the selected language with the alternate
/// language shown as a smaller subtitle underneath.
class BilingualText extends ConsumerWidget {
  const BilingualText({
    super.key,
    required this.englishKey,
    required this.kriolKey,
    this.headingStyle,
    this.subStyle,
    this.textAlign = TextAlign.center,
    this.isLightBackground = true,
  });

  /// Key used to look up the English string from [AppLocalizations].
  final String englishKey;

  /// Key used to look up the Kriol string from [AppLocalizations].
  final String kriolKey;

  final TextStyle? headingStyle;
  final TextStyle? subStyle;
  final TextAlign textAlign;
  final bool isLightBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final loc = AppLocalizations.of(language);

    final bool isEnglish = language == AppLanguage.english;
    final String primary = isEnglish ? loc.t(englishKey) : loc.t(kriolKey);
    final String secondary = isEnglish ? loc.t(kriolKey) : loc.t(englishKey);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: textAlign == TextAlign.start
          ? CrossAxisAlignment.start
          : textAlign == TextAlign.end
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.center,
      children: [
        Text(
          primary,
          style: headingStyle ?? AppTextStyles.heading,
          textAlign: textAlign,
        ),
        const SizedBox(height: 4),
        Text(
          secondary,
          style: subStyle ??
              (isLightBackground
                  ? AppTextStyles.kriolLightBg
                  : AppTextStyles.kriolDarkBg),
          textAlign: textAlign,
        ),
      ],
    );
  }
}
