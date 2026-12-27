import '../constants/app_strings.dart';

String? notEmptyNameValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return AppStrings.validatorRequiredField;
  }
  if (value.trim().length < 2) {
    return 'Họ và tên phải có ít nhất 2 ký tự';
  }
  return null;
}

String? notEmptyEmailOrPhoneValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (!isValidEmailOrPhone(value.trim())) {
    return AppStrings.validatorInvalidEmailOrPhone;
  }

  return null;
}

bool isValidEmailOrPhone(String value) {
  return isValidEmail(value) || isValidPhone(value);
}

String? notEmptyEmailValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (!isValidEmail(value.trim())) {
    return AppStrings.validatorInvalidEmail;
  }

  return null;
}

String? optionalEmailValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }

  if (!isValidEmail(value.trim())) {
    return AppStrings.validatorInvalidEmail;
  }

  return null;
}

bool isValidEmail(String email) {
  final regExp =
      RegExp(r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(\.[a-zA-Z]+)+$");
  return regExp.hasMatch(email);
}

String? notEmptyPhoneValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (!isValidPhone(value.trim())) {
    return AppStrings.validatorInvalidPhone;
  }

  return null;
}

String? optionalPhoneValidator(String? value) {
  if (value == null || value.trim().isEmpty) {
    return null;
  }

  if (!isValidPhone(value.trim())) {
    return AppStrings.validatorInvalidPhone;
  }

  return null;
}

bool isValidPhone(String phone) {
  final compact = phone.replaceAll(RegExp(r'[\s\-().]'), '');
  final normalized = compact.startsWith('+84')
      ? '0${compact.substring(3)}'
      : (compact.startsWith('84') && compact.length >= 11
          ? '0${compact.substring(2)}'
          : compact);
  final regExp = RegExp(r'^0[0-9]{9}$');
  return regExp.hasMatch(normalized);
}

/// Used on Login so any non-empty wrong password hits the backend and triggers
/// the #062 shake + tries-left feedback.
String? loginPasswordValidator(String? value) {
  if (value == null || value.isEmpty) {
    return AppStrings.validatorRequiredField;
  }
  return null;
}

/// Matches NestJS RegisterDto min length of 8 characters.
String? passwordValidator(String? value) {
  if (value == null || value.isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (value.length < 8) {
    return AppStrings.validatorPasswordMinLength;
  }

  return null;
}

String? confirmPasswordValidator(String? password, String? confirmPassword) {
  if (confirmPassword == null || confirmPassword.isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (password != confirmPassword) {
    return AppStrings.validatorPasswordNotMatch;
  }

  return null;
}
