import 'package:cloud_firestore/cloud_firestore.dart';

class StudySessionModel {
  final String id;
  final String userId;
  final int focusMinutes;
  final int focusSeconds;
  final DateTime completedAt;

  StudySessionModel({
    required this.id,
    required this.userId,
    required this.focusMinutes,
    this.focusSeconds = 0,
    required this.completedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'focusMinutes': focusMinutes,
      'focusSeconds': focusSeconds,
      'completedAt': Timestamp.fromDate(completedAt),
    };
  }

  factory StudySessionModel.fromMap(String id, Map<String, dynamic> map) {
    return StudySessionModel(
      id: id,
      userId: map['userId'] ?? '',
      focusMinutes: map['focusMinutes'] ?? 0,
      focusSeconds: map['focusSeconds'] ?? ((map['focusMinutes'] ?? 0) * 60),
      completedAt: (map['completedAt'] as Timestamp).toDate(),
    );
  }
}
