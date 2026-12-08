import 'package:parlink_representatives/domain/models/citizens.dart';

class ChatMessage {
  const ChatMessage({
    this.id,
    required this.text,
    required this.timeLabel,
    required this.fromRep,
    this.isSeen = false,
    this.seenAt,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentMime,
    this.attachmentSize,
  });

  final String? id;
  final String text;
  final String timeLabel;

  /// true = ارسال‌شده توسط نماینده/دفتر
  final bool fromRep;

  /// وضعیت دیده‌شدن پیام (سین شدن)
  final bool isSeen;

  /// زمان دیده‌شدن
  final DateTime? seenAt;

  final String? attachmentUrl;
  final String? attachmentName;
  final String? attachmentMime;
  final int? attachmentSize;

  bool get hasAttachment =>
      attachmentUrl != null && attachmentUrl!.trim().isNotEmpty;

  bool get isImageAttachment {
    final mime = (attachmentMime ?? '').toLowerCase();
    if (mime.startsWith('image/')) return true;
    final target = (attachmentUrl ?? attachmentName ?? '').toLowerCase();
    return target.endsWith('.jpg') ||
        target.endsWith('.jpeg') ||
        target.endsWith('.png') ||
        target.endsWith('.webp') ||
        target.endsWith('.gif');
  }

  ChatMessage copyWith({
    String? id,
    String? text,
    String? timeLabel,
    bool? fromRep,
    bool? isSeen,
    DateTime? seenAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      timeLabel: timeLabel ?? this.timeLabel,
      fromRep: fromRep ?? this.fromRep,
      isSeen: isSeen ?? this.isSeen,
      seenAt: seenAt ?? this.seenAt,
    );
  }
}

/// گفتگوی نماینده با یک شهروند.
class Conversation {
  const Conversation({
    required this.id,
    required this.citizen,
    required this.lastMessage,
    required this.timeLabel,
    this.unread = 0,
    this.lastMessageFromRep = false,
    this.lastMessageSeen = false,
    this.messages = const [],
  });

  final String id;
  final Citizen citizen;
  final String lastMessage;
  final String timeLabel;
  final int unread;
  final bool lastMessageFromRep;
  final bool lastMessageSeen;
  final List<ChatMessage> messages;

  Conversation copyWith({
    int? unread,
    List<ChatMessage>? messages,
    String? lastMessage,
    String? timeLabel,
    bool? lastMessageFromRep,
    bool? lastMessageSeen,
  }) {
    return Conversation(
      id: id,
      citizen: citizen,
      lastMessage: lastMessage ?? this.lastMessage,
      timeLabel: timeLabel ?? this.timeLabel,
      unread: unread ?? this.unread,
      lastMessageFromRep: lastMessageFromRep ?? this.lastMessageFromRep,
      lastMessageSeen: lastMessageSeen ?? this.lastMessageSeen,
      messages: messages ?? this.messages,
    );
  }
}
