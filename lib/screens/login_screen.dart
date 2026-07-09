import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService authService = AuthService.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;
  String? errorMessage;
  bool obscurePassword = true;

  String _friendlyAuthMessage(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Login failed: $error';
    }

    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        final details = error.message?.trim();
        if (details != null && details.isNotEmpty) {
          return 'Login failed (${error.code}): $details';
        }
        return 'Login failed (${error.code}).';
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await authService.login(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );
    } catch (e) {
      debugPrint('LOGIN error: $e');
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
    final isDark = widget.themeMode == ThemeMode.dark;

    widget.onThemeModeChanged(
      isDark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.themeMode == ThemeMode.dark;

    final pageBackground = isDark
        ? const Color(0xFF0F172A)
        : _StudyColors.paper;

    final softColor = isDark
        ? const Color(0xFF1F2937)
        : _StudyColors.soft;

    final inkColor = isDark
        ? Colors.white
        : _StudyColors.ink;

    final mutedColor = isDark
        ? const Color(0xFF94A3B8)
        : _StudyColors.muted;

    final fieldColor = isDark
        ? const Color(0xFF1E293B)
        : Colors.white;

    final lineColor = isDark
        ? const Color(0xFF334155)
        : _StudyColors.line;

    final borderColor = isDark
        ? const Color(0xFFCBD5E1)
        : _StudyColors.ink;

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _BrandMark(),
                    const Spacer(),
                    _SquareIconButton(
                      icon: isDark
                          ? Icons.wb_sunny_rounded
                          : Icons.dark_mode_rounded,
                      onTap: _toggleTheme,
                      backgroundColor: softColor,
                      iconColor: inkColor,
                    ),
                  ],
                ),
                const SizedBox(height: 44),
                Text(
                  'Smart Study\nPlanner',
                  style: TextStyle(
                    fontSize: 36,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    color: inkColor,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Sign in to review your deadlines, focus sessions, and study progress.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 34),
                _RetroTextField(
                  controller: emailController,
                  hintText: 'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  fieldColor: fieldColor,
                  inkColor: inkColor,
                  mutedColor: mutedColor,
                  borderColor: borderColor,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _RetroTextField(
                  controller: passwordController,
                  hintText: 'Password',
                  icon: Icons.lock_outline,
                  obscureText: obscurePassword,
                  fieldColor: fieldColor,
                  inkColor: inkColor,
                  mutedColor: mutedColor,
                  borderColor: borderColor,
                  suffix: IconButton(
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: inkColor,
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
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF3A1D1A)
                          : const Color(0xFFFFE3DF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor, width: 1.4),
                    ),
                    child: Text(
                      errorMessage!,
                      style: TextStyle(
                        color: inkColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  height: 58,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _StudyColors.coral,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _StudyColors.coral.withAlpha(
                        150,
                      ),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.6,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 28),
                _LoginNote(
                  softColor: softColor,
                  lineColor: lineColor,
                  inkColor: inkColor,
                  mutedColor: mutedColor,
                ),
                const SizedBox(height: 120),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegisterScreen(
                          themeMode: widget.themeMode,
                          onThemeModeChanged: widget.onThemeModeChanged,
                        ),
                      ),
                    );
                  },
                  child: Text.rich(
                    TextSpan(
                      text: 'Don\'t have an account? ',
                      style: TextStyle(
                        color: inkColor,
                        fontWeight: FontWeight.w800,
                      ),
                      children: const [
                        TextSpan(
                          text: 'Register',
                          style: TextStyle(color: _StudyColors.coral),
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
    );
  }
}

class _RetroTextField extends StatelessWidget {
  const _RetroTextField({
    required this.controller,
    required this.hintText,
    required this.icon,
    required this.fieldColor,
    required this.inkColor,
    required this.mutedColor,
    required this.borderColor,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.validator,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final Color fieldColor;
  final Color inkColor;
  final Color mutedColor;
  final Color borderColor;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffix;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: TextStyle(
        color: inkColor,
        fontWeight: FontWeight.w700,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: mutedColor,
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(icon, color: inkColor),
        suffixIcon: suffix,
        filled: true,
        fillColor: fieldColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        errorStyle: const TextStyle(
          color: _StudyColors.coral,
          fontWeight: FontWeight.w700,
        ),
        border: _fieldBorder(borderColor, 1.8),
        enabledBorder: _fieldBorder(borderColor, 1.8),
        focusedBorder: _fieldBorder(borderColor, 2.2),
        errorBorder: _fieldBorder(_StudyColors.coral, 1.8),
        focusedErrorBorder: _fieldBorder(_StudyColors.coral, 2.2),
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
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
          child: Icon(icon, size: 21, color: iconColor),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: _StudyColors.ink,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _StudyColors.ink, width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-4, -3),
            child: const Icon(
              Icons.bookmark_rounded,
              color: _StudyColors.yellow,
              size: 25,
            ),
          ),
          Transform.translate(
            offset: const Offset(5, 5),
            child: const Icon(
              Icons.edit_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginNote extends StatelessWidget {
  const _LoginNote({
    required this.softColor,
    required this.lineColor,
    required this.inkColor,
    required this.mutedColor,
  });

  final Color softColor;
  final Color lineColor;
  final Color inkColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: lineColor),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_clock_rounded, color: inkColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your tasks and focus history sync after login.',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudyColors {
  static const paper = Color(0xFFF8F8F8);
  static const soft = Color(0xFFF1F1F1);
  static const ink = Color(0xFF050505);
  static const muted = Color(0xFF777777);
  static const line = Color(0xFFD8D8D8);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
}