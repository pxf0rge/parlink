class NetworkRoom {
  const NetworkRoom({
    required this.id,
    required this.provinceId,
    required this.provinceName,
    required this.title,
  });

  factory NetworkRoom.fromJson(Map<String, dynamic> json) {
    return NetworkRoom(
      id: _asInt(json['id']),
      provinceId: _asInt(json['provinceId']),
      provinceName: json['provinceName'] as String? ?? '',
      title: json['title'] as String? ?? '',
    );
  }

  final int id;
  final int provinceId;
  final String provinceName;
  final String title;
}

class NetworkAuthor {
  const NetworkAuthor({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.displayName,
    this.cityName,
    this.avatarUrl,
  });

  factory NetworkAuthor.fromJson(Map<String, dynamic> json) {
    return NetworkAuthor(
      id: _asInt(json['id']),
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      cityName: json['cityName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }

  final int id;
  final String firstName;
  final String lastName;
  final String displayName;
  final String? cityName;
  final String? avatarUrl;
}

class NetworkReplyPreview {
  const NetworkReplyPreview({
    required this.id,
    required this.type,
    required this.authorDisplayName,
    this.body,
  });

  factory NetworkReplyPreview.fromJson(Map<String, dynamic> json) {
    return NetworkReplyPreview(
      id: _asInt(json['id']),
      type: json['type'] as String? ?? 'text',
      authorDisplayName: json['authorDisplayName'] as String? ?? '',
      body: json['body'] as String?,
    );
  }

  final int id;
  final String type;
  final String authorDisplayName;
  final String? body;
}

class NetworkPollOption {
  const NetworkPollOption({
    required this.id,
    required this.label,
    required this.voteCount,
  });

  factory NetworkPollOption.fromJson(Map<String, dynamic> json) {
    return NetworkPollOption(
      id: _asInt(json['id']),
      label: json['label'] as String? ?? '',
      voteCount: _asInt(json['voteCount']),
    );
  }

  final int id;
  final String label;
  final int voteCount;
}

class NetworkPollData {
  const NetworkPollData({
    required this.id,
    required this.question,
    required this.options,
    required this.totalVotes,
    this.myOptionId,
  });

  factory NetworkPollData.fromJson(Map<String, dynamic> json) {
    return NetworkPollData(
      id: _asInt(json['id']),
      question: json['question'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => NetworkPollOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalVotes: _asInt(json['totalVotes']),
      myOptionId: json['myOptionId'] == null ? null : _asInt(json['myOptionId']),
    );
  }

  final int id;
  final String question;
  final List<NetworkPollOption> options;
  final int totalVotes;
  final int? myOptionId;
}

class NetworkSuggestionData {
  const NetworkSuggestionData({
    required this.id,
    required this.title,
    required this.description,
    required this.suggestionType,
    required this.authorName,
  });

  factory NetworkSuggestionData.fromJson(Map<String, dynamic> json) {
    return NetworkSuggestionData(
      id: _asInt(json['id']),
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      suggestionType: json['suggestionType'] as String? ?? '',
      authorName: json['authorName'] as String? ?? '',
    );
  }

  final int id;
  final String title;
  final String description;
  final String suggestionType;
  final String authorName;
}

class NetworkMessage {
  const NetworkMessage({
    required this.id,
    required this.roomId,
    required this.type,
    required this.createdAt,
    required this.isMine,
    required this.author,
    required this.likeCount,
    required this.dislikeCount,
    this.body,
    this.imageUrl,
    this.replyToId,
    this.myReaction,
    this.replyTo,
    this.poll,
    this.suggestion,
  });

  factory NetworkMessage.fromJson(Map<String, dynamic> json) {
    return NetworkMessage(
      id: _asInt(json['id']),
      roomId: _asInt(json['roomId']),
      type: json['type'] as String? ?? 'text',
      body: json['body'] as String?,
      imageUrl: json['imageUrl'] as String?,
      replyToId: json['replyToId'] == null ? null : _asInt(json['replyToId']),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isMine: json['isMine'] == true,
      author: NetworkAuthor.fromJson(
        json['author'] as Map<String, dynamic>? ?? {},
      ),
      likeCount: _asInt(json['likeCount']),
      dislikeCount: _asInt(json['dislikeCount']),
      myReaction: json['myReaction'] as String?,
      replyTo: json['replyTo'] is Map<String, dynamic>
          ? NetworkReplyPreview.fromJson(json['replyTo'] as Map<String, dynamic>)
          : null,
      poll: json['poll'] is Map<String, dynamic>
          ? NetworkPollData.fromJson(json['poll'] as Map<String, dynamic>)
          : null,
      suggestion: json['suggestion'] is Map<String, dynamic>
          ? NetworkSuggestionData.fromJson(
              json['suggestion'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  final int id;
  final int roomId;
  final String type;
  final String? body;
  final String? imageUrl;
  final int? replyToId;
  final DateTime createdAt;
  final bool isMine;
  final NetworkAuthor author;
  final int likeCount;
  final int dislikeCount;
  final String? myReaction;
  final NetworkReplyPreview? replyTo;
  final NetworkPollData? poll;
  final NetworkSuggestionData? suggestion;

  NetworkMessage copyWith({
    int? likeCount,
    int? dislikeCount,
    String? myReaction,
    bool clearMyReaction = false,
    NetworkPollData? poll,
  }) {
    return NetworkMessage(
      id: id,
      roomId: roomId,
      type: type,
      body: body,
      imageUrl: imageUrl,
      replyToId: replyToId,
      createdAt: createdAt,
      isMine: isMine,
      author: author,
      likeCount: likeCount ?? this.likeCount,
      dislikeCount: dislikeCount ?? this.dislikeCount,
      myReaction: clearMyReaction ? null : (myReaction ?? this.myReaction),
      replyTo: replyTo,
      poll: poll ?? this.poll,
      suggestion: suggestion,
    );
  }
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
