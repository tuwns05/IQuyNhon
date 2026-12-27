// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';

/// Exact motion curves ported from Lucian #062 CSS tokens (`--ux-ease`, `--ux-spring`, shake).
class AuthFeedbackMotion {
  AuthFeedbackMotion._();

  static const Curve uxEase = Cubic(0.2, 0.8, 0.2, 1.0);
  static const Curve uxSpring = Cubic(0.34, 1.45, 0.64, 1.0);
  static const Curve uxShake = Cubic(0.36, 0.07, 0.19, 0.97);

  static const Duration shakeDuration = Duration(milliseconds: 500);
  static const Duration paneSlideDuration = Duration(milliseconds: 600);
  static const Duration paneFadeDuration = Duration(milliseconds: 400);
  static const Duration fieldFocusDuration = Duration(milliseconds: 250);
  static const Duration eyeDuration = Duration(milliseconds: 350);
  static const Duration capsDuration = Duration(milliseconds: 200);
  static const Duration errorRevealDuration = Duration(milliseconds: 350);
  static const Duration buttonMorphDuration = Duration(milliseconds: 450);
  static const Duration buttonLabelDuration = Duration(milliseconds: 200);
  static const Duration buttonPressDuration = Duration(milliseconds: 300);
  static const Duration buttonColorDuration = Duration(milliseconds: 400);
  static const Duration buttonSpinDuration = Duration(milliseconds: 700);
  static const Duration checkDrawDuration = Duration(milliseconds: 400);
  static const Duration checkDrawDelay = Duration(milliseconds: 100);
  static const Duration successHoldDuration = Duration(milliseconds: 650);

  /// Respects `prefers-reduced-motion` (`MediaQuery.disableAnimationsOf`).
  static Duration resolve(BuildContext context, Duration normal) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disableAnimations ? Duration.zero : normal;
  }

  static bool isReduced(BuildContext context) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }
}

/// Maps `--ux-*` light and dark color tokens onto the project's theme system.
class AuthFeedbackPalette {
  const AuthFeedbackPalette({
    required this.page,
    required this.surface,
    required this.surface2,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.line,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.mint,
    required this.warn,
    required this.danger,
    required this.shadowStrong,
    required this.brandGradient,
  });

  final Color page;
  final Color surface;
  final Color surface2;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color line;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color mint;
  final Color warn;
  final Color danger;
  final Color shadowStrong;
  final LinearGradient brandGradient;

  static AuthFeedbackPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const AuthFeedbackPalette(
        page: Color(0xFF07080D),
        surface: Color(0xFF13141C),
        surface2: Color(0xFF1A1B25),
        ink: Color(0xFFF4F0E8),
        ink2: Color(0xADF4F0E8),
        ink3: Color(0x6BF4F0E8),
        line: Color(0x14FFFFFF),
        accent: AppColors.blueberry60,
        accentSoft: Color(0x2666BEFF),
        accentInk: Color(0xFF0B0C12),
        mint: AppColors.watermelon60,
        warn: AppColors.cempedak70,
        danger: AppColors.rambutan60,
        shadowStrong: Color(0xB8000000),
        brandGradient: LinearGradient(
          begin: Alignment(-0.8, -0.8),
          end: Alignment(0.8, 0.8),
          colors: [
            AppColors.blueberry60,
            AppColors.blueberry80,
            AppColors.watermelon60,
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      );
    }

    return const AuthFeedbackPalette(
      page: Color(0xFFF4F2EE),
      surface: AppColors.mono0,
      surface2: Color(0xFFF5F3EF),
      ink: Color(0xFF16151B),
      ink2: Color(0xFF57535F),
      ink3: Color(0xFF8E8A97),
      line: Color(0x1716151B),
      accent: AppColors.blueberry100,
      accentSoft: Color(0x1F0093FF),
      accentInk: AppColors.mono0,
      mint: AppColors.watermelon100,
      warn: Color(0xFFD6731E),
      danger: AppColors.rambutan100,
      shadowStrong: Color(0x4D281E50),
      brandGradient: LinearGradient(
        begin: Alignment(-0.8, -0.8),
        end: Alignment(0.8, 0.8),
        colors: [
          AppColors.blueberry100,
          Color(0xFF2F8FE0),
          AppColors.watermelon100,
        ],
        stops: [0.0, 0.55, 1.0],
      ),
    );
  }
}
