import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/auth/view_models/sign_up_view_model.dart';
import 'package:tendra/ui/auth/widgets/password_field.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Sign Up screen (Figma S05).
///
/// The Figma "School level" field is left out for now: it is not in the
/// approved requirements (CLAUDE.md, decision H8).
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(signUpViewModelProvider.notifier)
        .signUp(
          fullName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
    // On success the router opens Home automatically.
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(signUpViewModelProvider);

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
              const Text('Create your account', style: TendraText.display),
              const SizedBox(height: 8),
              Text(
                'Start with a few details. You can adjust these later.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              LabeledField(
                label: 'Full name',
                child: TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: const InputDecoration(hintText: 'Maya Chen'),
                  validator: Validators.fullName,
                ),
              ),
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
                  validator: Validators.newPassword,
                  helperText: 'At least 6 characters.',
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(height: 8),
              if (status.errorMessage != null)
                FormErrorMessage(message: status.errorMessage!),
              TendraPrimaryButton(
                label: 'Create account',
                onPressed: _submit,
                isLoading: status.isSubmitting,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: status.isSubmitting
                      ? null
                      : () => context.pushReplacement(Routes.signIn),
                  child: const Text.rich(
                    TextSpan(
                      text: 'Already have an account? ',
                      style: TextStyle(color: TendraColors.muted),
                      children: [
                        TextSpan(
                          text: 'Sign in',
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
