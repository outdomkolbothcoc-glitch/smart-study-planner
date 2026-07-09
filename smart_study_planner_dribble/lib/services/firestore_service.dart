import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification_model.dart';
import '../models/study_session_model.dart';
import '../models/task_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _tasksCollection => _firestore.collection('tasks');
  CollectionReference get _sessionsCollection =>
      _firestore.collection('study_sessions');
  CollectionReference get _notificationsCollection =>
      _firestore.collection('notifications');

  Stream<List<TaskModel>> getTasks(String userId) {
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
    final doc = await _tasksCollection.add(task.toMap());
    return doc.id;
  }

  Future<void> deleteTask(String taskId) async {
    await _tasksCollection.doc(taskId).delete();
  }

  Future<void> updateTask(TaskModel task) async {
    await _tasksCollection.doc(task.id).update(task.toMap());
  }

  Stream<List<StudySessionModel>> getStudySessions(String userId) {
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
    await _sessionsCollection.add(session.toMap());
  }

  Stream<List<AppNotificationModel>> getNotifications(String userId) {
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
    await _notificationsCollection.add(notification.toMap());
  }

  Future<void> addNotificationIfAbsent({
    required String documentId,
    required AppNotificationModel notification,
  }) async {
    final doc = _notificationsCollection.doc(documentId);
    final snapshot = await doc.get();

    if (snapshot.exists) return;

    await doc.set(notification.toMap());
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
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
    final snapshot = await _notificationsCollection
        .where('userId', isEqualTo: userId)
        .get();

    final batch = _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
