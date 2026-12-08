import 'package:parlink_representatives/domain/enums.dart';
import 'package:parlink_representatives/domain/models/citizens.dart';

class SuggestionComment {
  const SuggestionComment({
    required this.author,
    required this.text,
    required this.dateLabel,
  });

  final String author;
  final String text;
  final String dateLabel;
}

/// پیشنهاد مردمی — داده نمایشی محلی.
class Suggestion {
  const Suggestion({
    required this.id,
    required this.citizen,
    required this.title,
    required this.description,
    required this.category,
    required this.dateLabel,
    required this.timeAgo,
    required this.votes,
    required this.status,
    this.comments = const [],
    this.supporters = const [],
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentMime,
    this.officialResponse,
    this.officialResponseAt,
    this.clarificationAnswer,
    this.clarificationAttachmentUrl,
    this.timeline = const [],
  });

  final String id;
  final Citizen citizen;
  final String title;
  final String description;
  final String category;
  final String dateLabel;
  final String timeAgo;
  final int votes;
  final SuggestionStatus status;
  final List<SuggestionComment> comments;
  final List<Citizen> supporters;

  final String? attachmentUrl;
  final String? attachmentName;
  final int? attachmentSize;
  final String? attachmentMime;
  final String? officialResponse;
  final String? officialResponseAt;
  final String? clarificationAnswer;
  final String? clarificationAttachmentUrl;
  final List<Map<String, dynamic>> timeline;

  Suggestion copyWith({
    SuggestionStatus? status,
    int? votes,
    String? officialResponse,
    String? officialResponseAt,
    List<Map<String, dynamic>>? timeline,
  }) {
    return Suggestion(
      id: id,
      citizen: citizen,
      title: title,
      description: description,
      category: category,
      dateLabel: dateLabel,
      timeAgo: timeAgo,
      votes: votes ?? this.votes,
      status: status ?? this.status,
      comments: comments,
      supporters: supporters,
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      attachmentMime: attachmentMime,
      officialResponse: officialResponse ?? this.officialResponse,
      officialResponseAt: officialResponseAt ?? this.officialResponseAt,
      clarificationAnswer: clarificationAnswer,
      clarificationAttachmentUrl: clarificationAttachmentUrl,
      timeline: timeline ?? this.timeline,
    );
  }
}
