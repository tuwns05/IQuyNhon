// Lucian UX/UI Prompt #062 · MIT License (c) 2026 Seokwoooo · https://lucianlabs.dev/uxui-prompt/#062
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../constants/app_strings.dart';
import 'auth_feedback_theme.dart';

/// Port of `.u062-f`, `.u062-box`, `.u062-eye`, `.u062-caps`, and `.u062-err`.
class AuthInputField extends StatefulWidget {
  const AuthInputField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.placeholder,
    this.errorText,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final String? errorText;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthInputField> createState() => _AuthInputFieldState();
}

class _AuthInputFieldState extends State<AuthInputField> {
  FocusNode? _internalFocusNode;
  bool _isFocused = false;
  bool _obscureText = true;
  bool _capsLockOn = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
    _focusNode.addListener(_handleFocusChange);
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void didUpdateWidget(covariant AuthInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  void _handleFocusChange() {
    if (!mounted) return;
    setState(() {
      _isFocused = _focusNode.hasFocus;
      if (_isFocused && widget.isPassword) {
        _capsLockOn = HardwareKeyboard.instance.lockModesEnabled
            .contains(KeyboardLockMode.capsLock);
      } else if (!_isFocused) {
        _capsLockOn = false;
      }
    });
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!widget.isPassword || !_isFocused || !mounted) return false;
    final nextCaps = HardwareKeyboard.instance.lockModesEnabled
        .contains(KeyboardLockMode.capsLock);
    if (nextCaps != _capsLockOn) {
      setState(() => _capsLockOn = nextCaps);
    }
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AuthFeedbackPalette.of(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final Color boxColor;
    final Color borderColor;
    final List<BoxShadow> boxShadows;

    if (hasError) {
      boxColor = Color.alphaBlend(
        palette.danger.withValues(alpha: 0.06),
        palette.surface,
      );
      borderColor = palette.danger;
      boxShadows = const [];
    } else if (_isFocused) {
      boxColor = palette.surface;
      borderColor = palette.accent;
      boxShadows = [
        BoxShadow(
          color: palette.accentSoft,
          spreadRadius: 4,
          blurRadius: 0,
        ),
      ];
    } else {
      boxColor = palette.surface2;
      borderColor = Colors.transparent;
      boxShadows = const [];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.ink2,
                ),
              ),
            ),
            if (widget.isPassword)
              AnimatedOpacity(
                opacity: _capsLockOn ? 1.0 : 0.0,
                duration: AuthFeedbackMotion.resolve(
                  context,
                  AuthFeedbackMotion.capsDuration,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _capsLockOn ? AppStrings.capsLockOn : '',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: palette.warn,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: AuthFeedbackMotion.resolve(
            context,
            AuthFeedbackMotion.fieldFocusDuration,
          ),
          height: 52,
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: boxShadows,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  textField: true,
                  label: widget.label,
                  hint: widget.placeholder,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.isPassword && _obscureText,
                    enableSuggestions: !widget.isPassword,
                    autocorrect: !widget.isPassword,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    autofillHints: widget.autofillHints,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: palette.accent,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: palette.ink,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      hintText: widget.placeholder,
                      hintStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: palette.ink3,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.isPassword)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _BlinkingEyeButton(
                    isVisible: !_obscureText,
                    palette: palette,
                    onPressed: widget.enabled
                        ? () {
                            setState(() => _obscureText = !_obscureText);
                          }
                        : null,
                  ),
                ),
            ],
          ),
        ),
        if (AuthFeedbackMotion.isReduced(context))
          if (hasError)
            Padding(
              padding: const EdgeInsets.only(top: 7, left: 2),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  widget.errorText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.danger,
                  ),
                ),
              ),
            )
          else
            const SizedBox.shrink()
        else
          AnimatedSize(
            duration: AuthFeedbackMotion.errorRevealDuration,
            curve: AuthFeedbackMotion.uxEase,
            alignment: Alignment.topLeft,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 7, left: 2),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        widget.errorText!,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: palette.danger,
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
      ],
    );
  }
}

/// Port of `.u062-eye`: lid blinks open (`scaleY: 0.5 -> 1.0`, `uxSpring`) and
/// diagonal slash draws/retracts (`uxEase`).
class _BlinkingEyeButton extends StatefulWidget {
  const _BlinkingEyeButton({
    required this.isVisible,
    required this.palette,
    required this.onPressed,
  });

