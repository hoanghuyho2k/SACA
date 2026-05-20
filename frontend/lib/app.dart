// FILE: lib/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/route_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/language/language_selection_screen.dart';
import 'features/questionnaire/screens/body_map_screen.dart';
import 'features/questionnaire/screens/q1_problem_screen.dart';
import 'features/questionnaire/screens/q2_duration_screen.dart';
import 'features/questionnaire/screens/q3_pain_scale_screen.dart';
import 'features/questionnaire/screens/q4_medicine_screen.dart';
import 'features/questionnaire/screens/q5_other_pain_screen.dart';
import 'features/questionnaire/screens/q6_anything_else_screen.dart';
import 'features/results/results_screen.dart';
import 'features/splash/splash_screen.dart';

/// Root application widget with GoRouter navigation.
class SacaApp extends ConsumerWidget {
  const SacaApp({super.key});

  static final GoRouter _router = GoRouter(
    initialLocation: RouteConstants.splash,
    routes: [
      GoRoute(
        path: RouteConstants.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteConstants.languageSelection,
        builder: (context, state) => const LanguageSelectionScreen(),
      ),
      GoRoute(
        path: RouteConstants.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: RouteConstants.q1Problem,
        builder: (context, state) => const Q1ProblemScreen(),
      ),
      GoRoute(
        path: RouteConstants.q2Duration,
        builder: (context, state) => const Q2DurationScreen(),
      ),
      GoRoute(
        path: RouteConstants.q3PainScale,
        builder: (context, state) => const Q3PainScaleScreen(),
      ),
      GoRoute(
        path: RouteConstants.q4Medicine,
        builder: (context, state) => const Q4MedicineScreen(),
      ),
      GoRoute(
        path: RouteConstants.q5OtherPain,
        builder: (context, state) => const Q5OtherPainScreen(),
      ),
      GoRoute(
        path: RouteConstants.bodyMap,
        builder: (context, state) => const BodyMapScreen(),
      ),
      GoRoute(
        path: RouteConstants.q6AnythingElse,
        builder: (context, state) => const Q6AnythingElseScreen(),
      ),
      GoRoute(
        path: RouteConstants.results,
        builder: (context, state) => const ResultsScreen(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'SACA — Smart Adaptive Clinical Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
    );
  }
}
