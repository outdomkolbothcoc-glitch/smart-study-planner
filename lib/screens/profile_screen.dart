import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:smart_study_planner/services/app_preference_service.dart';
import 'package:smart_study_planner/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.email,
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.totalFocusMinutes,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLogout,
  });

  final String? email;
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int totalFocusMinutes;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final Future<void> Function() onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool notificationsEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool _isChangingPassword = false;
  bool _isLoggingOut = false;
  final _preferences = AppPreferenceService.instance;

  @override
  void initState() {
    super.initState();
    _syncPreferences();
    _preferences.addListener(_syncPreferences);
  }

  void _syncPreferences() {
    if (!mounted) return;

    setState(() {
      notificationsEnabled = _preferences.notificationsEnabled;
      soundEnabled = _preferences.soundEnabled;
      vibrationEnabled = _preferences.vibrationEnabled;
    });
  }

  @override
  void dispose() {
    _preferences.removeListener(_syncPreferences);
    super.dispose();
  }

  String _friendlyAuthMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'Current password is incorrect.';
      case 'weak-password':
        return 'New password is too weak. Use at least 6 characters.';
      case 'requires-recent-login':
        return 'Please log in again before changing your password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!
            : 'Could not update password right now.';
    }
  }

  Future<void> _openChangePasswordSheet() async {
    if (_isChangingPassword) return;

    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              final navigator = Navigator.of(context);
              final scaffoldMessenger = ScaffoldMessenger.of(this.context);

              if (!formKey.currentState!.validate()) return;

              setModalState(() {
                errorText = null;
              });

              setState(() {
                _isChangingPassword = true;
              });

              try {
                await AuthService.instance.changePassword(
                  currentPassword: currentPasswordController.text,
                  newPassword: newPasswordController.text,
                );

                if (!mounted) return;
                navigator.pop();
                scaffoldMessenger.showSnackBar(
                  const SnackBar(
                    content: Text('Password updated successfully.'),
                  ),
                );
              } on FirebaseAuthException catch (e) {
                setModalState(() {
                  errorText = _friendlyAuthMessage(e);
                });
              } finally {
                if (mounted) {
                  setState(() {
                    _isChangingPassword = false;
                  });
                }
              }
            }

            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF111827) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : _ProfileColors.ink,
                      width: 1.3,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: _ProfileColors.ink,
                        blurRadius: 0,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF475569)
                                  : const Color(0xFFE5E7EB),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Change Password',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Update your password without leaving the app.',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: currentPasswordController,
                          obscureText: obscureCurrent,
                          decoration: InputDecoration(
                            labelText: 'Current Password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setModalState(() {
                                  obscureCurrent = !obscureCurrent;
                                });
                              },
                              icon: Icon(
                                obscureCurrent
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter your current password';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: newPasswordController,
                          obscureText: obscureNew,
                          decoration: InputDecoration(
                            labelText: 'New Password',
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setModalState(() {
                                  obscureNew = !obscureNew;
                                });
                              },
                              icon: Icon(
                                obscureNew
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter a new password';
                            }
                            if (value.length < 6) {
                              return 'Use at least 6 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: confirmPasswordController,
                          obscureText: obscureConfirm,
                          decoration: InputDecoration(
                            labelText: 'Confirm New Password',
                            prefixIcon: const Icon(
                              Icons.verified_user_outlined,
                            ),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setModalState(() {
                                  obscureConfirm = !obscureConfirm;
                                });
                              },
                              icon: Icon(
                                obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Confirm your new password';
                            }
                            if (value != newPasswordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                        if (errorText != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF3F1D1D)
                                  : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF7F1D1D)
                                    : const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: Text(
                              errorText!,
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFF991B1B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _isChangingPassword
                                    ? null
                                    : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isChangingPassword ? null : submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _ProfileColors.coral,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: _isChangingPassword
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Update'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleLogout() async {
    setState(() {
      _isLoggingOut = true;
    });

    try {
      await widget.onLogout();
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'Light';
    }
  }

  String _focusDisplay() {
    if (widget.totalFocusMinutes >= 60) {
      return '${(widget.totalFocusMinutes / 60).toStringAsFixed(1)} h';
    }
    return '${widget.totalFocusMinutes} min';
  }

  Future<void> _openThemePicker() async {
    final selectedMode = await showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF111827) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : _ProfileColors.ink,
                  width: 1.3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: _ProfileColors.ink,
                    blurRadius: 0,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF475569)
                            : const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Choose Theme',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pick how Smart Study Planner should look.',
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...[ThemeMode.light, ThemeMode.dark].map((mode) {
                    final isSelected = widget.themeMode == mode;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: mode == ThemeMode.dark
                            ? _ProfileColors.blue.withValues(alpha: 0.14)
                            : _ProfileColors.yellow.withValues(alpha: 0.22),
                        child: Icon(
                          mode == ThemeMode.light
                              ? Icons.light_mode_rounded
                              : mode == ThemeMode.dark
                              ? Icons.dark_mode_rounded
                              : Icons.brightness_auto_rounded,
                          color: mode == ThemeMode.dark
                              ? _ProfileColors.blue
                              : _ProfileColors.yellow,
                        ),
                      ),
                      title: Text(
                        _themeLabel(mode),
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        'Always use ${_themeLabel(mode).toLowerCase()} mode',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: _ProfileColors.teal,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, mode),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || selectedMode == null) return;
    widget.onThemeModeChanged(selectedMode);
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111827) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : _ProfileColors.ink,
          width: 1.3,
        ),
        boxShadow: const [
          BoxShadow(
            color: _ProfileColors.ink,
            blurRadius: 0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _preferenceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      secondary: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _ProfileColors.teal.withValues(alpha: isDark ? 0.18 : 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : _ProfileColors.ink,
            width: 1.1,
          ),
        ),
        child: Icon(icon, color: _ProfileColors.teal),
      ),
      value: value,
      activeThumbColor: _ProfileColors.coral,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      onChanged: onChanged,
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _ProfileColors.blue.withValues(alpha: isDark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : _ProfileColors.ink,
            width: 1.1,
          ),
        ),
        child: Icon(icon, color: _ProfileColors.blue),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Widget _profileStatTile({
    required String label,
    required String value,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = color.computeLuminance() < 0.45
        ? Colors.white
        : _ProfileColors.ink;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.28)
                : _ProfileColors.ink,
            width: 1.1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final email = widget.email ?? 'Student';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _ProfileColors.ink,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : _ProfileColors.ink,
                width: 1.3,
              ),
              boxShadow: const [
                BoxShadow(
                  color: _ProfileColors.coral,
                  blurRadius: 0,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      height: 58,
                      width: 58,
                      decoration: BoxDecoration(
                        color: _ProfileColors.yellow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white, width: 1.3),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: _ProfileColors.ink,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Account & Settings',
                            style: TextStyle(
                              color: Color(0xFFDADADA),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Manage account, study preferences, and progress.',
                            style: TextStyle(
                              color: Color(0xFFDADADA),
                              fontSize: 12,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _profileStatTile(
                      label: 'Tasks',
                      value: '${widget.totalTasks}',
                      color: _ProfileColors.blue,
                    ),
                    const SizedBox(width: 8),
                    _profileStatTile(
                      label: 'Done',
                      value: '${widget.completedTasks}',
                      color: _ProfileColors.teal,
                    ),
                    const SizedBox(width: 8),
                    _profileStatTile(
                      label: 'Pending',
                      value: '${widget.pendingTasks}',
                      color: _ProfileColors.yellow,
                    ),
                    const SizedBox(width: 8),
                    _profileStatTile(
                      label: 'Focus',
                      value: _focusDisplay(),
                      color: _ProfileColors.coral,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Account',
            subtitle: 'Secure access and identity settings.',
            children: [
              _menuTile(
                icon: Icons.mail_outline_rounded,
                title: 'Email',
                subtitle: email,
                trailing: const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF10B981),
                ),
              ),
              Divider(height: 18, color: theme.dividerColor),
              _menuTile(
                icon: Icons.lock_reset_rounded,
                title: 'Change Password',
                subtitle: 'Update your password directly in the app.',
                onTap: _isChangingPassword ? null : _openChangePasswordSheet,
                trailing: _isChangingPassword
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'Preferences',
            subtitle: 'Tune how the app behaves during study sessions.',
            children: [
              _menuTile(
                icon: widget.themeMode == ThemeMode.dark
                    ? Icons.dark_mode_rounded
                    : widget.themeMode == ThemeMode.light
                    ? Icons.light_mode_rounded
                    : Icons.brightness_auto_rounded,
                title: 'Theme',
                subtitle: _themeLabel(widget.themeMode),
                onTap: _openThemePicker,
              ),
              Divider(height: 12, color: theme.dividerColor),
              _preferenceTile(
                icon: Icons.notifications_active_outlined,
                title: 'Notifications',
                subtitle: 'Show reminders and session completion alerts',
                value: notificationsEnabled,
                onChanged: _preferences.setNotificationsEnabled,
              ),
              Divider(height: 12, color: theme.dividerColor),
              _preferenceTile(
                icon: Icons.volume_up_outlined,
                title: 'Sound',
                subtitle: 'Play a completion sound after focus sessions',
                value: soundEnabled,
                onChanged: _preferences.setSoundEnabled,
              ),
              Divider(height: 12, color: theme.dividerColor),
              _preferenceTile(
                icon: Icons.vibration_rounded,
                title: 'Vibration',
                subtitle: 'Use haptics or vibration when a timer finishes',
                value: vibrationEnabled,
                onChanged: _preferences.setVibrationEnabled,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionCard(
            title: 'App',
            subtitle: 'General options and support-style links.',
            children: [
              _menuTile(
                icon: Icons.info_outline_rounded,
                title: 'About Smart Study Planner',
                subtitle:
                    'Tasks, focus timer, and study insights in one place.',
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Smart Study Planner',
                    applicationVersion: '1.0.0',
                    applicationLegalese: 'Built to help students stay focused.',
                  );
                },
              ),
              Divider(height: 18, color: theme.dividerColor),
              _menuTile(
                icon: Icons.help_outline_rounded,
                title: 'Help & Tips',
                subtitle:
                    'Use Tasks to plan, Timer to focus, Analytics to review.',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Tip: Plan tasks first, then use the timer to work in focused sessions.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout_rounded),
            label: Text(_isLoggingOut ? 'Signing Out...' : 'Logout'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _ProfileColors.coral,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileColors {
  static const ink = Color(0xFF050505);
  static const coral = Color(0xFFFF654F);
  static const yellow = Color(0xFFFFC34B);
  static const teal = Color(0xFF47B8AC);
  static const blue = Color(0xFF4B7FEE);
}
