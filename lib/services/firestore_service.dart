import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification_model.dart';
import '../models/study_session_model.dart';
import '../models/task_model.dart';
import 'auth_service.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService.instance;

  final Map<String, List<TaskModel>> _demoTasksByUser = {};
  final Map<String, StreamController<List<TaskModel>>> _demoTaskControllers =
      {};

  final Map<String, List<StudySessionModel>> _demoSessionsByUser = {};
  final Map<String, StreamController<List<StudySessionModel>>>
  _demoSessionControllers = {};

  final Map<String, List<AppNotificationModel>> _demoNotificationsByUser = {};
  final Map<String, StreamController<List<AppNotificationModel>>>
  _demoNotificationControllers = {};

  CollectionReference get _tasksCollection => _firestore.collection('tasks');
  CollectionReference get _sessionsCollection =>
      _firestore.collection('study_sessions');
  CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  Stream<List<TaskModel>> getTasks(String userId) {
    if (_authService.isSimulatorFallbackUid(userId)) {
      _seedDemoData(userId);
      return _demoTaskStream(userId);
    }

    return _tasksCollection.where('userId', isEqualTo: userId).snapshots().map((
      snapshot,
    ) {
      final tasks = snapshot.docs.map((doc) {
        return TaskModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
      tasks.sort((a, b) => a.deadline.compareTo(b.deadline));
      return tasks;
    });
  }

  Future<String> addTask(TaskModel task) async {
    if (_authService.isSimulatorFallbackUid(task.userId)) {
      _seedDemoData(task.userId);
      final id = task.id.isEmpty ? _demoId('task') : task.id;
      _demoTasksByUser[task.userId] = [
        ..._demoTasksByUser[task.userId]!,
        task.copyWith(id: id),
      ];
      _emitTasks(task.userId);
      return id;
    }

    final doc = await _tasksCollection.add(task.toMap());
    return doc.id;
  }

  Future<void> deleteTask(String taskId) async {
    final currentUser = _authService.getCurrentUser();
    if (currentUser != null && currentUser.isSimulatorFallback) {
      _seedDemoData(currentUser.uid);
      _demoTasksByUser[currentUser.uid] = _demoTasksByUser[currentUser.uid]!
          .where((task) => task.id != taskId)
          .toList();
      _emitTasks(currentUser.uid);
      return;
    }

    await _tasksCollection.doc(taskId).delete();
  }

  Future<void> updateTask(TaskModel task) async {
    if (_authService.isSimulatorFallbackUid(task.userId)) {
      _seedDemoData(task.userId);
      final tasks = [..._demoTasksByUser[task.userId]!];
      final index = tasks.indexWhere((item) => item.id == task.id);
      if (index != -1) {
        tasks[index] = task;
      }
      _demoTasksByUser[task.userId] = tasks;
      _emitTasks(task.userId);
      return;
    }

    await _tasksCollection.doc(task.id).update(task.toMap());
  }

  Stream<List<StudySessionModel>> getStudySessions(String userId) {
    if (_authService.isSimulatorFallbackUid(userId)) {
      _seedDemoData(userId);
      return _demoSessionStream(userId);
    }

    return _sessionsCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final sessions = snapshot.docs.map((doc) {
            return StudySessionModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            );
          }).toList();
          sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));
          return sessions;
        });
  }

  Future<void> addStudySession(StudySessionModel session) async {
    if (_authService.isSimulatorFallbackUid(session.userId)) {
      _seedDemoData(session.userId);
      _demoSessionsByUser[session.userId] = [
        ..._demoSessionsByUser[session.userId]!,
        StudySessionModel(
          id: session.id.isEmpty ? _demoId('session') : session.id,
          userId: session.userId,
          focusMinutes: session.focusMinutes,
          focusSeconds: session.focusSeconds,
          completedAt: session.completedAt,
        ),
      ];
      _emitSessions(session.userId);
      return;
    }

    await _sessionsCollection.add(session.toMap());
  }

  Stream<List<AppNotificationModel>> getNotifications(String userId) {
    if (_authService.isSimulatorFallbackUid(userId)) {
      _seedDemoData(userId);
      return _demoNotificationStream(userId);
    }

    return _notificationsCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final notifications = snapshot.docs.map((doc) {
            return AppNotificationModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            );
          }).toList();
          notifications.sort((a, b) => b.time.compareTo(a.time));
          return notifications;
        });
  }

  Future<void> addNotification(AppNotificationModel notification) async {
    if (_authService.isSimulatorFallbackUid(notification.userId)) {
      _seedDemoData(notification.userId);
      _demoNotificationsByUser[notification.userId] = [
        ..._demoNotificationsByUser[notification.userId]!,
        notification.copyWith(
          id: notification.id.isEmpty
              ? _demoId('notification')
              : notification.id,
        ),
      ];
      _emitNotifications(notification.userId);
      return;
    }

    await _notificationsCollection.add(notification.toMap());
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    if (_authService.isSimulatorFallbackUid(userId)) {
      _seedDemoData(userId);
      _demoNotificationsByUser[userId] = _demoNotificationsByUser[userId]!
          .map((item) => item.copyWith(isRead: true))
          .toList();
      _emitNotifications(userId);
      return;
    }

    final snapshot = await _notificationsCollection
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  Future<void> clearAllNotifications(String userId) async {
    if (_authService.isSimulatorFallbackUid(userId)) {
      _seedDemoData(userId);
      _demoNotificationsByUser[userId] = [];
      _emitNotifications(userId);
      return;
    }

    final snapshot = await _notificationsCollection
        .where('userId', isEqualTo: userId)
        .get();

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  StreamController<List<TaskModel>> _taskController(String userId) {
    return _demoTaskControllers.putIfAbsent(
      userId,
      () => StreamController<List<TaskModel>>.broadcast(),
    );
  }

  StreamController<List<StudySessionModel>> _sessionController(String userId) {
    return _demoSessionControllers.putIfAbsent(
      userId,
      () => StreamController<List<StudySessionModel>>.broadcast(),
    );
  }

  StreamController<List<AppNotificationModel>> _notificationController(
    String userId,
  ) {
    return _demoNotificationControllers.putIfAbsent(
      userId,
      () => StreamController<List<AppNotificationModel>>.broadcast(),
    );
  }

  void _seedDemoData(String userId) {
    _demoTasksByUser.putIfAbsent(
      userId,
      () => [
        TaskModel(
          id: _demoId('task'),
          title: 'Review database normalization',
          subject: 'Database Systems',
          description: 'Summarize 1NF, 2NF, and 3NF before tomorrow.',
          deadline: DateTime.now().add(const Duration(days: 1)),
          priority: 'High',
          isCompleted: false,
          userId: userId,
        ),
        TaskModel(
          id: _demoId('task'),
          title: 'Prepare final project slides',
          subject: 'Software Engineering',
          description: 'Finish introduction and feature walkthrough slides.',
          deadline: DateTime.now().add(const Duration(days: 2)),
          priority: 'Medium',
          isCompleted: false,
          userId: userId,
        ),
        TaskModel(
          id: _demoId('task'),
          title: 'Practice analytics demo flow',
          subject: 'Final Project',
          description: 'Walk through task creation, timer, and analytics once.',
          deadline: DateTime.now().subtract(const Duration(days: 1)),
          priority: 'Low',
          isCompleted: true,
          userId: userId,
        ),
      ],
    );

    _demoSessionsByUser.putIfAbsent(
      userId,
      () => [
        StudySessionModel(
          id: _demoId('session'),
          userId: userId,
          focusMinutes: 25,
          focusSeconds: 25 * 60,
          completedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
    );

    _demoNotificationsByUser.putIfAbsent(
      userId,
      () => [
        AppNotificationModel(
          id: _demoId('notification'),
          userId: userId,
          title: 'Simulator Demo Mode',
          message:
              'Using local data because Firebase auth is blocked in simulator.',
          time: DateTime.now(),
          isRead: false,
        ),
      ],
    );
  }

  void _emitTasks(String userId) {
    _taskController(userId).add(_sortedTasks(userId));
  }

  void _emitSessions(String userId) {
    _sessionController(userId).add(_sortedSessions(userId));
  }

  void _emitNotifications(String userId) {
    _notificationController(userId).add(_sortedNotifications(userId));
  }

  Stream<List<TaskModel>> _demoTaskStream(String userId) async* {
    yield _sortedTasks(userId);
    yield* _taskController(userId).stream;
  }

  Stream<List<StudySessionModel>> _demoSessionStream(String userId) async* {
    yield _sortedSessions(userId);
    yield* _sessionController(userId).stream;
  }

  Stream<List<AppNotificationModel>> _demoNotificationStream(
    String userId,
  ) async* {
    yield _sortedNotifications(userId);
    yield* _notificationController(userId).stream;
  }

  List<TaskModel> _sortedTasks(String userId) {
    final tasks = [...?_demoTasksByUser[userId]];
    tasks.sort((a, b) => a.deadline.compareTo(b.deadline));
    return tasks;
  }

  List<StudySessionModel> _sortedSessions(String userId) {
    final sessions = [...?_demoSessionsByUser[userId]];
    sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return sessions;
  }

  List<AppNotificationModel> _sortedNotifications(String userId) {
    final notifications = [...?_demoNotificationsByUser[userId]];
    notifications.sort((a, b) => b.time.compareTo(a.time));
    return notifications;
  }

  String _demoId(String prefix) {
    final random = Random();
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(99999)}';
  }
}
