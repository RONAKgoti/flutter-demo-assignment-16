import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String title;
  final String category;
  final bool isDone;
  final DateTime dateTime;

  Task({
    required this.id,
    required this.title,
    required this.category,
    required this.isDone,
    required this.dateTime,
  });

  factory Task.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Task(
      id: doc.id,
      title: data['title'] ?? '',
      category: data['category'] ?? 'Work',
      isDone: data['isDone'] ?? false,
      dateTime: (data['time'] as Timestamp).toDate(),
    );
  }
}
