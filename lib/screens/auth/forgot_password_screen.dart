// lib/screens/auth/forgot_password_screen.dart

import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _formKey   = GlobalKey<FormState>();
  bool    _loading  = false;
  bool    _sent     = false;
  String? _error;

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    try {
      await ApiClient.forgotPassword(_emailCtrl.text.trim());
      if (mounted) setState(() { _sent = true; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not connect. Please check your internet connection.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: _sent ? _buildSuccess() : _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String emoji, Color tint) => Center(
        child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            color: tint.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: ExcludeSemantics(
              child: Text(emoji, style: const TextStyle(fontSize: 36)),
            ),
          ),
        ),
      );

  Widget _buildForm() {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          _badge('🔑', scheme.primary),
          const SizedBox(height: AppSpacing.xl),
          Text('Reset Your Password', style: context.appText.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Enter the email address associated with your account and we\'ll '
            'send you a link to reset your password.',
            style: context.appText.bodyMedium?.copyWith(
                height: 1.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.xl),

          AppTextField(
            label: 'Email Address',
            hint: 'yourname@example.com',
            controller: _emailCtrl,
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!_loading) _submit();
            },
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@') || !v.contains('.')) {
                return 'Please enter a valid email address';
              }
              return null;
            },
          ),

          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            _ErrorBox(message: _error!),
          ],

          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: _loading ? 'Sending...' : 'Send Reset Link',
            icon: Icons.send_rounded,
            loading: _loading,
            onTap: _submit,
          ),

          const SizedBox(height: AppSpacing.md),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to Login'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        const SizedBox(height: AppSpacing.xl),
        _badge('📧', context.semantic.success),
        const SizedBox(height: AppSpacing.xl),
        Text('Check Your Email',
            textAlign: TextAlign.center,
            style: context.appText.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpacing.md),
        Text(
          'We\'ve sent a password reset link to:\n${_emailCtrl.text.trim()}\n\n'
          'Click the link in the email to create a new password. '
          'The link expires in 60 minutes.\n\n'
          'Don\'t see it? Check your spam or junk folder.',
          textAlign: TextAlign.center,
          style: context.appText.bodyMedium?.copyWith(
              height: 1.6, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xxl),
        AppButton(
          label: 'Back to Login',
          onTap: () => Navigator.pop(context),
        ),
        const SizedBox(height: AppSpacing.md),
        TextButton(
          onPressed: () => setState(() { _sent = false; _error = null; }),
          child: const Text('Try a different email'),
        ),
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final sem = context.semantic;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: sem.error.withOpacity(0.10),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(children: [
          Icon(Icons.error_outline, color: sem.errorText, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(message,
                style: TextStyle(color: sem.errorText, fontSize: 14)),
          ),
        ]),
      ),
    );
  }
}
