import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/auth/view_models/sign_in_view_model.dart';
import 'package:tendra/ui/auth/widgets/password_field.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Sign In screen.
///
/// DESIGN-PENDING: the Figma prototype has no sign-in screen (Chapter 2,
/// Table 7, item 1). This screen extends the Sign Up layout (S05) with the
/// same header, labelled fields and pill button. Password recovery is not
/// built yet.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(signInViewModelProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    // On success the router opens Home automatically.
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(signInViewModelProvider);

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: CircleIconButton(
                  icon: Icons.chevron_left,
                  tooltip: 'Back',
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(Routes.welcome),
                ),
              ),
              const SizedBox(height: 24),
              const Text('Welcome back', style: TendraText.display),
              const SizedBox(height: 8),
              Text(
                'Sign in to continue growing your study plan.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              LabeledField(
                label: 'Email address',
                child: TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'maya@example.com',
                  ),
                  validator: Validators.email,
                ),
              ),
              LabeledField(
                label: 'Password',
                child: PasswordField(
                  controller: _passwordController,
                  validator: Validators.password,
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(height: 8),
              if (status.errorMessage != null)
                FormErrorMessage(message: status.errorMessage!),
              TendraPrimaryButton(
                label: 'Sign in',
                onPressed: _submit,
                isLoading: status.isSubmitting,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: status.isSubmitting
                      ? null
                      : () => context.pushReplacement(Routes.signUp),
                  child: const Text.rich(
                    TextSpan(
                      text: 'New to TENDRA? ',
                      style: TextStyle(color: TendraColors.muted),
                      children: [
                        TextSpan(
                          text: 'Create an account',
                          style: TextStyle(
                            color: TendraColors.forest,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
