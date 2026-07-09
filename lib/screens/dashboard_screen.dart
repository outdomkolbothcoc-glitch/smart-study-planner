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

    try {
      final notification = AppNotificationModel(
        id: '',
        userId: user.uid,
        title: title,
        message: message,
        time: DateTime.now(),
        isRead: false,
      );

      await firestoreService.addNotification(notification);
    } catch (e) {
      debugPrint('Notification save error: $e');
    }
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

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  Widget _miniStat(String label, String value) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.15),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Text(
        '$label: $value',
        key: ValueKey('$label-$value'),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final shellGradient = isDark
        ? const [Color(0xFF0F172A), Color(0xFF111827)]
        : const [Color(0xFFF5F3FF), Color(0xFFEEF2FF)];
    final shellSurface = isDark
        ? const Color(0xFF111827)
        : const Color(0xFFF8FAFC);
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

        final icons = [
          Icons.check_circle_outline,
          Icons.timer_outlined,
          Icons.bar_chart_outlined,
          Icons.person_outline_rounded,
        ];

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
            final overdueTasks = tasks.where((task) => _isOverdue(task)).length;
            final todayTasks = tasks
                .where((task) => _isToday(task.deadline))
                .length;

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
                      backgroundColor: theme.scaffoldBackgroundColor,
                      appBar: AppBar(
                        elevation: 0,
                        backgroundColor: Colors.transparent,
                        foregroundColor: colorScheme.onSurface,
                        title: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.05, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Row(
                            key: ValueKey(selectedIndex),
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white.withAlpha(230),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  icons[selectedIndex],
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      titles[selectedIndex],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 20,
                                      ),
                                    ),
                                    Text(
                                      currentUser.email ?? '',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          Stack(
                            children: [
                              IconButton(
                                onPressed: () {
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
                                icon: const Icon(
                                  Icons.notifications_none_rounded,
                                ),
                              ),
                              if (unreadCount > 0)
                                Positioned(
                                  right: 8,
                                  top: 8,
                                  child: IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          unreadCount > 99
                                              ? '99+'
                                              : unreadCount.toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      body: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: shellGradient,
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Column(
                          children: [
                            if (selectedIndex != 3)
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 380),
                                tween: Tween<double>(begin: 0, end: 1),
                                curve: Curves.easeOut,
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, 18 * (1 - value)),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    8,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: double.infinity,
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      10,
                                      14,
                                      10,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF5B21B6),
                                          Color(0xFF7C3AED),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x22000000),
                                          blurRadius: 18,
                                          offset: Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          currentUser.email ?? 'Student',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              _miniStat(
                                                'Total',
                                                tasks.length.toString(),
                                              ),
                                              const SizedBox(width: 18),
                                              _miniStat(
                                                'Done',
                                                completedTasks.toString(),
                                              ),
                                              const SizedBox(width: 18),
                                              _miniStat(
                                                'Pending',
                                                pendingTasks.toString(),
                                              ),
                                              const SizedBox(width: 18),
                                              _miniStat(
                                                'Today',
                                                todayTasks.toString(),
                                              ),
                                              const SizedBox(width: 18),
                                              _miniStat(
                                                'Overdue',
                                                overdueTasks.toString(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(top: 2),
                                decoration: BoxDecoration(
                                  color: shellSurface,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(28),
                                  ),
                                ),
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
                              color: isDark
                                  ? const Color(0xFF1F2937)
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          minimum: const EdgeInsets.fromLTRB(12, 8, 12, 10),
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
                              selectedItemColor: colorScheme.primary,
                              unselectedItemColor: isDark
                                  ? const Color(0xFF94A3B8)
                                  : Colors.grey,
                              selectedLabelStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              items: const [
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.check_circle_outline),
                                  activeIcon: Icon(Icons.check_circle),
                                  label: 'Tasks',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.timer_outlined),
                                  activeIcon: Icon(Icons.timer),
                                  label: 'Timer',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.bar_chart_outlined),
                                  activeIcon: Icon(Icons.bar_chart),
                                  label: 'Analytics',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.person_outline_rounded),
                                  activeIcon: Icon(Icons.person_rounded),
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
    final cardColor = isDark ? const Color(0xFF111827) : Colors.white;
    final cardBorder = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE5E7EB);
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
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              TextButton(
                onPressed: _isClearing ? null : _handleClearAll,
                child: Text(
                  _isClearing ? 'Clearing...' : 'Clear All',
                  style: const TextStyle(
                    color: Color(0xFF6D28D9),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: notifications.isEmpty
              ? Center(
                  child: Text(
                    'No notifications yet',
                    style: TextStyle(
                      fontSize: 16,
                      color: mutedText,
                      fontWeight: FontWeight.w600,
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
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                        border: Border.all(
                          color: notification.isRead
                              ? cardBorder
                              : const Color(0xFFD8B4FE),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: notification.isRead
                                  ? (isDark
                                        ? const Color(0xFF1E293B)
                                        : const Color(0xFFF3F4F6))
                                  : (isDark
                                        ? const Color(0xFF312E81)
                                        : const Color(0xFFF5F3FF)),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              notification.title.toLowerCase().contains('focus')
                                  ? Icons.timer_rounded
                                  : notification.title.toLowerCase().contains(
                                      'overdue',
                                    )
                                  ? Icons.warning_amber_rounded
                                  : Icons.notifications_active_rounded,
                              color: const Color(0xFF6D28D9),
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
                                    fontWeight: FontWeight.bold,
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
                                    fontWeight: FontWeight.w500,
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
                                color: Color(0xFFEF4444),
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
