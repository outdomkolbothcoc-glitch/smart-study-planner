import 'dart:convert';

import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../models/app_notification_model.dart';
import '../models/study_session_model.dart';
import '../services/app_preference_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import 'task_list_screen.dart';
import 'focus_timer_screen.dart';
import 'analytics_screen.dart';
import 'profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;
  late final Widget _focusTimerPage;

  final AuthService authService = AuthService.instance;
  final FirestoreService firestoreService = FirestoreService();
  final Set<String> _overdueNotifiedTaskKeys = {};
  final Set<String> _pendingNotificationKeys = {};
  final Map<String, DateTime> _recentNotificationTimes = {};

  @override
  void initState() {
    super.initState();
    _focusTimerPage = FocusTimerScreen(
      key: const PageStorageKey('focus-timer-page'),
      onSessionCompleted: addFocusMinutes,
    );
  }

  Future<void> addNotification(String title, String message) async {
    if (!AppPreferenceService.instance.notificationsEnabled) return;

    final user = authService.getCurrentUser();
    if (user == null) return;

    final notificationKey = '${user.uid}|$title|$message';
    final now = DateTime.now();
    final recentTime = _recentNotificationTimes[notificationKey];

    if (_pendingNotificationKeys.contains(notificationKey)) return;
    if (recentTime != null && now.difference(recentTime).inSeconds < 3) {
      return;
    }

    _pendingNotificationKeys.add(notificationKey);
    _recentNotificationTimes[notificationKey] = now;
    _pruneRecentNotificationTimes(now);

    try {
      final notification = AppNotificationModel(
        id: '',
        userId: user.uid,
        title: title,
        message: message,
        time: now,
        isRead: false,
      );

      if (title == 'Task Overdue') {
        await firestoreService.addNotificationIfAbsent(
          documentId: _notificationDocumentId(notificationKey),
          notification: notification,
        );
      } else {
        await firestoreService.addNotification(notification);
      }
    } catch (e) {
      _recentNotificationTimes.remove(notificationKey);
      debugPrint('Notification save error: $e');
    } finally {
      _pendingNotificationKeys.remove(notificationKey);
    }
  }

  void _pruneRecentNotificationTimes(DateTime now) {
    _recentNotificationTimes.removeWhere((_, time) {
      return now.difference(time).inSeconds >= 3;
    });
  }

  String _notificationDocumentId(String key) {
    return base64Url.encode(utf8.encode(key)).replaceAll('=', '');
  }

  Future<void> addTask(TaskModel task) async {
    final taskId = await firestoreService.addTask(task);
    await _scheduleTaskReminder(task.copyWith(id: taskId));
  }

  Future<void> updateTask(TaskModel task) async {
    await firestoreService.updateTask(task);
    if (task.isCompleted) {
      await NotificationService.instance.cancelTaskDeadlineReminder(task.id);
    } else {
      await _scheduleTaskReminder(task);
    }
  }

  Future<void> toggleTaskStatus(TaskModel task) async {
    final updatedTask = task.copyWith(isCompleted: !task.isCompleted);
    await firestoreService.updateTask(updatedTask);
    if (updatedTask.isCompleted) {
      await NotificationService.instance.cancelTaskDeadlineReminder(task.id);
    } else {
      await _scheduleTaskReminder(updatedTask);
    }
  }

  Future<void> deleteTask(String taskId) async {
    await firestoreService.deleteTask(taskId);
    await NotificationService.instance.cancelTaskDeadlineReminder(taskId);
  }

  Future<void> _scheduleTaskReminder(TaskModel task) async {
    if (!AppPreferenceService.instance.notificationsEnabled) return;
    if (task.isCompleted) return;

    await NotificationService.instance.scheduleTaskDeadlineReminder(
      taskId: task.id,
      title: task.title,
      deadline: task.deadline,
    );
  }

  Future<void> addFocusMinutes(int seconds) async {
    final user = authService.getCurrentUser();
    if (user == null) return;
    final minutes = (seconds / 60).ceil().clamp(1, 24 * 60);
    final durationLabel = _formatDurationLabel(seconds);

    await firestoreService.addStudySession(
      StudySessionModel(
        id: '',
        userId: user.uid,
        focusMinutes: minutes,
        focusSeconds: seconds,
        completedAt: DateTime.now(),
      ),
    );

    await addNotification(
      'Focus Complete',
      'You completed a $durationLabel focus session.',
    );
  }

  String _formatDurationLabel(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    final parts = <String>[];

    if (hours > 0) {
      parts.add(hours == 1 ? '1 hr' : '$hours hr');
    }
    if (minutes > 0) {
      parts.add(minutes == 1 ? '1 min' : '$minutes min');
    }
    if (remainingSeconds > 0 || parts.isEmpty) {
      parts.add(remainingSeconds == 1 ? '1 sec' : '$remainingSeconds sec');
    }

    return parts.join(' ');
  }

  Future<void> logout() async {
    await authService.logout();
  }

  bool _isOverdue(TaskModel task) {
    if (task.isCompleted) return false;
    return task.deadline.isBefore(DateTime.now());
  }

  bool shouldNotifyOverdueTask(TaskModel task) {
    final taskKey = _overdueNotificationKey(task);

    if (!_isOverdue(task)) {
      _overdueNotifiedTaskKeys.remove(taskKey);
      return false;
    }

    return _overdueNotifiedTaskKeys.add(taskKey);
  }

  String _overdueNotificationKey(TaskModel task) {
    if (task.id.isNotEmpty) return task.id;
    return '${task.userId}|${task.title}|${task.deadline.toIso8601String()}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const paper = Color(0xFFF8F8F8);
    const ink = Color(0xFF050505);
    const coral = Color(0xFFFF654F);
    const yellow = Color(0xFFEAB84B);
    final shellSurface = isDark ? const Color(0xFF111827) : paper;
    final navSurface = isDark ? const Color(0xFF111827) : Colors.white;
    final mutedText = isDark ? const Color(0xFF94A3B8) : Colors.black54;

    return StreamBuilder<AppAuthUser?>(
      stream: authService.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final currentUser = authSnapshot.data;

        if (currentUser == null) {
          return const Scaffold(body: Center(child: Text('No user logged in')));
        }

        final titles = ['My Tasks', 'Focus Timer', 'Analytics', 'Profile'];

        return StreamBuilder<List<TaskModel>>(
          stream: firestoreService.getTasks(currentUser.uid),
          builder: (context, snapshot) {
            final tasks = snapshot.data ?? [];

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Scaffold(
                body: Center(child: Text('Error: ${snapshot.error}')),
              );
            }

            final completedTasks = tasks
                .where((task) => task.isCompleted)
                .length;
            final pendingTasks = tasks.length - completedTasks;

            return StreamBuilder<List<StudySessionModel>>(
              stream: firestoreService.getStudySessions(currentUser.uid),
              builder: (context, sessionSnapshot) {
                final sessions = sessionSnapshot.data ?? [];
                final totalFocusMinutes = sessions.fold<int>(
                  0,
                  (total, session) => total + session.focusMinutes,
                );

                if (sessionSnapshot.hasError) {
                  return Scaffold(
                    body: Center(
                      child: Text(
                        'Study session error: ${sessionSnapshot.error}',
                      ),
                    ),
                  );
                }

                final pages = [
                  TaskListScreen(
                    tasks: tasks,
                    userId: currentUser.uid,
                    onAddTask: addTask,
                    onUpdateTask: updateTask,
                    onToggleTaskStatus: toggleTaskStatus,
                    onDeleteTask: deleteTask,
                    onNotify: addNotification,
                    shouldNotifyOverdueTask: shouldNotifyOverdueTask,
                  ),
                  _focusTimerPage,
                  AnalyticsScreen(
                    tasks: tasks,
                    studySessions: sessions,
                    totalFocusMinutes: totalFocusMinutes,
                  ),
                  ProfileScreen(
                    email: currentUser.email,
                    totalTasks: tasks.length,
                    completedTasks: completedTasks,
                    pendingTasks: pendingTasks,
                    totalFocusMinutes: totalFocusMinutes,
                    themeMode: widget.themeMode,
                    onThemeModeChanged: widget.onThemeModeChanged,
                    onLogout: logout,
                  ),
                ];

                return StreamBuilder<List<AppNotificationModel>>(
                  stream: firestoreService.getNotifications(currentUser.uid),
                  builder: (context, notifSnapshot) {
                    final notifications = notifSnapshot.data ?? [];

                    if (notifSnapshot.hasError) {
                      return Scaffold(
                        body: Center(
                          child: Text(
                            'Notification error: ${notifSnapshot.error}',
                          ),
                        ),
                      );
                    }

                    final unreadCount = notifications
                        .where((n) => !n.isRead)
                        .length;

                    return Scaffold(
                      backgroundColor: shellSurface,
                      body: Container(
                        color: shellSurface,
                        child: Column(
                          children: [
                            SafeArea(
                              bottom: false,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  22,
                                  12,
                                  22,
                                  10,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: ink,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: ink,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Transform.translate(
                                            offset: const Offset(-4, -3),
                                            child: const Icon(
                                              Icons.bookmark_rounded,
                                              color: yellow,
                                              size: 24,
                                            ),
                                          ),
                                          Transform.translate(
                                            offset: const Offset(5, 5),
                                            child: const Icon(
                                              Icons.edit_rounded,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        child: Column(
                                          key: ValueKey(selectedIndex),
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              titles[selectedIndex],
                                              style: TextStyle(
                                                color: isDark
                                                    ? Colors.white
                                                    : ink,
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            Text(
                                              currentUser.email ?? 'Student',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: mutedText,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        _DribbbleIconButton(
                                          icon:
                                              Icons.notifications_none_rounded,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => NotificationScreen(
                                                  userId: currentUser.uid,
                                                  notifications: notifications,
                                                  onClearAll: () async {
                                                    await firestoreService
                                                        .clearAllNotifications(
                                                          currentUser.uid,
                                                        );
                                                  },
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        if (unreadCount > 0)
                                          Positioned(
                                            right: -3,
                                            top: -3,
                                            child: Container(
                                              padding: const EdgeInsets.all(5),
                                              constraints: const BoxConstraints(
                                                minWidth: 18,
                                                minHeight: 18,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: coral,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                unreadCount > 99
                                                    ? '99+'
                                                    : unreadCount.toString(),
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                color: shellSurface,
                                child: IndexedStack(
                                  index: selectedIndex,
                                  children: pages,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      bottomNavigationBar: Container(
                        decoration: BoxDecoration(
                          color: navSurface,
                          border: Border(
                            top: BorderSide(
                              color: isDark ? Colors.white12 : ink,
                            ),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          minimum: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          child: TweenAnimationBuilder<double>(
                            duration: const Duration(milliseconds: 380),
                            tween: Tween<double>(begin: 0.96, end: 1),
                            curve: Curves.easeOut,
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: child,
                              );
                            },
                            child: BottomNavigationBar(
                              currentIndex: selectedIndex,
                              onTap: (index) {
                                setState(() {
                                  selectedIndex = index;
                                });
                              },
                              backgroundColor: navSurface,
                              elevation: 0,
                              type: BottomNavigationBarType.fixed,
                              selectedItemColor: coral,
                              unselectedItemColor: isDark
                                  ? const Color(0xFF94A3B8)
                                  : coral.withAlpha(150),
                              selectedLabelStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              items: const [
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.view_list_outlined),
                                  activeIcon: Icon(Icons.view_list_rounded),
                                  label: 'Tasks',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.hourglass_bottom_outlined),
                                  activeIcon: Icon(
                                    Icons.hourglass_bottom_rounded,
                                  ),
                                  label: 'Focus',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.insights_outlined),
                                  activeIcon: Icon(Icons.insights_rounded),
                                  label: 'Stats',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.account_circle_outlined),
                                  activeIcon: Icon(
                                    Icons.account_circle_rounded,
                                  ),
                                  label: 'Profile',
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
          },
        );
      },
    );
  }
}

class _DribbbleIconButton extends StatelessWidget {
  const _DribbbleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF1F1F1),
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
            color: isDark ? Colors.white : const Color(0xFF050505),
          ),
        ),
      ),
    );
  }
}

class NotificationScreen extends StatefulWidget {
  final String userId;
  final List<AppNotificationModel> notifications;
  final Future<void> Function() onClearAll;

  const NotificationScreen({
    super.key,
    required this.userId,
    required this.notifications,
    required this.onClearAll,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isClearing = false;

  @override
  void initState() {
    super.initState();
    FirestoreService().markAllNotificationsAsRead(widget.userId);
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();

    final isToday =
        dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day;

    if (isToday) return 'Today';

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  Future<void> _handleClearAll() async {
    if (_isClearing) return;

    setState(() {
      _isClearing = true;
    });

    await widget.onClearAll();

    if (!mounted) return;

    setState(() {
      _isClearing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const ink = Color(0xFF050505);
    const coral = Color(0xFFFF654F);
    const yellow = Color(0xFFFFC34B);
    const teal = Color(0xFF47B8AC);
    const blue = Color(0xFF4B7FEE);
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : ink;
    final mutedText = isDark ? const Color(0xFF94A3B8) : Colors.black54;
    final primaryText = theme.colorScheme.onSurface;

    return StreamBuilder<List<AppNotificationModel>>(
      stream: FirestoreService().getNotifications(widget.userId),
      initialData: widget.notifications,
      builder: (context, snapshot) {
        final notifications = snapshot.data ?? [];

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            foregroundColor: primaryText,
            title: const Text(
              'Notifications',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            actions: [
              TextButton(
                onPressed: _isClearing ? null : _handleClearAll,
                child: Text(
                  _isClearing ? 'Clearing...' : 'Clear All',
                  style: const TextStyle(
                    color: coral,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          body: notifications.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: cardBorder, width: 1.3),
                        boxShadow: const [
                          BoxShadow(
                            color: ink,
                            blurRadius: 0,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: yellow,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: ink, width: 1.1),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No notifications yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: primaryText,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Task updates and timer alerts will appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: mutedText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final notification = notifications[index];

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: ink,
                            blurRadius: 0,
                            offset: Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: notification.isRead ? cardBorder : coral,
                          width: notification.isRead ? 1.3 : 1.6,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color:
                                  notification.title.toLowerCase().contains(
                                    'focus',
                                  )
                                  ? teal.withValues(alpha: isDark ? 0.2 : 0.14)
                                  : notification.title.toLowerCase().contains(
                                      'overdue',
                                    )
                                  ? coral.withValues(alpha: isDark ? 0.2 : 0.14)
                                  : blue.withValues(alpha: isDark ? 0.2 : 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark ? const Color(0xFF334155) : ink,
                                width: 1.1,
                              ),
                            ),
                            child: Icon(
                              notification.title.toLowerCase().contains('focus')
                                  ? Icons.timer_rounded
                                  : notification.title.toLowerCase().contains(
                                      'overdue',
                                    )
                                  ? Icons.warning_amber_rounded
                                  : Icons.notifications_active_rounded,
                              color:
                                  notification.title.toLowerCase().contains(
                                    'focus',
                                  )
                                  ? teal
                                  : notification.title.toLowerCase().contains(
                                      'overdue',
                                    )
                                  ? coral
                                  : blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  notification.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: primaryText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  notification.message,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${_formatDate(notification.time)} • ${_formatTime(notification.time)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: mutedText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!notification.isRead)
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: const BoxDecoration(
                                color: coral,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
