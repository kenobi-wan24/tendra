import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/auth/view_models/sign_up_view_model.dart';
import 'package:tendra/ui/auth/widgets/auth_page.dart';
import 'package:tendra/ui/auth/widgets/google_sign_in_button.dart';
import 'package:tendra/ui/auth/widgets/password_field.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/utils/feature_flags.dart';

/// Sign up screen (Figma AUTH-08, with its validation state AUTH-09).
///
/// The Figma "School level" field is left out: its values are still an open
/// decision (O-5), and it is information only.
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
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  /// Field errors first appear when "Create account" is pressed. After that
  /// they update while the student types.
  var _validateWhileTyping = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _validateWhileTyping = true);
      _focusFirstInvalidField();
      return;
    }
    FocusScope.of(context).unfocus();
    await ref
        .read(signUpViewModelProvider.notifier)
        .signUp(
          fullName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
    // On success the router opens Home automatically.
  }

  void _focusFirstInvalidField() {
    if (Validators.fullName(_nameController.text) != null) {
      _nameFocus.requestFocus();
    } else if (Validators.email(_emailController.text) != null) {
      _emailFocus.requestFocus();
    } else {
      _passwordFocus.requestFocus();
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go(Routes.welcome);

  void _openSignIn() => context.pushReplacement(Routes.signIn);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signUpViewModelProvider);
    final viewModel = ref.read(signUpViewModelProvider.notifier);
    final showGoogle = ref.watch(googleSignInEnabledProvider);

    return Form(
      key: _formKey,
      autovalidateMode: _validateWhileTyping
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: AuthPage(
        title: 'Create your',
        titleAccent: 'account',
        subtitle: 'Start with a few details. You can change them later.',
        onBack: _back,
        footer: AuthFooterLink(
          question: 'Already have an account?',
          linkLabel: 'Sign in',
          onPressed: state.isBusy ? null : _openSignIn,
        ),
        children: [
          LabeledField(
            label: 'Full name',
            child: TextFormField(
              controller: _nameController,
              focusNode: _nameFocus,
              enabled: !state.isBusy,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                hintText: 'Maya Chen',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: Validators.fullName,
              onChanged: (_) => viewModel.clearError(),
            ),
          ),
          LabeledField(
            label: 'Email address',
            child: TextFormField(
              controller: _emailController,
              focusNode: _emailFocus,
              enabled: !state.isBusy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'maya@example.com',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: Validators.email,
              onChanged: (_) => viewModel.clearError(),
            ),
          ),
          LabeledField(
            label: 'Password',
            child: PasswordField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              enabled: !state.isBusy,
              isNewPassword: true,
              validator: Validators.newPassword,
              helperText:
                  'At least ${Validators.minPasswordLength} characters.',
              onChanged: (_) => viewModel.clearError(),
              onSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(height: TendraSpace.s8),
          if (state.errorMessage != null)
            FormErrorMessage(
              message: state.errorMessage!,
              // "This email already has an account" offers the way out.
              actionLabel: state.emailAlreadyInUse ? 'Sign in' : null,
              onAction: state.emailAlreadyInUse ? _openSignIn : null,
            ),
          TendraPrimaryButton(
            label: 'Create account',
            icon: Icons.arrow_forward,
            loadingLabel: 'Creating account',
            isLoading: state.isSubmitting,
            // Null while Google's chooser is open, which fades the button.
            onPressed: state.isGoogleSubmitting ? null : _submit,
          ),
          if (showGoogle) ...[
            const SizedBox(height: TendraSpace.s24),
            const LabeledDivider(label: 'or continue with'),
            const SizedBox(height: TendraSpace.s24),
            GoogleSignInButton(
              isLoading: state.isGoogleSubmitting,
              onPressed: state.isBusy ? null : viewModel.signUpWithGoogle,
            ),
          ],
        ],
      ),
    );
  }
}
