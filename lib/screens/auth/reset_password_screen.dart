// lib/screens/auth/reset_password_screen.dart
//
// Shown when the user taps the reset link in their email.
// The deep-link delivers the token via the route argument.
//
// Deep-link format:  cssimplified://reset-password?token=<token>
// Web format:        https://cssimplified.app/reset-password?token=<token>

import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String token;
  const ResetPasswordScreen({super.key, required this.token});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _formKey     = GlobalKey<FormState>();

  bool    _loading      = false;
  bool    _verifying    = true;
  bool    _tokenValid   = false;
  bool    _obscure      = true;
  bool    _obscureConf  = true;
  bool    _success      = false;
  String? _error;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _verifyToken();
  }

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyToken() async {
    try {
      final data = await ApiClient.verifyResetToken(widget.token);
      if (mounted) {
        setState(() {
          _tokenValid = true;
          _userEmail  = data['email'] as String?;
          _verifying  = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _verifying = false; });
    } catch (_) {
      if (mounted) setState(() {
        _error    = 'Could not verify reset link. Please try again.';
        _verifying = false;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });

    try {
      await ApiClient.resetPassword(
        token:       widget.token,
        newPassword: _passCtrl.text,
      );
      if (mounted) setState(() { _success = true; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error   = 'Could not reset password. Please try again.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reset Password'),
        centerTitle: true,
        automaticallyImplyLeading: !_success,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: _verifying
                  ? _buildVerifying()
                  : _success
                      ? _buildSuccess()
                      : !_tokenValid
                          ? _buildInvalidToken()
                          : _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(String text) => Text(text,
      textAlign: TextAlign.center,
      style: context.appText.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w700));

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

  Widget _buildVerifying() => Center(
    child: Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Semantics(
        liveRegion: true,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: AppSpacing.lg),
          Text('Verifying reset link…',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
    ),
  );

  Widget _buildInvalidToken() => Column(
    children: [
      const SizedBox(height: AppSpacing.xxl),
      _badge('⚠️', context.semantic.warning),
      const SizedBox(height: AppSpacing.xl),
      _title('Link Invalid or Expired'),
      const SizedBox(height: AppSpacing.md),
      Text(
        _error ??
            'This reset link is invalid or has expired.\n'
            'Reset links are only valid for 60 minutes.',
        textAlign: TextAlign.center,
        style: context.appText.bodyMedium?.copyWith(
            height: 1.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: AppSpacing.xxl),
      AppButton(
        label: 'Back to Login',
        onTap: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        ),
      ),
    ],
  );

  Widget _buildForm() {
    final scheme = Theme.of(context).colorScheme;
    final sem = context.semantic;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          _badge('🔒', scheme.primary),
          const SizedBox(height: AppSpacing.xl),
          Center(child: _title('Create New Password')),
          if (_userEmail != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: Text('For: $_userEmail',
                  style: context.appText.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),

          AppTextField(
            label: 'New Password',
            hint: 'At least 6 characters',
            controller: _passCtrl,
            obscure: _obscure,
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.next,
            suffixIcon: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password is required';
              if (v.length < 6) return 'Password must be at least 6 characters';
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          AppTextField(
            label: 'Confirm New Password',
            hint: 'Enter password again',
            controller: _confirmCtrl,
            obscure: _obscureConf,
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!_loading) _submit();
            },
            suffixIcon: IconButton(
              tooltip: _obscureConf ? 'Show password' : 'Hide password',
              icon: Icon(_obscureConf
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscureConf = !_obscureConf),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please confirm your password';
              if (v != _passCtrl.text) return 'Passwords do not match';
              return null;
            },
          ),

          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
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
                    child: Text(_error!,
                        style: TextStyle(color: sem.errorText, fontSize: 14)),
                  ),
                ]),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: _loading ? 'Resetting...' : 'Reset Password',
            icon: Icons.check_rounded,
            loading: _loading,
            onTap: _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() => Column(
    children: [
      const SizedBox(height: AppSpacing.xxl),
      _badge('✅', context.semantic.success),
      const SizedBox(height: AppSpacing.xl),
      _title('Password Reset!'),
      const SizedBox(height: AppSpacing.md),
      Text(
        'Your password has been reset successfully.\n'
        'You can now log in with your new password.',
        textAlign: TextAlign.center,
        style: context.appText.bodyMedium?.copyWith(
            height: 1.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: AppSpacing.xxl),
      AppButton(
        label: 'Go to Login',
        onTap: () => Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        ),
      ),
    ],
  );
}
