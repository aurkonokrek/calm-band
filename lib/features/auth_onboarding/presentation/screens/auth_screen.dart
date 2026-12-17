import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../app/router/route_names.dart';
import '../../../../core/config/supabase_config.dart';

enum _AuthMode { signIn, signUp, forgotPassword }

/// Authentication screen supporting Sign In, Sign Up (with email confirmation
/// handling), and Password Recovery when Supabase is configured.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  _AuthMode _mode = _AuthMode.signIn;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _infoMessage;
  String? _pendingConfirmationEmail;
  DateTime? _lastResendAt;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    setState(() {
      _mode = mode;
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authRepo = ref.read(supabaseAuthRepositoryProvider);
    if (authRepo == null) {
      final message = SupabaseConfig.isDemoMode
          ? 'Real account sign-in is disabled in demo mode. Return to Role Selection to use the demo workspaces.'
          : ref.read(supabaseInitializationFailedProvider)
          ? 'The account service could not start. Check your connection and try again.'
          : 'The account service is unavailable. Your account was not signed in; please try again.';
      setState(() {
        _errorMessage = message;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      switch (_mode) {
        case _AuthMode.signIn:
          await authRepo.signInWithPassword(
            email: _emailController.text,
            password: _passwordController.text,
          );
          if (!mounted) return;
          Navigator.of(context)
              .pushNamedAndRemoveUntil(RouteNames.roleSelection, (_) => false);
        case _AuthMode.signUp:
          final result = await authRepo.signUp(
            email: _emailController.text,
            password: _passwordController.text,
            fullName: _fullNameController.text,
          );
          if (!mounted) return;
          if (result.requiresEmailConfirmation) {
            setState(() {
              _pendingConfirmationEmail = _emailController.text.trim();
              _infoMessage = 'Account created. Please check your email to confirm your address before signing in.';
              _mode = _AuthMode.signIn;
            });
          } else {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(RouteNames.roleSelection, (_) => false);
          }
        case _AuthMode.forgotPassword:
          await authRepo.resetPasswordForEmail(_emailController.text);
          if (!mounted) return;
          setState(() {
            _infoMessage = 'If an account exists for that email, a password recovery link has been sent.';
          });
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to reach authentication service. Check your connection and try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resendConfirmation() async {
    final email = _pendingConfirmationEmail;
    final authRepo = ref.read(supabaseAuthRepositoryProvider);
    if (email == null || authRepo == null) return;

    final now = DateTime.now();
    if (_lastResendAt != null &&
        now.difference(_lastResendAt!) < const Duration(seconds: 60)) {
      setState(() {
        _errorMessage = 'Please wait a minute before requesting another confirmation email.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      await authRepo.resendSignUpConfirmation(email);
      if (!mounted) return;
      setState(() {
        _lastResendAt = DateTime.now();
        _infoMessage = 'Confirmation email resent. Please check your inbox and spam folder.';
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to resend confirmation email. Check your connection and try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authRepo = ref.watch(supabaseAuthRepositoryProvider);
    final initializationFailed = ref.watch(
      supabaseInitializationFailedProvider,
    );

    final title = switch (_mode) {
      _AuthMode.signIn => 'Sign In to Calm Band',
      _AuthMode.signUp => 'Create Calm Band Account',
      _AuthMode.forgotPassword => 'Reset Password',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (authRepo == null) ...[
                      Card(
                        color: SupabaseConfig.isDemoMode
                            ? null
                            : theme.colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            SupabaseConfig.isDemoMode
                                ? 'Demo mode is active. Account registration and sign-in are unavailable in demo mode.'
                                : initializationFailed
                                ? 'The account service could not start. Check your connection and try again.'
                                : 'The account service is temporarily unavailable. Your account will not be signed in through demo mode.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: SupabaseConfig.isDemoMode
                                  ? null
                                  : theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_errorMessage != null) ...[
                      Card(
                        color: theme.colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_infoMessage != null) ...[
                      Card(
                        color: theme.colorScheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _infoMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_mode == _AuthMode.signUp) ...[
                      TextFormField(
                        controller: _fullNameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your full name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: _mode == _AuthMode.forgotPassword
                          ? TextInputAction.done
                          : TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty || !trimmed.contains('@')) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    if (_mode != _AuthMode.forgotPassword) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(switch (_mode) {
                              _AuthMode.signIn => 'Sign In',
                              _AuthMode.signUp => 'Create Account',
                              _AuthMode.forgotPassword => 'Send Recovery Link',
                            }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Notifications are optional for sign-in, but required to act as an Emergency Contact.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_mode == _AuthMode.signIn) ...[
                      if (_pendingConfirmationEmail != null)
                        TextButton(
                          onPressed: _isLoading ? null : _resendConfirmation,
                          child: const Text('Resend confirmation email'),
                        ),
                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => _switchMode(_AuthMode.forgotPassword),
                        child: const Text('Forgot password?'),
                      ),
                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => _switchMode(_AuthMode.signUp),
                        child: const Text('Need an account? Sign up'),
                      ),
                    ] else ...[
                      TextButton(
                        onPressed: _isLoading
                            ? null
                            : () => _switchMode(_AuthMode.signIn),
                        child: const Text('Back to Sign In'),
                      ),
                    ],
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
