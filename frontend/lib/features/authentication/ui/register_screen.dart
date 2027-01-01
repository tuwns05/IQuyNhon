import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../constants/domain_enums.dart';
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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _fullNameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _shakeController = AuthCardShakeController();

  String? _selectedWard;
  AuthButtonState _buttonState = AuthButtonState.idle;
  bool _isRegistered = false;
  AuthUser? _pendingUser;

  String? _fullNameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  Timer? _transitionTimer;

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_buttonState != AuthButtonState.idle || _isRegistered) return;
    context.hideKeyboard();

    final fullNameErr = notEmptyNameValidator(_fullNameController.text);
    final rawPhone = _phoneController.text.trim();
    final rawEmail = _emailController.text.trim();
    var phoneErr = optionalPhoneValidator(rawPhone);
    final emailErr = optionalEmailValidator(rawEmail);

    if (rawPhone.isEmpty && rawEmail.isEmpty) {
      phoneErr = AppStrings.validatorRequirePhoneOrEmail;
    }

    final passwordErr = passwordValidator(_passwordController.text);
    final confirmErr = confirmPasswordValidator(
      _passwordController.text,
      _confirmPasswordController.text,
    );

    if (fullNameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        passwordErr != null ||
        confirmErr != null) {
      setState(() {
        _fullNameError = fullNameErr;
        _phoneError = phoneErr;
        _emailError = emailErr;
        _passwordError = passwordErr;
        _confirmError = confirmErr;
      });
      _shakeController.shake();
      return;
    }

    setState(() {
      _fullNameError = null;
      _phoneError = null;
      _emailError = null;
      _passwordError = null;
      _confirmError = null;
      _buttonState = AuthButtonState.busy;
    });

    final user = await ref
        .read(authViewModelProvider.notifier)
        .registerAndDeferCommit(
          fullName: _fullNameController.text,
          phone: rawPhone.isEmpty ? null : rawPhone,
          email: rawEmail.isEmpty ? null : rawEmail,
          password: _passwordController.text,
          homeWard: _selectedWard,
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
        setState(() => _isRegistered = true);
      } else {
        _transitionTimer = Timer(holdDuration, () {
          if (mounted) {
            setState(() => _isRegistered = true);
          }
        });
      }
      return;
    }

    final message = ref.read(authStateProvider).errorMessage ??
        AppStrings.unexpectedErrorOccurred;
    setState(() {
      _buttonState = AuthButtonState.idle;
      _confirmError = message;
    });
    _shakeController.shake();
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
    context.go(Routes.login);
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
                      isSignedIn: _isRegistered,
                      maxWidth: 400,
                      minHeight: 580,
                      welcomeTitlePrefix: AppStrings.registerWelcomeTitle,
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
                          const SizedBox(height: 16),
                          Text(
                            AppStrings.register,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.9,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.registerSubtitle,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.ink3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppStrings.citizenDefaultRoleNote,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(height: 18),
                          AuthInputField(
                            label: AppStrings.fullNameLabel,
                            placeholder: AppStrings.fullNameHint,
                            controller: _fullNameController,
                            focusNode: _fullNameFocus,
                            errorText: _fullNameError,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_fullNameError != null) {
                                setState(() => _fullNameError = null);
                              }
                            },
                            onSubmitted: (_) => _phoneFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          AuthInputField(
                            label: AppStrings.phoneOptionalLabel,
                            placeholder: AppStrings.phoneHint,
                            controller: _phoneController,
                            focusNode: _phoneFocus,
                            errorText: _phoneError,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_phoneError != null) {
                                setState(() => _phoneError = null);
                              }
                            },
                            onSubmitted: (_) => _emailFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          AuthInputField(
                            label: AppStrings.emailOptionalLabel,
                            placeholder: AppStrings.emailHint,
                            controller: _emailController,
                            focusNode: _emailFocus,
                            errorText: _emailError,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_emailError != null) {
                                setState(() => _emailError = null);
                              }
                            },
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.homeWardLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: palette.ink2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: palette.surface2,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedWard,
                                isExpanded: true,
                                dropdownColor: palette.surface,
                                hint: Text(
                                  AppStrings.homeWardPlaceholder,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: palette.ink3,
                                  ),
                                ),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: palette.ink,
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: null,
                                    child: Text(AppStrings.homeWardPlaceholder),
                                  ),
                                  ...kQuyNhonWards.map(
                                    (ward) => DropdownMenuItem<String>(
                                      value: ward,
                                      child: Text(ward),
                                    ),
                                  ),
                                ],
                                onChanged: isBusy
                                    ? null
                                    : (value) {
                                        setState(() => _selectedWard = value);
                                      },
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          AuthInputField(
                            label: AppStrings.passwordLabel,
                            placeholder: AppStrings.passwordHint,
                            controller: _passwordController,
                            focusNode: _passwordFocus,
                            errorText: _passwordError,
                            isPassword: true,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newPassword],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_passwordError != null) {
                                setState(() => _passwordError = null);
                              }
                            },
                            onSubmitted: (_) => _confirmFocus.requestFocus(),
                          ),
                          const SizedBox(height: 12),
                          AuthInputField(
                            label: AppStrings.confirmPasswordLabel,
                            placeholder: AppStrings.confirmPasswordHint,
                            controller: _confirmPasswordController,
                            focusNode: _confirmFocus,
                            errorText: _confirmError,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            enabled: !isBusy,
                            onChanged: (_) {
                              if (_confirmError != null) {
                                setState(() => _confirmError = null);
                              }
                            },
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 22),
                          AuthMorphButton(
                            label: AppStrings.register,
                            busyLabel: AppStrings.registerChecking,
                            successLabel: AppStrings.registerWelcomeTitle,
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
                          AppStrings.alreadyHaveAccount,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: palette.ink2,
                          ),
                        ),
                        TextButton(
                          onPressed: isBusy || _isRegistered
                              ? null
                              : () => context.go(Routes.login),
                          style: TextButton.styleFrom(
                            foregroundColor: palette.accent,
                            textStyle: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text(AppStrings.signIn),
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
