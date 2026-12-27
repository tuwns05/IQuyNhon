// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'auth_feedback_theme.dart';

enum AuthButtonState { idle, busy, ok }

/// Port of `.u062-go`: morphs from full-width pill into a 54px spinning circle,
/// then turns into a mint green circle with an animated drawn checkmark.
class AuthMorphButton extends StatefulWidget {
  const AuthMorphButton({
    super.key,
    required this.label,
    required this.busyLabel,
    required this.successLabel,
    required this.state,
    required this.onPressed,
  });

  final String label;
  final String busyLabel;
  final String successLabel;
  final AuthButtonState state;
  final VoidCallback? onPressed;

  @override
  State<AuthMorphButton> createState() => _AuthMorphButtonState();
}

class _AuthMorphButtonState extends State<AuthMorphButton>
    with TickerProviderStateMixin {
  late final AnimationController _spinController;
  late final AnimationController _checkController;
  bool _pressed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: AuthFeedbackMotion.buttonSpinDuration,
    );
    _checkController = AnimationController(
      vsync: this,
      duration: AuthFeedbackMotion.checkDrawDuration,
    );
    _syncControllers(AuthButtonState.idle, widget.state);
  }

  @override
  void didUpdateWidget(covariant AuthMorphButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _syncControllers(oldWidget.state, widget.state);
    }
  }

  void _syncControllers(AuthButtonState from, AuthButtonState to) {
    if (to == AuthButtonState.busy) {
      _checkController.reset();
      if (!AuthFeedbackMotion.isReduced(context)) {
        _spinController.repeat();
      }
    } else if (to == AuthButtonState.ok) {
      _spinController.stop();
      _spinController.reset();
      if (AuthFeedbackMotion.isReduced(context)) {
        _checkController.value = 1.0;
      } else {
        Future<void>.delayed(AuthFeedbackMotion.checkDrawDelay, () {
          if (mounted && widget.state == AuthButtonState.ok) {
            _checkController.forward(from: 0);
          }
        });
      }
    } else {
      _spinController.stop();
      _spinController.reset();
      _checkController.reset();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    _checkController.dispose();
    super.dispose();
  }

  String get _semanticLabel => switch (widget.state) {
        AuthButtonState.idle => widget.label,
        AuthButtonState.busy => widget.busyLabel,
        AuthButtonState.ok => widget.successLabel,
      };

  @override
  Widget build(BuildContext context) {
    final palette = AuthFeedbackPalette.of(context);
    final reduced = AuthFeedbackMotion.isReduced(context);
    final isCompact = widget.state != AuthButtonState.idle;
    final isEnabled =
        widget.state == AuthButtonState.idle && widget.onPressed != null;

    final backgroundColor =
        widget.state == AuthButtonState.ok ? palette.mint : palette.ink;
    final foregroundColor =
        widget.state == AuthButtonState.ok ? palette.accentInk : palette.page;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 288.0;
        final targetWidth = isCompact ? 54.0 : fullWidth;
        final targetRadius = isCompact ? 27.0 : 17.0;

        return Semantics(
          button: true,
          enabled: isEnabled,
          label: _semanticLabel,
          child: Center(
            child: FocusableActionDetector(
              enabled: isEnabled,
              onShowFocusHighlight: (focused) {
                setState(() => _focused = focused);
              },
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    if (isEnabled) widget.onPressed?.call();
                    return null;
                  },
                ),
              },
              child: GestureDetector(
                onTapDown: isEnabled
                    ? (_) => setState(() => _pressed = true)
                    : null,
                onTapUp: isEnabled
                    ? (_) => setState(() => _pressed = false)
                    : null,
                onTapCancel: isEnabled
                    ? () => setState(() => _pressed = false)
                    : null,
                onTap: isEnabled ? widget.onPressed : null,
                child: AnimatedScale(
                  scale: _pressed ? 0.97 : 1.0,
                  duration: AuthFeedbackMotion.resolve(
                    context,
                    AuthFeedbackMotion.buttonPressDuration,
                  ),
                  curve: AuthFeedbackMotion.uxSpring,
                  child: AnimatedContainer(
                    duration: AuthFeedbackMotion.resolve(
                      context,
                      AuthFeedbackMotion.buttonMorphDuration,
                    ),
                    curve: AuthFeedbackMotion.uxSpring,
                    width: targetWidth,
                    height: 54,
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(targetRadius),
                      border: _focused
                          ? Border.all(color: palette.accent, width: 2)
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedOpacity(
                          opacity: isCompact ? 0.0 : 1.0,
                          duration: AuthFeedbackMotion.resolve(
                            context,
                            AuthFeedbackMotion.buttonLabelDuration,
                          ),
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: foregroundColor,
                              letterSpacing: -0.15,
                            ),
                          ),
                        ),
                        if (widget.state == AuthButtonState.busy)
                          reduced
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      foregroundColor,
                                    ),
                                  ),
                                )
                              : AnimatedBuilder(
                                  animation: _spinController,
                                  builder: (context, child) {
                                    return Transform.rotate(
                                      angle: _spinController.value * 2 * math.pi,
                                      child: child,
                                    );
                                  },
                                  child: CustomPaint(
                                    size: const Size.square(22),
                                    painter: _SpinnerArcPainter(
                                      color: foregroundColor,
                                    ),
                                  ),
                                ),
                        if (widget.state == AuthButtonState.ok)
                          AnimatedBuilder(
                            animation: _checkController,
                            builder: (context, _) {
                              final progress = AuthFeedbackMotion.uxEase
                                  .transform(_checkController.value);
                              return CustomPaint(
                                size: const Size.square(26),
                                painter: _CheckmarkPainter(
                                  color: foregroundColor,
                                  progress: progress,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SpinnerArcPainter extends CustomPainter {
  _SpinnerArcPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3);
    canvas.drawArc(rect, 0, math.pi * 1.5, false, paint);
  }

  @override
  bool shouldRepaint(covariant _SpinnerArcPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CheckmarkPainter extends CustomPainter {
  _CheckmarkPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * (6 / 26), size.height * (13.5 / 26))
      ..lineTo(size.width * (10.5 / 26), size.height * (18 / 26))
      ..lineTo(size.width * (20 / 26), size.height * (8.5 / 26));

    final metric = path.computeMetrics().first;
    final extracted = metric.extractPath(0, metric.length * progress);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(extracted, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckmarkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}
