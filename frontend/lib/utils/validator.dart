import '../constants/app_strings.dart';

String? notEmptyNameValidator(String? value) {
  return value == null || value.trim().isEmpty
      ? AppStrings.validatorRequiredField
      : null;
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

bool isValidPhone(String phone) {
  final regExp = RegExp(r'^0[0-9]{9}$');
  return regExp.hasMatch(phone);
}

String? passwordValidator(String? value) {
  if (value == null || value.isEmpty) {
    return AppStrings.validatorRequiredField;
  }

  if (value.length < 6) {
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
