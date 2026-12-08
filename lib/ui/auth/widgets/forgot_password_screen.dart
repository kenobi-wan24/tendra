import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/validation/validators.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/auth/view_models/forgot_password_view_model.dart';
import 'package:tendra/ui/auth/widgets/auth_page.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Forgot password (Figma AUTH-06) and, once the link is sent, "Check your
/// email" (Figma AUTH-07). Both are states of this one screen.
///
/// The new password is chosen on Firebase's own web page, not in the app.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  /// Email already typed on Sign in, so the student doesn't retype it.
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(
    text: widget.initialEmail ?? '',
  );
  var _validateWhileTyping = false;

  /// The address the link was sent to. Null until it has been sent.
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _validateWhileTyping = true);
      return;
    }
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final sent = await ref
        .read(forgotPasswordViewModelProvider.notifier)
        .sendResetLink(email);
    if (sent && mounted) setState(() => _sentTo = email);
  }

  void _useDifferentEmail() {
    setState(() {
      _emailController.clear();
      _validateWhileTyping = false;
      _sentTo = null;
    });
  }

  void _back() => context.canPop() ? context.pop() : context.go(Routes.signIn);

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo != null) {
      return AuthPage(
        title: 'Check your',
        titleAccent: 'email',
        subtitle: 'Open the link to choose a new password, then sign in again.',
        onBack: _back,
        children: [
          _SentNotice(email: sentTo),
          const SizedBox(height: TendraSpace.s24),
          TendraPrimaryButton(label: 'Back to sign in', onPressed: _back),
          const SizedBox(height: TendraSpace.s8),
          Center(
            child: TendraQuietButton(
              label: 'Use a different email',
              onPressed: _useDifferentEmail,
            ),
          ),
        ],
      );
    }

    final status = ref.watch(forgotPasswordViewModelProvider);
    final viewModel = ref.read(forgotPasswordViewModelProvider.notifier);

    return Form(
      key: _formKey,
      autovalidateMode: _validateWhileTyping
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: AuthPage(
        title: 'Reset your',
        titleAccent: 'password',
        subtitle:
            'Enter the email you signed up with. We\'ll send you a link to '
            'choose a new password.',
        onBack: _back,
        children: [
          LabeledField(
            label: 'Email address',
            child: TextFormField(
              controller: _emailController,
              enabled: !status.isSubmitting,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                hintText: 'maya@example.com',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: Validators.email,
              onChanged: (_) => viewModel.clearError(),
              onFieldSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(height: TendraSpace.s8),
          if (status.errorMessage != null)
            FormErrorMessage(message: status.errorMessage!),
          TendraPrimaryButton(
            label: 'Send reset link',
            loadingLabel: 'Sending',
            isLoading: status.isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Confirmation shown after sending: a mail icon plus a sentence, never
/// colour alone. The wording is the same whether or not an account exists.
class _SentNotice extends StatelessWidget {
  const _SentNotice({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(TendraSpace.s16),
      decoration: BoxDecoration(
        color: TendraColors.mint,
        borderRadius: BorderRadius.circular(TendraRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mail_outline, color: TendraColors.forest),
          const SizedBox(width: TendraSpace.s12),
          Expanded(
            child: Text(
              'If an account uses $email, a reset link is on its way. It '
              'can take a few minutes; check your spam folder too.',
              style: TendraText.bodyS,
            ),
          ),
        ],
      ),
    );
  }
}
