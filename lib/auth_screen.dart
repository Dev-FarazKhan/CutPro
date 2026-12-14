
import 'dart:async';
import 'registration_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Prevents RootGate from navigating to Home while Google or Email authentication is in progress.
final ValueNotifier<bool> authFlowBusy = ValueNotifier<bool>(false);

class CutProUser {
  const CutProUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.authProvider = 'Email',
    this.isGuest = false,
  });

  final String id;
  final String fullName;
  final String email;
  final String authProvider;
  final bool isGuest;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.onAuthenticated,
    this.startOnRegister = false,
  });

  final ValueChanged<CutProUser> onAuthenticated;
  final bool startOnRegister;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthMode { signIn, signUp, resetPassword }

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  late _AuthMode _mode;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = false;
  bool _isLoading = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _mode = widget.startOnRegister ? _AuthMode.signUp : _AuthMode.signIn;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  void _changeMode(_AuthMode next) {
    if (_isLoading) return;
    _formKey.currentState?.reset();
    setState(() {
      _mode = next;
      _errorText = null;
      _isLoading = false;
    });
  }

  CutProUser _mapUser(User user, String provider, {String? preferredName}) {
    final email = user.email?.trim() ?? '';
    final fallbackFromEmail =
    email.contains('@') ? email.split('@').first : 'CutPro Creator';
    final name = (preferredName != null && preferredName.trim().isNotEmpty)
        ? preferredName.trim()
        : ((user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : fallbackFromEmail);

    return CutProUser(
      id: user.uid,
      fullName: name,
      email: email,
      authProvider: provider,
    );
  }

  String _friendlyFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Email address sahi format mein likhein.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        if (_mode == _AuthMode.signIn) {
          return 'Account nahi mila ya password ghalat hai. '
              'Agar aap naye hain to pehle Sign Up karein.';
        }
        return 'Email ya password ghalat hai.';
      case 'email-already-in-use':
        return 'Is email par account pehle se mojood hai. Sign In karein.';
      case 'weak-password':
        return 'Password kam az kam 8 characters ka rakhein.';
      case 'network-request-failed':
        return 'Internet connection check karein.';
      case 'too-many-requests':
        return 'Bohat zyada koshishein ho gayin, thori der baad try karein.';
      case 'account-exists-with-different-credential':
        return 'Is email par dusre login method se account pehle se hai. '
            'Usi method se Sign In karein.';
      default:
        return e.message ?? 'Authentication mein masla aaya (${e.code}).';
    }
  }

  String? _validateEmail(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email zaroori hai';
    final regex = RegExp(r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$');
    if (!regex.hasMatch(value)) return 'Valid email enter karein';
    return null;
  }

  String? _validateName(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Naam zaroori hai';
    if (value.length < 2) return 'Kam az kam 2 characters likhein';
    return null;
  }

  String? _validatePassword(String? v) {
    final value = v ?? '';
    if (value.isEmpty) return 'Password zaroori hai';
    if (_mode == _AuthMode.signUp && value.length < 8) {
      return 'Sign up ke liye kam az kam 8 characters zaroori hain';
    }
    return null;
  }

  Future<void> _submitEmailAuth() async {
    if (_isLoading || !(_formKey.currentState?.validate() ?? false)) return;
    final mode = _mode;
    if (mode == _AuthMode.signUp && !_acceptTerms) {
      setState(() => _errorText = 'Please accept the terms first.');
      return;
    }
    setState(() { _isLoading = true; _errorText = null; });
    authFlowBusy.value = true;
    final email = _emailCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;
    try {
      if (mode == _AuthMode.resetPassword) {
        await _auth.sendPasswordResetEmail(email: email);
        if (mounted) _returnToLogin('If an account exists, check your email.');
        return;
      }
      UserCredential result;
      if (mode == _AuthMode.signUp) {
        try {
          result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        } on FirebaseAuthException catch (e) {
          if (e.code != 'email-already-in-use') rethrow;
          result = await _auth.signInWithEmailAndPassword(email: email, password: password);
        }
      } else {
        result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      }
      final user = result.user;
      if (user == null) throw StateError('No authenticated user');
      final registered = await RegistrationService.isRegistered(user);
      if (mode == _AuthMode.signUp) {
        if (!registered) {
          await user.updateDisplayName(_nameCtrl.text.trim());
          await RegistrationService.register(user);
        }
        await _auth.signOut();
        if (mounted) _returnToLogin(registered ? 'Already registered. Please sign in.' : 'Registration complete. Please sign in.');
      } else if (!registered) {
        await _auth.signOut();
        if (mounted) setState(() => _errorText = 'Please sign up first.');
      } else if (mounted) {
        widget.onAuthenticated(_mapUser(user, 'Email'));
      }
    } catch (e) {
      await _clearFailedSession();
      if (mounted) setState(() => _errorText = e is FirebaseAuthException ? _friendlyFirebaseError(e) : 'Registration check failed. Check internet and Firestore rules.');
    } finally {
      authFlowBusy.value = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _returnToLogin(String message) {
    _passwordCtrl.clear();
    _confirmPasswordCtrl.clear();
    setState(() { _mode = _AuthMode.signIn; _errorText = null; });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _clearFailedSession() async {
    try { await _auth.signOut(); } catch (_) {}
    try { await _googleSignIn.signOut(); } catch (_) {}
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading || _mode == _AuthMode.resetPassword) return;
    final signup = _mode == _AuthMode.signUp;
    if (signup && !_acceptTerms) {
      setState(() => _errorText = 'Please accept the terms first.');
      return;
    }
    setState(() { _isLoading = true; _errorText = null; });
    authFlowBusy.value = true;
    try {
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) return;
      final tokens = await account.authentication;
      final result = await _auth.signInWithCredential(GoogleAuthProvider.credential(accessToken: tokens.accessToken, idToken: tokens.idToken));
      final user = result.user;
      if (user == null) throw StateError('No authenticated user');
      final registered = await RegistrationService.isRegistered(user);
      if (signup) {
        if (!registered) await RegistrationService.register(user);
        await _auth.signOut();
        await _googleSignIn.signOut();
        if (mounted) _returnToLogin(registered ? 'Already registered. Please sign in.' : 'Registration complete. Please sign in.');
      } else if (!registered) {
        await _auth.signOut();
        await _googleSignIn.signOut();
        if (mounted) setState(() => _errorText = 'Google account not registered. Please sign up first.');
      } else if (mounted) {
        widget.onAuthenticated(_mapUser(user, 'Google', preferredName: account.displayName));
      }
    } catch (e) {
      await _clearFailedSession();
      if (mounted) setState(() => _errorText = e is FirebaseAuthException ? _friendlyFirebaseError(e) : 'Google login or registration check failed.');
    } finally {
      authFlowBusy.value = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _continueAsGuest() {
    widget.onAuthenticated(
      const CutProUser(
        id: 'guest_local',
        fullName: 'Guest Creator',
        email: 'Offline Workspace',
        authProvider: 'Guest',
        isGuest: true,
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: Colors.white60),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFF14161D),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF22D3EE), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSignUp = _mode == _AuthMode.signUp;
    final isReset = _mode == _AuthMode.resetPassword;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0B0E),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      margin: const EdgeInsets.symmetric(horizontal: 150),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF22D3EE), Color(0xFF00E5A8)],
                        ),
                      ),
                      child: const Icon(
                        Icons.content_cut_rounded,
                        color: Colors.black,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isReset
                          ? 'Reset Password'
                          : (isSignUp ? 'Create CutPro Account' : 'CutPro Sign In'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isReset
                          ? 'Apna email likhein taake reset link mil sake.'
                          : (isSignUp
                          ? 'Naya account banayein aur editing shuru karein.'
                          : 'Apne account mein sign in karein ya Google use karein.'),
                      textAlign: TextAlign.center,
                      style:
                      const TextStyle(fontSize: 13, color: Colors.white60),
                    ),
                    const SizedBox(height: 18),

                    if (!isReset)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF14161D),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _modeTab(
                                title: 'Sign In',
                                active: !isSignUp,
                                onTap: () => _changeMode(_AuthMode.signIn),
                              ),
                            ),
                            Expanded(
                              child: _modeTab(
                                title: 'Sign Up',
                                active: isSignUp,
                                onTap: () => _changeMode(_AuthMode.signUp),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_errorText != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.redAccent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          _errorText!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    if (isSignUp) ...[
                      TextFormField(
                        controller: _nameCtrl,
                        textInputAction: TextInputAction.next,
                        validator: _validateName,
                        decoration: _fieldDecoration(
                          label: 'Full Name',
                          hint: 'Apna naam likhein',
                          icon: Icons.person_outline,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction:
                      isReset ? TextInputAction.done : TextInputAction.next,
                      validator: _validateEmail,
                      decoration: _fieldDecoration(
                        label: 'Email Address',
                        hint: 'name@example.com',
                        icon: Icons.email_outlined,
                      ),
                    ),

                    if (!isReset) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePass,
                        textInputAction: isSignUp
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isSignUp) _submitEmailAuth();
                        },
                        validator: _validatePassword,
                        decoration: _fieldDecoration(
                          label: 'Password',
                          hint: '••••••••',
                          icon: Icons.lock_outline,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 20,
                              color: Colors.white60,
                            ),
                            onPressed: () =>
                                setState(() => _obscurePass = !_obscurePass),
                          ),
                        ),
                      ),
                    ],

                    if (isSignUp) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmPasswordCtrl,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitEmailAuth(),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password dobara likhein';
                          }
                          if (v != _passwordCtrl.text) {
                            return 'Dono passwords match nahi kar rahe';
                          }
                          return null;
                        },
                        decoration: _fieldDecoration(
                          label: 'Confirm Password',
                          hint: 'Password dobara likhein',
                          icon: Icons.lock_reset,
                          suffix: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              size: 20,
                              color: Colors.white60,
                            ),
                            onPressed: () => setState(
                                    () => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Checkbox(
                            value: _acceptTerms,
                            activeColor: const Color(0xFF22D3EE),
                            onChanged: (v) =>
                                setState(() => _acceptTerms = v ?? false),
                          ),
                          const Expanded(
                            child: Text(
                              'Main CutPro Terms & Privacy Policy se agree karta hoon.',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ] else if (!isReset) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _changeMode(_AuthMode.resetPassword),
                          child: const Text('Forgot Password?'),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF22D3EE),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isLoading ? null : _submitEmailAuth,
                        child: _isLoading
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.black,
                          ),
                        )
                            : Text(
                          isReset
                              ? 'Send Reset Link'
                              : (isSignUp ? 'Create Account' : 'Sign In'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    if (!isReset) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0xFF14161D),
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isLoading ? null : _signInWithGoogle,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.g_mobiledata,
                                  size: 28, color: Color(0xFF22D3EE)),
                              const SizedBox(width: 6),
                              Text(
                                isSignUp
                                    ? 'Sign up with Google'
                                    : 'Sign in with Google',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _isLoading ? null : _continueAsGuest,
                        icon: const Icon(Icons.bolt,
                            size: 18, color: Color(0xFF00E5A8)),
                        label: const Text(
                          'Continue as Guest',
                          style: TextStyle(color: Color(0xFF00E5A8)),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _changeMode(_AuthMode.signIn),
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

  Widget _modeTab({
    required String title,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF22D3EE) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: active ? Colors.black : Colors.white60,
          ),
        ),
      ),
    );
  }
}
