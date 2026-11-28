import 'package:flutter/material.dart';
import '../../core/theme/app_semantic_colors.dart';

class CleanUpEvent {
  final bool isDemo;
  final int? participantCount;
  final String id;
  final String title;
  final String description;
  final DateTime date;
  final DateTime? endsAt;
  final String time;
  final String location;
  final String? locationCoords;
  final String organizerName;
  final int maxParticipants;
  final List<String> participants;
  final String? imageUrl;
  final EventStatus? _fixedStatus;
  final bool startedByOrganizer;

  CleanUpEvent({
    required this.id,
    this.isDemo = false,
    this.participantCount,
    required this.title,
    required this.description,
    required this.date,
    this.endsAt,
    required this.time,
    required this.location,
    this.locationCoords,
    required this.organizerName,
    required this.maxParticipants,
    List<String>? participants,
    this.imageUrl,
    EventStatus? status,
    this.startedByOrganizer = false,
  }) : participants = participants ?? [],
       _fixedStatus = status;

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
      endsAt: DateTime.tryParse(
        (json['ends_at'] ?? json['endsAt'] ?? '').toString(),
      ),
      status: json['status'] == 'completed' ? EventStatus.completed : null,
      startedByOrganizer: json['status'] == 'ongoing',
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

  EventStatus get status {
    if (_fixedStatus case final fixed?) return fixed;
    final now = DateTime.now();
    final end = endsAt ?? date.add(const Duration(hours: 4));
    if (!now.isBefore(end)) return EventStatus.completed;
    if (startedByOrganizer || !now.isBefore(date)) return EventStatus.ongoing;
    return EventStatus.upcoming;
  }

  CleanUpEvent copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? date,
    DateTime? endsAt,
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
      endsAt: endsAt ?? this.endsAt,
      time: time ?? this.time,
      location: location ?? this.location,
      locationCoords: locationCoords ?? this.locationCoords,
      organizerName: organizerName ?? this.organizerName,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      participants: participants ?? this.participants,
      imageUrl: imageUrl ?? this.imageUrl,
      status: status ?? _fixedStatus,
      startedByOrganizer: startedByOrganizer,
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
        return AppSemanticColors.light.warning;
      case EventStatus.ongoing:
        return AppSemanticColors.light.success;
      case EventStatus.completed:
        return AppSemanticColors.light.textMuted;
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
