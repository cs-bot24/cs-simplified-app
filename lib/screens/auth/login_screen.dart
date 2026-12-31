import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../home/home_screen.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _showPass   = false;
  bool _rememberMe = false;

  @override
  void dispose() { _emailCtrl.dispose(); _passCtrl.dispose(); super.dispose(); }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      rememberMe: _rememberMe,
    );
    if (!mounted) return;
    if (ok) {
      // Fetch notifications immediately so badge is ready when HomeScreen renders
      context.read<NotificationProvider>().fetchNotifications();
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Login failed'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        ),
      );
    }
  }

  void _continueAsGuest() {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final auth   = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;
    final text   = context.appText;
    final muted  = scheme.onSurfaceVariant;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.xl),
                    Center(
                      child: Column(children: [
                        Container(
                          width: 80, height: 80,
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(Icons.school_rounded,
                              color: Colors.white, size: 44),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text('CS Simplified',
                            style: text.headlineMedium?.copyWith(
                                color: scheme.primary)),
                        const SizedBox(height: AppSpacing.xs),
                        Text('Your academic learning hub',
                            style: text.bodyMedium?.copyWith(color: muted)),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Text('Welcome back',
                        style: text.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Sign in to continue',
                        style: text.bodyMedium?.copyWith(color: muted)),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: 'Email', controller: _emailCtrl,
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (v) => v!.contains('@')
                          ? null : 'Enter a valid email address',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Password', controller: _passCtrl,
                      prefixIcon: Icons.lock_outline,
                      obscure: !_showPass,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!auth.loading) _login();
                      },
                      suffixIcon: IconButton(
                        tooltip: _showPass ? 'Hide password' : 'Show password',
                        onPressed: () => setState(() => _showPass = !_showPass),
                        icon: Icon(_showPass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                            size: AppSizes.iconMd, color: muted),
                      ),
                      validator: (v) => v!.length >= 6
                          ? null : 'Password must be at least 6 characters',
                    ),

                    // ── Remember me + Forgot password ─────────────────────
                    const SizedBox(height: AppSpacing.xs),
                    Row(children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _rememberMe = !_rememberMe),
                          borderRadius: AppRadius.smAll,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                minHeight: AppSizes.minTouchTarget),
                            child: Row(children: [
                              Checkbox(
                                value: _rememberMe,
                                onChanged: (v) =>
                                    setState(() => _rememberMe = v ?? false),
                                activeColor: scheme.primary,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4)),
                              ),
                              Flexible(
                                child: Text('Remember me',
                                    style: text.bodyMedium),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(
                                builder: (_) => const ForgotPasswordScreen())),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, AppSizes.minTouchTarget),
                        ),
                        child: Text('Forgot Password?',
                            style: text.bodyMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600)),
                      ),
                    ]),

                    const SizedBox(height: AppSpacing.lg),
                    AppButton(label: 'Sign In', loading: auth.loading,
                        onTap: _login, icon: Icons.login_rounded),
                    const SizedBox(height: AppSpacing.md),

                    // ── Guest mode ────────────────────────────────────────
                    AppButton(
                      label: 'Continue as Guest',
                      outlined: true,
                      icon: Icons.explore_outlined,
                      onTap: _continueAsGuest,
                    ),

                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text("Don't have an account?",
                            style: text.bodyMedium?.copyWith(color: muted)),
                        TextButton(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(
                                  builder: (_) => const RegisterScreen())),
                          style: TextButton.styleFrom(
                            minimumSize:
                                const Size(48, AppSizes.minTouchTarget),
                          ),
                          child: Text('Sign Up',
                              style: text.bodyMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
