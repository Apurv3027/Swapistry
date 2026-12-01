import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_social_section.dart';
import '../widgets/auth_styles.dart';
import '../widgets/auth_text_field.dart';

class LoginView extends GetView<AuthController> {
  LoginView({super.key});

  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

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
      headerTitle: 'Log in',
      cardSubtitle: 'Enter your existing account details',
      footer: AuthFooterPrompt(
        prompt: 'Need to create an account? ',
        actionText: 'Sign up',
        onTap: () => Get.toNamed(AppRoutes.register),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _emailController,
              label: 'Email',
              hint: 'michaelpick@gmail.com',
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 22),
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
                  return null;
                },
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Get.toNamed(AppRoutes.forgotPassword),
                style: TextButton.styleFrom(
                  foregroundColor: AuthColors.subtitleGrey,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Obx(
              () => AuthPrimaryButton(
                label: 'Log in',
                isLoading: controller.isLoading.value,
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    controller.login(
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
                googleLabel: 'Continue with Google',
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
