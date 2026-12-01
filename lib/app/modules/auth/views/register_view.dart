import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_social_section.dart';
import '../widgets/auth_text_field.dart';

class RegisterView extends GetView<AuthController> {
  RegisterView({super.key});

  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required';
    }

    if (value.trim().length < 2) {
      return 'Enter a valid full name';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }

    if (!GetUtils.isEmail(value.trim())) {
      return 'Enter a valid email address';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      headerSubtitle: 'Welcome',
      headerTitle: 'Sign up',
      cardSubtitle: 'Enter your details to create account',
      footer: AuthFooterPrompt(
        prompt: 'Already have an account? ',
        actionText: 'Log in',
        onTap: () {
          if (Get.previousRoute == AppRoutes.login) {
            Get.back();
          } else {
            Get.offNamed(AppRoutes.login);
          }
        },
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _fullNameController,
              label: 'Full name',
              hint: 'Michael Pick',
              keyboardType: TextInputType.name,
              validator: _validateFullName,
            ),
            const SizedBox(height: 16),
            AuthTextField(
              controller: _emailController,
              label: 'Email',
              hint: 'michaelpick@gmail.com',
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            Obx(
              () => AuthTextField(
                controller: _passwordController,
                label: 'Password',
                hint: 'Enter password',
                obscureText: !controller.isPasswordVisible.value,
                suffixIcon: PasswordVisibilityIcon(
                  isVisible: controller.isPasswordVisible.value,
                  onTap: controller.togglePasswordVisibility,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Password is required';
                  }

                  if (value.length < 8) {
                    return 'Password must be at least 8 characters';
                  }

                  return null;
                },
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => AuthTextField(
                controller: _confirmPasswordController,
                label: 'Confirm password',
                hint: 'Enter password',
                obscureText: !controller.isConfirmPasswordVisible.value,
                suffixIcon: PasswordVisibilityIcon(
                  isVisible: controller.isConfirmPasswordVisible.value,
                  onTap: controller.toggleConfirmPasswordVisibility,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }

                  if (value != _passwordController.text) {
                    return 'Passwords do not match';
                  }

                  return null;
                },
              ),
            ),
            const SizedBox(height: 26),
            Obx(
              () => AuthPrimaryButton(
                label: 'Sign up',
                isLoading: controller.isLoading.value,
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    controller.register(
                      fullName: _fullNameController.text,
                      email: _emailController.text,
                      password: _passwordController.text,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 22),
            Obx(
              () => AuthSocialSection(
                googleLabel: 'Sign up with Google',
                onGooglePressed: controller.isLoading.value
                    ? null
                    : controller.loginWithGoogle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
