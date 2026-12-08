import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';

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

  Suggestion copyWith({SuggestionStatus? status, int? votes}) {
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
    );
  }
}
