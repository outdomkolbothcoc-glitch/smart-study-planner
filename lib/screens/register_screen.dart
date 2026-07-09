import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.themeMode,
    this.onThemeModeChanged,
  });

  final ThemeMode? themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final AuthService authService = AuthService.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;
  String? errorMessage;
  bool obscurePassword = true;

  late ThemeMode _localThemeMode;

  @override
  void initState() {
    super.initState();
    _localThemeMode = widget.themeMode ?? ThemeMode.light;
  }

  String _friendlyAuthMessage(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Registration failed: $error';
    }

    switch (error.code) {
      case 'email-already-in-use':
        return 'That email is already registered. Please log in instead.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        final details = error.message?.trim();
        if (details != null && details.isNotEmpty) {
          return 'Registration failed (${error.code}): $details';
        }
        return 'Registration failed (${error.code}).';
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await authService.register(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      return;
    } catch (e) {
      debugPrint('REGISTER error: $e');
      setState(() {
        errorMessage = _friendlyAuthMessage(e);
      });
    }

    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
  }

  void _toggleTheme() {
    final isDark = _localThemeMode == ThemeMode.dark;
    final newMode = isDark ? ThemeMode.light : ThemeMode.dark;

    setState(() {
      _localThemeMode = newMode;
    });

    widget.onThemeModeChanged?.call(newMode);
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _localThemeMode == ThemeMode.dark;

    final pageBackground =
        isDark ? const Color(0xFF0F172A) : _RegisterColors.paper;

    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;

    final fieldColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    final softColor =
        isDark ? const Color(0xFF1F2937) : _RegisterColors.soft;

    final borderColor =
        isDark ? const Color(0xFF334155) : _RegisterColors.ink;

    final textColor = isDark ? Colors.white : _RegisterColors.ink;

    final mutedText =
        isDark ? const Color(0xFF94A3B8) : _RegisterColors.muted;

    return Scaffold(
      backgroundColor: pageBackground,
      body: Container(
        width: double.infinity,
        color: pageBackground,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _RegisterIconButton(
                          icon: Icons.arrow_back_ios_new,
                          onTap: () {
                            Navigator.maybePop(context);
                          },
                          backgroundColor: softColor,
                          iconColor: textColor,
                        ),
                        const Spacer(),
                        _RegisterIconButton(
                          icon: isDark
                              ? Icons.wb_sunny_rounded
                              : Icons.dark_mode_rounded,
                          onTap: _toggleTheme,
                          backgroundColor: softColor,
                          iconColor: textColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      decoration: BoxDecoration(
                        color: _RegisterColors.ink,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: _RegisterColors.coral,
                            blurRadius: 0,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _RegisterColors.yellow,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.person_add_alt_1_rounded,
                              color: _RegisterColors.ink,
                              size: 27,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Create Account',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Join Smart Study Planner and organize your learning journey.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFFDADADA),
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 1.4),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? const Color(0xFF020617)
                                : _RegisterColors.ink,
                            blurRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Register',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Use an email and password to start planning.',
                              style: TextStyle(
                                color: mutedText,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: _inputDecoration(
                                label: 'Email',
                                hint: 'name@example.com',
                                icon: Icons.email_outlined,
                                fieldColor: fieldColor,
                                textColor: textColor,
                                mutedText: mutedText,
                                borderColor: borderColor,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter email';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: passwordController,
                              obscureText: obscurePassword,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: _inputDecoration(
                                label: 'Password',
                                hint: 'At least 6 characters',
                                icon: Icons.lock_outline,
                                fieldColor: fieldColor,
                                textColor: textColor,
                                mutedText: mutedText,
                                borderColor: borderColor,
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      obscurePassword = !obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter password';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            if (errorMessage != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _RegisterColors.coral.withAlpha(
                                    isDark ? 46 : 31,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _RegisterColors.coral,
                                    width: 1.2,
                                  ),
                                ),
                                child: Text(
                                  errorMessage!,
                                  style: const TextStyle(
                                    color: _RegisterColors.coral,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            if (errorMessage != null)
                              const SizedBox(height: 14),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _register,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _RegisterColors.coral,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: isLoading
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.6,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Create Account',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: Text.rich(
                                TextSpan(
                                  text: 'Already have an account? ',
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  children: const [
                                    TextSpan(
                                      text: 'Login',
                                      style: TextStyle(
                                        color: _RegisterColors.coral,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    required Color fieldColor,
    required Color textColor,
    required Color mutedText,
    required Color borderColor,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: textColor),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fieldColor,
      labelStyle: TextStyle(
        color: mutedText,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(
        color: mutedText,
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      errorStyle: const TextStyle(
        color: _RegisterColors.coral,
        fontWeight: FontWeight.w700,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _RegisterColors.coral, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _RegisterColors.coral, width: 1.4),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _RegisterColors.coral, width: 1.8),
      ),
    );
  }
}

class _RegisterColors {
  static const paper = Color(0xFFF8F8F8);
  static const soft = Color(0xFFF1F1F1);
  static const ink = Color(0xFF050505);
  static const muted = Color(0xFF777777);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
}

class _RegisterIconButton extends StatelessWidget {
  const _RegisterIconButton({
    required this.icon,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 21,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}