  final bool isVisible;
  final AuthFeedbackPalette palette;
  final VoidCallback? onPressed;

  @override
  State<_BlinkingEyeButton> createState() => _BlinkingEyeButtonState();
}

class _BlinkingEyeButtonState extends State<_BlinkingEyeButton>
    with TickerProviderStateMixin {
  late final AnimationController _lidController;
  late final AnimationController _slashController;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _lidController = AnimationController(
      vsync: this,
      duration: AuthFeedbackMotion.eyeDuration,
      value: widget.isVisible ? 1.0 : 0.0,
    );
    _slashController = AnimationController(
      vsync: this,
      duration: AuthFeedbackMotion.eyeDuration,
      value: widget.isVisible ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant _BlinkingEyeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isVisible != widget.isVisible) {
      final reduced = AuthFeedbackMotion.isReduced(context);
      final target = widget.isVisible ? 1.0 : 0.0;
      if (reduced) {
        _lidController.value = target;
        _slashController.value = target;
      } else if (widget.isVisible) {
        _lidController.forward();
        _slashController.forward();
      } else {
        _lidController.reverse();
        _slashController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _lidController.dispose();
    _slashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label =
        widget.isVisible ? AppStrings.hidePassword : AppStrings.showPassword;
    final iconColor = _hovered ? widget.palette.ink : widget.palette.ink3;

    return Semantics(
      button: true,
      toggled: widget.isVisible,
      label: label,
      child: Tooltip(
        message: label,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: SizedBox(
            width: 44,
            height: 44,
            child: InkWell(
              onTap: widget.onPressed,
              borderRadius: BorderRadius.circular(12),
              focusColor: widget.palette.accentSoft,
              hoverColor: Colors.transparent,
              child: Center(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _lidController,
                    _slashController,
                  ]),
                  builder: (context, _) {
                    final lidProgress = AuthFeedbackMotion.uxSpring
                        .transform(_lidController.value);
                    final slashProgress = AuthFeedbackMotion.uxEase
                        .transform(_slashController.value);
                    return CustomPaint(
                      size: const Size.square(22),
                      painter: _BlinkingEyePainter(
                        color: iconColor,
                        lidScaleY: 0.5 + (0.5 * lidProgress),
                        slashRetract: slashProgress,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlinkingEyePainter extends CustomPainter {
  _BlinkingEyePainter({
    required this.color,
    required this.lidScaleY,
    required this.slashRetract,
  });

  final Color color;
  final double lidScaleY;
  final double slashRetract;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Eye outline + pupil with scaleY centered at (12, 12).
    canvas.save();
    canvas.translate(12 * sx, 12 * sy);
    canvas.scale(1.0, lidScaleY.clamp(0.1, 1.3));
    canvas.translate(-12 * sx, -12 * sy);

    final eyePath = Path()
      ..moveTo(2.5 * sx, 12 * sy)
      ..cubicTo(
        6 * sx,
        5.5 * sy,
        12 * sx,
        5.5 * sy,
        12 * sx,
        5.5 * sy,
      )
      ..cubicTo(
        18 * sx,
        5.5 * sy,
        21.5 * sx,
        12 * sy,
        21.5 * sx,
        12 * sy,
      )
      ..cubicTo(
        18 * sx,
        18.5 * sy,
        12 * sx,
        18.5 * sy,
        12 * sx,
        18.5 * sy,
      )
      ..cubicTo(
        6 * sx,
        18.5 * sy,
        2.5 * sx,
        12 * sy,
        2.5 * sx,
        12 * sy,
      )
      ..close();

    canvas.drawPath(eyePath, paint);
    canvas.drawCircle(Offset(12 * sx, 12 * sy), 3 * sx, paint);
    canvas.restore();

    // Diagonal slash retracts from (4,4)->(20,20) when password is visible.
    final visibleFraction = (1.0 - slashRetract).clamp(0.0, 1.0);
    if (visibleFraction > 0.01) {
      final slashPath = Path()
        ..moveTo(4 * sx, 4 * sy)
        ..lineTo(20 * sx, 20 * sy);
      final metric = slashPath.computeMetrics().first;
      final drawn = metric.extractPath(0, metric.length * visibleFraction);
      canvas.drawPath(drawn, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlinkingEyePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.lidScaleY != lidScaleY ||
      oldDelegate.slashRetract != slashRetract;
}
