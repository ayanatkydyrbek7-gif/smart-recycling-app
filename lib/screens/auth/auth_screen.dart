import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _authService = AuthService();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isSignIn = true;
  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = '';
      _loading = true;
    });
    try {
      if (_isSignIn) {
        await _authService.signInWithEmail(_emailCtrl.text.trim(), _passCtrl.text);
      } else {
        if (_nameCtrl.text.trim().isEmpty) {
          throw FirebaseAuthException(code: 'missing-name', message: 'Name required');
        }
        await _authService.registerWithEmail(
          _nameCtrl.text.trim(),
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _authMessage(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    setState(() {
      _error = '';
      _loading = true;
    });
    try {
      await _authService.signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _authMessage(e));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'missing-name':
        return 'Please enter your name';
      case 'user-not-found':
        return 'User not found';
      case 'wrong-password':
        return 'Wrong password';
      case 'invalid-email':
        return 'Invalid email';
      case 'email-already-in-use':
        return 'Email already in use';
      case 'weak-password':
        return 'Weak password';
      default:
        return e.message ?? 'Authentication error';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                      child: const Icon(Icons.recycling, size: 44, color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      t.t('appTitle'),
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF1B4D2E)),
                    ),
                    const SizedBox(height: 6),
                    const Text('Scan. Sort. Save the Planet.', style: TextStyle(color: Color(0xFF6B8F71))),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              _SocialButton(
                icon: Icons.g_mobiledata,
                color: const Color(0xFFEA4335),
                label: t.t('signInGoogle'),
                loading: _loading,
                onTap: _google,
              ),
              const SizedBox(height: 20),
              Row(children: const [
                Expanded(child: Divider(color: Color(0xFFD1E8D4))),
                Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('or', style: TextStyle(color: Color(0xFF6B8F71)))) ,
                Expanded(child: Divider(color: Color(0xFFD1E8D4))),
              ]),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD1E8D4)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: const Color(0xFFD8F3DC), borderRadius: BorderRadius.circular(999)),
                      child: Row(children: [
                        Expanded(child: _Tab(label: t.t('login'), active: _isSignIn, onTap: () => setState(() { _isSignIn = true; _error = ''; }))),
                        Expanded(child: _Tab(label: t.t('register'), active: !_isSignIn, onTap: () => setState(() { _isSignIn = false; _error = ''; }))),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    if (!_isSignIn) ...[
                      _Field(ctrl: _nameCtrl, hint: t.t('name'), icon: Icons.person_outline),
                      const SizedBox(height: 12),
                    ],
                    _Field(ctrl: _emailCtrl, hint: t.t('email'), icon: Icons.email_outlined, type: TextInputType.emailAddress),
                    const SizedBox(height: 12),
                    _Field(ctrl: _passCtrl, hint: t.t('password'), icon: Icons.lock_outline, obscure: true),
                    if (_error.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFEF9A9A)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.error_outline, size: 16, color: Color(0xFFC62828)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_error, style: const TextStyle(fontSize: 13, color: Color(0xFFC62828)))),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(_isSignIn ? t.t('login') : t.t('register'), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  final bool loading;

  const _SocialButton({required this.icon, required this.color, required this.label, required this.onTap, required this.loading});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFD1E8D4), width: 1.5),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF1B4D2E))),
        ]),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _Tab({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [const BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 2))]
              : [],
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: active ? const Color(0xFF1B4D2E) : const Color(0xFF6B8F71))),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextInputType type;
  final bool obscure;
  const _Field({required this.ctrl, required this.hint, required this.icon, this.type = TextInputType.text, this.obscure = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5FBF5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD1E8D4), width: 1.5),
      ),
      child: Row(children: [
        Padding(padding: const EdgeInsets.only(left: 14), child: Icon(icon, color: const Color(0xFF6B8F71), size: 18)),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: type,
            obscureText: obscure,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Color(0xFF6B8F71), fontSize: 15),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            ),
            style: const TextStyle(fontSize: 15, color: Color(0xFF1B4D2E)),
          ),
        ),
      ]),
    );
  }
}
