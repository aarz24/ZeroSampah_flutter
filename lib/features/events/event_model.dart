import 'package:flutter/material.dart';

class CleanUpEvent {
  final bool isDemo;
  final int? participantCount;
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final String time;
  final String location;
  final String? locationCoords;
  final String organizerName;
  final int maxParticipants;
  final List<String> participants;
  final String? imageUrl;
  final EventStatus status;

  CleanUpEvent({
    required this.id,
    this.isDemo = false,
    this.participantCount,
    required this.title,
    required this.description,
    required this.date,
    required this.time,
    required this.location,
    this.locationCoords,
    required this.organizerName,
    required this.maxParticipants,
    List<String>? participants,
    this.imageUrl,
    EventStatus? status,
  }) : participants = participants ?? [],
       status = status ?? _calculateStatus(date);

  /// Parses an event from the backend's `/api/events` JSON response.
  /// Handles common field-name variations gracefully.
  factory CleanUpEvent.fromJson(Map<String, dynamic> json) {
    DateTime parseDate() {
      final dateStr =
          json['starts_at']?.toString() ??
          json['date']?.toString() ??
          json['eventDate']?.toString();
      if (dateStr != null) {
        return DateTime.tryParse(dateStr) ?? DateTime.now();
      }
      final ts = json['dateTimestamp'];
      if (ts is num) {
        return DateTime.fromMillisecondsSinceEpoch(ts.toInt());
      }
      return DateTime.now();
    }

    return CleanUpEvent(
      isDemo: json['is_demo'] == true,
      participantCount: (json['participant_count'] as num?)?.toInt(),
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      date: parseDate(),
      time: json['time']?.toString() ?? json['eventTime']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      locationCoords:
          json['locationCoords']?.toString() ?? json['coordinates']?.toString(),
      organizerName:
          json['organizerName']?.toString() ??
          json['organizer']?.toString() ??
          'Komunitas ZeroSampah',
      maxParticipants:
          (json['max_participants'] as num?)?.toInt() ??
          (json['maxParticipants'] as num?)?.toInt() ??
          (json['capacity'] as num?)?.toInt() ??
          50,
      participants:
          (json['participants'] as List<dynamic>?)
              ?.map((p) => p.toString())
              .toList() ??
          [],
      imageUrl: json['imageUrl']?.toString() ?? json['image']?.toString(),
    );
  }

  int get currentParticipants => participantCount ?? participants.length;
  bool get isFull => currentParticipants >= maxParticipants;

  bool isJoined(String userId) => participants.contains(userId);

  static EventStatus _calculateStatus(DateTime date) {
    final now = DateTime.now();
    final eventEnd = date.add(const Duration(hours: 4));
    if (now.isBefore(date)) return EventStatus.upcoming;
    if (now.isAfter(eventEnd)) return EventStatus.completed;
    return EventStatus.ongoing;
  }

  CleanUpEvent copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? date,
    String? time,
    String? location,
    String? locationCoords,
    String? organizerName,
    int? maxParticipants,
    List<String>? participants,
    int? participantCount,
    String? imageUrl,
    EventStatus? status,
  }) {
    return CleanUpEvent(
      id: id ?? this.id,
      isDemo: isDemo,
      participantCount: participantCount ?? this.participantCount,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
      time: time ?? this.time,
      location: location ?? this.location,
      locationCoords: locationCoords ?? this.locationCoords,
      organizerName: organizerName ?? this.organizerName,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      participants: participants ?? this.participants,
      imageUrl: imageUrl ?? this.imageUrl,
      status: status ?? this.status,
    );
  }

  IconData get statusIcon {
    switch (status) {
      case EventStatus.upcoming:
        return Icons.schedule;
      case EventStatus.ongoing:
        return Icons.play_circle_fill;
      case EventStatus.completed:
        return Icons.check_circle;
    }
  }

  Color get statusColor {
    switch (status) {
      case EventStatus.upcoming:
        return Colors.orange;
      case EventStatus.ongoing:
        return Colors.green;
      case EventStatus.completed:
        return Colors.grey;
    }
  }

  String get statusLabel {
    switch (status) {
      case EventStatus.upcoming:
        return 'Mendatang';
      case EventStatus.ongoing:
        return 'Berlangsung';
      case EventStatus.completed:
        return 'Selesai';
    }
  }
}

enum EventStatus { upcoming, ongoing, completed }
