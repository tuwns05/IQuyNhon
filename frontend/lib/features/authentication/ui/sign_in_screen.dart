import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../utils/validator.dart';
import '../../common/ui/providers/app_theme_mode_provider.dart';
import '../model/auth_user.dart';
import 'view_model/authentication_view_model.dart';
import 'widgets/auth_feedback_card.dart';
import 'widgets/auth_feedback_theme.dart';
import 'widgets/auth_input_field.dart';
import 'widgets/auth_morph_button.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _identifierFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _shakeController = AuthCardShakeController();

  AuthButtonState _buttonState = AuthButtonState.idle;
  bool _isSignedIn = false;
  AuthUser? _pendingUser;
  String? _identifierError;
  String? _passwordError;
  int _attemptsLeft = 3;
  Timer? _transitionTimer;

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _identifierController.dispose();
    _passwordController.dispose();
    _identifierFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_buttonState != AuthButtonState.idle || _isSignedIn) return;
    context.hideKeyboard();

    final identifierErr =
        notEmptyEmailOrPhoneValidator(_identifierController.text);
    final passwordErr = loginPasswordValidator(_passwordController.text);

    if (identifierErr != null || passwordErr != null) {
      setState(() {
        _identifierError = identifierErr;
        _passwordError = passwordErr;
      });
      _shakeController.shake();
      if (identifierErr != null) {
        _identifierFocus.requestFocus();
      } else {
        _passwordFocus.requestFocus();
      }
      return;
    }

    setState(() {
      _identifierError = null;
      _passwordError = null;
      _buttonState = AuthButtonState.busy;
    });

    final user = await ref
        .read(authViewModelProvider.notifier)
        .authenticateAndDeferCommit(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;

    if (user != null) {
      setState(() {
        _pendingUser = user;
        _buttonState = AuthButtonState.ok;
      });

      final holdDuration = AuthFeedbackMotion.resolve(
        context,
        AuthFeedbackMotion.successHoldDuration,
      );
      _transitionTimer?.cancel();
      if (holdDuration == Duration.zero) {
        setState(() => _isSignedIn = true);
      } else {
        _transitionTimer = Timer(holdDuration, () {
          if (mounted) {
            setState(() => _isSignedIn = true);
          }
        });
      }
      return;
    }

    final rawError = ref.read(authStateProvider).errorMessage ??
        AppStrings.unexpectedErrorOccurred;
    final nextAttempts = (_attemptsLeft - 1).clamp(0, 3);
    final formattedError = nextAttempts > 0
        ? '$rawError · ${AppStrings.triesLeftPrefix} $nextAttempts ${AppStrings.triesLeftSuffix}'
        : AppStrings.triesExhausted;

    setState(() {
      _buttonState = AuthButtonState.idle;
      _attemptsLeft = nextAttempts;
      _passwordError = formattedError;
    });

    _shakeController.shake();
    _passwordFocus.requestFocus();
    _passwordController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _passwordController.text.length,
    );
  }

  void _continueToApp() {
    _transitionTimer?.cancel();
    final user = _pendingUser;
    if (user == null) return;
    ref.read(authViewModelProvider.notifier).commitAuthenticatedUser(user);
  }

  Future<void> _useAnotherAccount() async {
    _transitionTimer?.cancel();
    await ref.read(authViewModelProvider.notifier).logout();
    if (!mounted) return;
    setState(() {
      _isSignedIn = false;
      _pendingUser = null;
      _buttonState = AuthButtonState.idle;
      _attemptsLeft = 3;
      _passwordError = null;
      _passwordController.clear();
    });
    _passwordFocus.requestFocus();
  }

  void _toggleTheme() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    ref
        .read(appThemeModeProvider.notifier)
        .updateMode(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AuthFeedbackPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBusy = _buttonState != AuthButtonState.idle;

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AuthFeedbackCard(
                      shakeController: _shakeController,
                      isSignedIn: _isSignedIn,
                      welcomeName:
                          _pendingUser?.fullName ?? AppStrings.defaultUserName,
                      welcomeSubtitle: _pendingUser == null
                          ? ''
                          : '${_pendingUser!.role.label} · ${_pendingUser!.email ?? _pendingUser!.phone ?? ''}',
                      onContinue: _continueToApp,
                      onUseAnotherAccount: _useAnotherAccount,
                      formPane: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AuthBrandLogo(palette: palette),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            AppStrings.signInWelcomeHeading,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.9,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.signInSubtitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.ink3,
                            ),
                          ),
                          const SizedBox(height: 22),
                          AuthInputField(
                            label: AppStrings.identifierLabel,
                            placeholder: AppStrings.identifierHint,
                            controller: _identifierController,
                            focusNode: _identifierFocus,
                            errorText: _identifierError,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_identifierError != null) {
                                setState(() => _identifierError = null);
                              }
                            },
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          AuthInputField(
                            label: AppStrings.passwordLabel,
                            placeholder: AppStrings.passwordHint,
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            errorText: _passwordError,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_passwordError != null) {
                                setState(() => _passwordError = null);
                              }
                            },
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: isBusy
                                  ? null
                                  : () => context.showInfoSnackBar(
                                        AppStrings.forgotPasswordComingSoon,
                                      ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: palette.accent,
                                textStyle: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: const Text(AppStrings.forgotPassword),
                            ),
                          ),
                          const SizedBox(height: 24),
                          AuthMorphButton(
                            label: AppStrings.signIn,
                            busyLabel: AppStrings.signInChecking,
                            successLabel: AppStrings.signInSuccess,
                            state: _buttonState,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          AppStrings.noAccountYet,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: palette.ink2,
                          ),
                        ),
                        TextButton(
                          onPressed: isBusy || _isSignedIn
                              ? null
                              : () => context.push(Routes.register),
                          style: TextButton.styleFrom(
                            foregroundColor: palette.accent,
                            textStyle: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text(AppStrings.register),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: TextButton.icon(
                onPressed: () => context.go(Routes.publicHome),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: palette.ink2,
                ),
                label: Text(
                  'Trang chủ',
                  style: TextStyle(
                    color: palette.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                tooltip: AppStrings.toggleThemeTooltip,
                onPressed: _toggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: palette.ink2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
