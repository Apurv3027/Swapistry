import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_social_section.dart';
import '../widgets/auth_text_field.dart';

class ForgotPasswordView extends GetView<AuthController> {
  ForgotPasswordView({super.key});

  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      headerSubtitle: 'Welcome',
      headerTitle: 'Forgot password',
      cardSubtitle: 'Enter your email to reset your password',
      footer: AuthFooterPrompt(
        prompt: 'Remember your password? ',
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
              controller: _emailController,
              label: 'Email',
              hint: 'michaelpick@gmail.com',
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || !GetUtils.isEmail(value.trim())) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Obx(
              () => AuthPrimaryButton(
                label: 'Send reset link',
                isLoading: controller.isLoading.value,
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    controller.forgotPassword(_emailController.text);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
