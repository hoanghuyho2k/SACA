// FILE: lib/core/widgets/saca_app_bar.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/route_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Custom app bar with two modes: standard (just back button/logo) 
/// and questionnaire (Question X, subtitle, sound icon).
class SacaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SacaAppBar({
    super.key,
    this.showBack = true,
    this.questionNumber,
    this.totalQuestions = 7,
    this.subtitle,
  });

  final bool showBack;
  
  /// If provided, renders the "Question X" header instead of the SACA logo.
  final int? questionNumber;
  final int totalQuestions;
  final String? subtitle;

  String? get _backRoute {
    if (questionNumber == null) return null;

    switch (questionNumber) {
      case 1:
        return RouteConstants.home;
      case 2:
        return RouteConstants.q1Problem;
      case 3:
        return RouteConstants.q2Duration;
      case 4:
        return RouteConstants.q3PainScale;
      case 5:
        return RouteConstants.q4Medicine;
      case 6:
      case 7:
        return RouteConstants.q5OtherPain;
      default:
        return RouteConstants.home;
    }
  }

  @override
  Size get preferredSize => Size.fromHeight(questionNumber != null ? 80 : 60);

  @override
  Widget build(BuildContext context) {
    if (questionNumber != null) {
      return AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        automaticallyImplyLeading: false, // Custom spacing
        flexibleSpace: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (showBack)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                    onPressed: () {
                      final backRoute = _backRoute;
                      if (backRoute != null) {
                        context.go(backRoute);
                      } else if (Navigator.canPop(context)) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Question $questionNumber',
                        style: AppTextStyles.display.copyWith(
                          fontSize: 32, 
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kweschon $questionNumber lo $totalQuestions',
                        style: AppTextStyles.kriolDarkBg.copyWith(
                          color: AppColors.textKriolDarkBg,
                        ),
                      ),
                    ],
                  ),
                ),
                // Sound Icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.music_note,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Standard mode (Home, Language, Input Mode)
    return AppBar(
      backgroundColor: AppColors.primary,
      elevation: 0,
      centerTitle: true,
      automaticallyImplyLeading: false,
      iconTheme: const IconThemeData(color: Colors.white),
      leading: showBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
              onPressed: () {
                if (GoRouter.of(context).canPop()) {
                  GoRouter.of(context).pop();
                } else {
                  context.go(RouteConstants.splash);
                }
              },
            )
          : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.4),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SACA',
                style: AppTextStyles.heading.copyWith(
                  color: Colors.white,
                  fontSize: 20,
                  letterSpacing: 1.5,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!.toUpperCase(),
                  style: AppTextStyles.body.copyWith(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 11,
                    letterSpacing: 0.8,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
