import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/auth/view_models/sign_in_view_model.dart';
import 'package:tendra/ui/auth/widgets/auth_page.dart';
import 'package:tendra/ui/auth/widgets/google_sign_in_button.dart';
import 'package:tendra/ui/auth/widgets/password_field.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/utils/feature_flags.dart';

/// Sign in screen (Figma AUTH-04, with its error state AUTH-05 and its
/// "signing in" state AUTH-10).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  /// Field errors first appear when "Sign in" is pressed. After that they
  /// update while the student types.
  var _validateWhileTyping = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
        .read(signInViewModelProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    // On success the router opens Home automatically.
  }

  void _focusFirstInvalidField() {
    if (Validators.email(_emailController.text) != null) {
      _emailFocus.requestFocus();
    } else {
      _passwordFocus.requestFocus();
    }
  }

  void _back() => context.canPop() ? context.pop() : context.go(Routes.welcome);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInViewModelProvider);
    final viewModel = ref.read(signInViewModelProvider.notifier);
    final showGoogle = ref.watch(googleSignInEnabledProvider);

    return Form(
      key: _formKey,
      autovalidateMode: _validateWhileTyping
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: AuthPage(
        title: 'Welcome',
        titleAccent: 'back',
        subtitle: 'Pick up your study plan where you left it.',
        onBack: _back,
        footer: AuthFooterLink(
          question: 'New to Tendra?',
          linkLabel: 'Create an account',
          onPressed: state.isBusy
              ? null
              : () => context.pushReplacement(Routes.signUp),
        ),
        children: [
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
            // The "Forgot password?" link sits close under this field.
            bottomGap: TendraSpace.s4,
            child: PasswordField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              enabled: !state.isBusy,
              validator: Validators.password,
              onChanged: (_) => viewModel.clearError(),
              onSubmitted: (_) => _submit(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: state.isBusy
                  ? null
                  : () => context.push(
                      Routes.forgotPassword,
                      // Passed in memory, never in the address, so the
                      // email is not kept in navigation history.
                      extra: _emailController.text.trim(),
                    ),
              style: TextButton.styleFrom(
                foregroundColor: TendraColors.forest,
                minimumSize: const Size(
                  TendraSize.minTouch,
                  TendraSize.minTouch,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                textStyle: TendraText.label,
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          const SizedBox(height: TendraSpace.s8),
          if (state.errorMessage != null)
            FormErrorMessage(message: state.errorMessage!),
          TendraPrimaryButton(
            label: 'Sign in',
            icon: Icons.arrow_forward,
            loadingLabel: 'Signing in',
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
              onPressed: state.isBusy ? null : viewModel.signInWithGoogle,
            ),
          ],
        ],
      ),
    );
  }
}
