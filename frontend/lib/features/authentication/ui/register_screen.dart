import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_strings.dart';
import '../../../extensions/build_context_extension.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/validator.dart';
import '../../common/ui/widgets/common_text_form_field.dart';
import '../../common/ui/widgets/primary_button.dart';
import 'view_model/authentication_view_model.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    context.hideKeyboard();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    if (phone.isEmpty && email.isEmpty) {
      context.showErrorSnackBar(AppStrings.validatorRequirePhoneOrEmail);
      return;
    }

    final success = await ref.read(authViewModelProvider.notifier).register(
          fullName: _fullNameController.text,
          phone: phone.isEmpty ? null : phone,
          email: email.isEmpty ? null : email,
          password: _passwordController.text,
        );

    if (!mounted) return;
    if (!success) {
      final message = ref.read(authStateProvider).errorMessage ??
          AppStrings.unexpectedErrorOccurred;
      context.showErrorSnackBar(message);
      return;
    }

    if (!ref.read(authStateProvider).isAuthenticated) {
      context.showSuccessSnackBar(AppStrings.registerSuccess);
      context.go(Routes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authViewModelProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.register, style: AppTheme.title20),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.registerSubtitle,
                  style: AppTheme.body14.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.citizenDefaultRoleNote,
                  style: AppTheme.label12.copyWith(
                    color: AppColors.blueberry100,
                  ),
                ),
                const SizedBox(height: 24),
                CommonTextFormField(
                  label: AppStrings.fullNameLabel,
                  controller: _fullNameController,
                  validator: notEmptyNameValidator,
                ),
                const SizedBox(height: 16),
                CommonTextFormField(
                  label: AppStrings.phoneLabel,
                  controller: _phoneController,
                  validator: notEmptyPhoneValidator,
                ),
                const SizedBox(height: 16),
                CommonTextFormField(
                  label: AppStrings.emailOptionalLabel,
                  controller: _emailController,
                  validator: optionalEmailValidator,
                ),
                const SizedBox(height: 16),
                CommonTextFormField(
                  label: AppStrings.passwordLabel,
                  controller: _passwordController,
                  validator: passwordValidator,
                  isPassword: true,
                ),
                const SizedBox(height: 16),
                CommonTextFormField(
                  label: AppStrings.confirmPasswordLabel,
                  controller: _confirmPasswordController,
                  validator: (value) => confirmPasswordValidator(
                    _passwordController.text,
                    value,
                  ),
                  isPassword: true,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: isLoading ? 'Đang đăng ký...' : AppStrings.register,
                  isEnable: !isLoading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppStrings.alreadyHaveAccount,
                      style: AppTheme.body14,
                    ),
                    TextButton(
                      onPressed: isLoading ? null : () => context.go(Routes.login),
                      child: Text(
                        AppStrings.signIn,
                        style: AppTheme.title14.copyWith(
                          color: AppColors.blueberry100,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
