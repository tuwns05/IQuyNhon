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

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    context.hideKeyboard();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(authViewModelProvider.notifier).login(
          identifier: _identifierController.text,
          password: _passwordController.text,
        );

    if (!mounted) return;
    if (!success) {
      final message = ref.read(authStateProvider).errorMessage ??
          AppStrings.unexpectedErrorOccurred;
      context.showErrorSnackBar(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authViewModelProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.location_city_rounded,
                    size: 64,
                    color: AppColors.blueberry100,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.appTitle,
                    style: AppTheme.title24,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.signInSubtitle,
                    style: AppTheme.body14.copyWith(
                      color: context.secondaryTextColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  CommonTextFormField(
                    label: AppStrings.identifierLabel,
                    controller: _identifierController,
                    validator: notEmptyEmailOrPhoneValidator,
                  ),
                  const SizedBox(height: 16),
                  CommonTextFormField(
                    label: AppStrings.passwordLabel,
                    controller: _passwordController,
                    validator: passwordValidator,
                    isPassword: true,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: isLoading ? 'Đang đăng nhập...' : AppStrings.signIn,
                    isEnable: !isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        AppStrings.noAccountYet,
                        style: AppTheme.body14,
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.push(Routes.register),
                        child: Text(
                          AppStrings.register,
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
      ),
    );
  }
}
