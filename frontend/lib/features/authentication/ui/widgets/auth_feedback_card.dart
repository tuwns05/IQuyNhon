// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../constants/app_strings.dart';
import 'auth_feedback_theme.dart';

/// Controller allowing a form to trigger the `.u062.shake` head-shake feedback.
class AuthCardShakeController {
  VoidCallback? _trigger;

  void shake() {
    _trigger?.call();
  }

  void _attach(VoidCallback trigger) {
    _trigger = trigger;
  }

  void _detach() {
    _trigger = null;
  }
}

/// Port of `.u062` card shell, head-shake keyframes, and sliding welcome pane.
class AuthFeedbackCard extends StatefulWidget {
  const AuthFeedbackCard({
    super.key,
    required this.shakeController,
    required this.isSignedIn,
    required this.formPane,
    required this.welcomeName,
    required this.welcomeSubtitle,
    required this.onContinue,
    required this.onUseAnotherAccount,
    this.maxWidth = 368,
    this.minHeight = 500,
    this.welcomeTitlePrefix = AppStrings.welcomeGreetingPrefix,
  });

  final AuthCardShakeController shakeController;
  final bool isSignedIn;
  final Widget formPane;
  final String welcomeName;
  final String welcomeSubtitle;
  final String welcomeTitlePrefix;
  final VoidCallback onContinue;
  final VoidCallback onUseAnotherAccount;
  final double maxWidth;
  final double minHeight;

  @override
  State<AuthFeedbackCard> createState() => _AuthFeedbackCardState();
}

class _AuthFeedbackCardState extends State<AuthFeedbackCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeDx;
  late final Animation<double> _shakeAngle;
  final FocusNode _continueFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: AuthFeedbackMotion.shakeDuration,
    );

    final curved = CurvedAnimation(
      parent: _shakeController,
      curve: AuthFeedbackMotion.uxShake,
    );

    _shakeDx = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -9.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -9.0, end: 8.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 4.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 4.0, end: -2.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -2.0, end: 0.0), weight: 25),
    ]).animate(curved);

    _shakeAngle = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: -0.6 * math.pi / 180),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: Tween(begin: -0.6 * math.pi / 180, end: 0.5 * math.pi / 180),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.5 * math.pi / 180, end: 0.0),
        weight: 70,
      ),
    ]).animate(curved);

    widget.shakeController._attach(_triggerShake);
  }

  @override
  void didUpdateWidget(covariant AuthFeedbackCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shakeController != widget.shakeController) {
      oldWidget.shakeController._detach();
      widget.shakeController._attach(_triggerShake);
    }
    if (!oldWidget.isSignedIn && widget.isSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _continueFocusNode.requestFocus();
      });
    }
  }

  void _triggerShake() {
    if (!mounted || AuthFeedbackMotion.isReduced(context)) return;
    _shakeController.forward(from: 0);
  }

  @override
  void dispose() {
    widget.shakeController._detach();
    _shakeController.dispose();
    _continueFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AuthFeedbackPalette.of(context);
    final slideDuration = AuthFeedbackMotion.resolve(
      context,
      AuthFeedbackMotion.paneSlideDuration,
    );
    final fadeDuration = AuthFeedbackMotion.resolve(
      context,
      AuthFeedbackMotion.paneFadeDuration,
    );

    final initials = widget.welcomeName.trim().isEmpty
        ? 'QN'
        : widget.welcomeName
            .trim()
            .split(RegExp(r'\s+'))
            .last
            .characters
            .first
            .toUpperCase();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth,
        minHeight: widget.minHeight,
      ),
      child: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeDx.value, 0),
            child: Transform.rotate(
              angle: _shakeAngle.value,
              child: child,
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: palette.line),
            boxShadow: [
              BoxShadow(
                color: palette.shadowStrong,
                blurRadius: 60,
                spreadRadius: -36,
                offset: const Offset(0, 30),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Primary form pane drives the natural card height.
              IgnorePointer(
                ignoring: widget.isSignedIn,
                child: ExcludeSemantics(
                  excluding: widget.isSignedIn,
                  child: AnimatedSlide(
                    offset: widget.isSignedIn
                        ? const Offset(-0.3, 0)
                        : Offset.zero,
                    duration: slideDuration,
                    curve: AuthFeedbackMotion.uxEase,
                    child: AnimatedOpacity(
                      opacity: widget.isSignedIn ? 0.0 : 1.0,
                      duration: fadeDuration,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
                        child: widget.formPane,
                      ),
                    ),
                  ),
                ),
              ),
              // Welcome pane slides in from the right on success.
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !widget.isSignedIn,
                  child: ExcludeSemantics(
                    excluding: !widget.isSignedIn,
                    child: AnimatedSlide(
                      offset: widget.isSignedIn
                          ? Offset.zero
                          : const Offset(1.0, 0),
                      duration: slideDuration,
                      curve: AuthFeedbackMotion.uxEase,
                      child: AnimatedOpacity(
                        opacity: widget.isSignedIn ? 1.0 : 0.0,
                        duration: fadeDuration,
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const RadialGradient(
                                    center: Alignment(-0.24, -0.36),
                                    radius: 0.9,
                                    colors: [
                                      Color(0xFFFFE2C2),
                                      Color(0xFFF2A27A),
                                      Color(0xFFB5577A),
                                    ],
                                    stops: [0.0, 0.45, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: palette.surface,
                                      spreadRadius: 6,
                                    ),
                                    BoxShadow(
                                      color: palette.mint,
                                      spreadRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    initials,
                                    style: const TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                '${widget.welcomeTitlePrefix}, ${widget.welcomeName}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: palette.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.welcomeSubtitle,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: palette.ink3,
                                ),
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: FilledButton(
                                  focusNode: _continueFocusNode,
                                  onPressed: widget.onContinue,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: palette.mint,
                                    foregroundColor: palette.accentInk,
                                    shape: const StadiumBorder(),
                                    textStyle: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: const Text(AppStrings.continueToApp),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: widget.onUseAnotherAccount,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  backgroundColor: palette.surface2,
                                  foregroundColor: palette.ink,
                                  shape: const StadiumBorder(),
                                  textStyle: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                child: const Text(AppStrings.useAnotherAccount),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient square logo tile ported from `.u062-logo`.
class AuthBrandLogo extends StatelessWidget {
  const AuthBrandLogo({super.key, required this.palette});

  final AuthFeedbackPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: palette.brandGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: palette.accent.withValues(alpha: 0.45),
            blurRadius: 20,
            spreadRadius: -10,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.location_city_rounded,
        size: 24,
        color: Colors.white,
      ),
    );
  }
}
