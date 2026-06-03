import 'package:flutter/material.dart';
import '../config.dart';
import 'package:clinique_chat/l10n/app_localizations.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();
  final _nameCtl = TextEditingController();
  final _auth = AuthService();
  bool _isLogin = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtl.dispose();
    _passCtl.dispose();
    _nameCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    if (_isLogin) {
      // Sign in — AuthGate will auto-redirect on success
      setState(() => _loading = true);
      try {
        await _auth.signInWithEmail(
          _emailCtl.text.trim(),
          _passCtl.text,
        );
      } catch (e) {
        if (mounted) {
          _showError(_friendlyMessage(e, l10n));
        }
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    } else {
      // Sign up
      if (_nameCtl.text.trim().isEmpty) {
        _showError(l10n.enterName);
        return;
      }
      setState(() => _loading = true);
      try {
        final session = await _auth.signUpWithEmail(
          email: _emailCtl.text.trim(),
          password: _passCtl.text,
          fullName: _nameCtl.text.trim(),
          location: 'Dubai, Marina, UAE',
        );
        if (mounted) {
          if (session == null) {
            // Email confirmation required
            _showSuccess(l10n.accountCreated);
            setState(() => _isLogin = true);
          }
          // If session is non-null, AuthGate auto-redirects to HomeScreen
        }
      } catch (e) {
        if (mounted) _showError(_friendlyMessage(e, l10n));
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
  }

  String _friendlyMessage(Object error, AppLocalizations l10n) {
    final msg = error.toString();
    if (msg.contains('Invalid login credentials')) {
      return l10n.invalidCredentials;
    }
    if (msg.contains('already registered')) {
      return l10n.emailExists;
    }
    if (msg.contains('weak_password') || msg.contains('6 characters')) {
      return l10n.passwordWeak;
    }
    if (msg.contains('Email not confirmed')) {
      return l10n.emailNotConfirmed;
    }
    // Strip the "Exception: " prefix
    return msg.replaceFirst('Exception: ', '');
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppConfig.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppConfig.primaryColor,
              AppConfig.primaryLight,
              AppConfig.backgroundColor,
            ],
            stops: [0.0, 0.4, 0.7],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.medical_services_rounded,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Clinique Chat',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.tagline,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 50),
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius:
                          BorderRadius.circular(AppConfig.cardRadius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isLogin ? AppLocalizations.of(context)!.welcomeBack : AppLocalizations.of(context)!.createAccount,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppConfig.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (!_isLogin) ...[
                            TextFormField(
                              controller: _nameCtl,
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? AppLocalizations.of(context)!.nameRequired
                                  : null,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(context)!.fullName,
                                prefixIcon:
                                    const Icon(Icons.person_outline),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppConfig.smallRadius),
                                ),
                                filled: true,
                                fillColor: AppConfig.backgroundColor,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          TextFormField(
                            controller: _emailCtl,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return AppLocalizations.of(context)!.emailRequired;
                              }
                              if (!v.contains('@')) {
                                return AppLocalizations.of(context)!.validEmail;
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)!.email,
                              prefixIcon:
                                  const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppConfig.smallRadius),
                              ),
                              filled: true,
                              fillColor: AppConfig.backgroundColor,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passCtl,
                            obscureText: true,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return AppLocalizations.of(context)!.passwordRequired;
                              }
                              if (v.length < 6) {
                                return AppLocalizations.of(context)!.passwordMinLength;
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: AppLocalizations.of(context)!.password,
                              prefixIcon:
                                  const Icon(Icons.lock_outline),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppConfig.smallRadius),
                              ),
                              filled: true,
                              fillColor: AppConfig.backgroundColor,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppConfig.primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppConfig.smallRadius),
                                ),
                                elevation: 0,
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isLogin ? AppLocalizations.of(context)!.signIn : AppLocalizations.of(context)!.signUp,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () {
                              setState(() => _isLogin = !_isLogin);
                              _formKey.currentState?.reset();
                            },
                            child: Text(
                              _isLogin
                                  ? AppLocalizations.of(context)!.noAccount
                                  : AppLocalizations.of(context)!.haveAccount,
                              style: const TextStyle(
                                color: AppConfig.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
