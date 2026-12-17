import 'package:equatable/equatable.dart';

enum LocalNotificationType { dealAlert, system, nearby }

enum NotificationSource { local, remote }

/// Device-local Deals Alert / notification (no account required).
class LocalNotification extends Equatable {
  const LocalNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.imageUrl,
    this.offerId,
    this.href,
    required this.createdAt,
    this.read = false,
    this.dismissed = false,
    this.source = NotificationSource.local,
  });

  final String id;
  final LocalNotificationType type;
  final String title;
  final String message;
  final String? imageUrl;
  final String? offerId;
  final String? href;
  final DateTime createdAt;
  final bool read;
  final bool dismissed;
  final NotificationSource source;

  LocalNotification copyWith({
    bool? read,
    bool? dismissed,
    String? title,
    String? message,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return LocalNotification(
      id: id,
      type: type,
      title: title ?? this.title,
      message: message ?? this.message,
      imageUrl: imageUrl ?? this.imageUrl,
      offerId: offerId,
      href: href,
      createdAt: createdAt ?? this.createdAt,
      read: read ?? this.read,
      dismissed: dismissed ?? this.dismissed,
      source: source,
    );
  }

  factory LocalNotification.fromJson(Map<String, dynamic> json) {
    return LocalNotification(
      id: json['id']?.toString() ?? '',
      type: _typeFrom(json['type']?.toString()),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? json['body']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      offerId: json['offerId']?.toString(),
      href: json['href']?.toString(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      read: json['read'] == true,
      dismissed: json['dismissed'] == true,
      source:
          json['source']?.toString() == 'remote'
              ? NotificationSource.remote
              : NotificationSource.local,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': _typeTo(type),
    'title': title,
    'message': message,
    'imageUrl': imageUrl,
    'offerId': offerId,
    'href': href,
    'createdAt': createdAt.toIso8601String(),
    'read': read,
    'dismissed': dismissed,
    'source': source == NotificationSource.remote ? 'remote' : 'local',
  };

  static LocalNotificationType _typeFrom(String? raw) {
    switch (raw) {
      case 'system':
        return LocalNotificationType.system;
      case 'nearby':
        return LocalNotificationType.nearby;
      default:
        return LocalNotificationType.dealAlert;
    }
  }

  static String _typeTo(LocalNotificationType type) {
    switch (type) {
      case LocalNotificationType.system:
        return 'system';
      case LocalNotificationType.nearby:
        return 'nearby';
      case LocalNotificationType.dealAlert:
        return 'deal_alert';
    }
  }

  @override
  List<Object?> get props => [id, type, title, message, read, dismissed, createdAt];
}
