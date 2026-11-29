import 'package:equatable/equatable.dart';

class PushNotificationItem extends Equatable {
  const PushNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    this.deepLink,
    this.sentAt,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String? deepLink;
  final DateTime? sentAt;
  final bool read;

  factory PushNotificationItem.fromJson(Map<String, dynamic> json) {
    return PushNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      deepLink: json['deepLink']?.toString(),
      sentAt:
          json['sentAt'] != null
              ? DateTime.tryParse(json['sentAt'].toString())
              : null,
      read: json['read'] == true,
    );
  }

  @override
  List<Object?> get props => [id, title, body, imageUrl, deepLink, sentAt, read];
}
