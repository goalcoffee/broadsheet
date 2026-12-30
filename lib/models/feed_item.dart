class FeedItem {
  final String id;
  final String link;
  final String title;
  final String subtitle;
  final String author;
  final String body;
  final String imageUrl;
  final String feed;
  final String feedUrl;
  final String category;
  final DateTime publishedAt;
  final bool isCached;
  final String? cachedReadabilityBody;

  FeedItem({
    required this.id,
    required this.link,
    required this.title,
    required this.subtitle,
    required this.author,
    required this.body,
    required this.imageUrl,
    required this.feed,
    required this.feedUrl,
    required this.category,
    required this.publishedAt,
    required this.isCached,
    this.cachedReadabilityBody,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'link': link,
        'title': title,
        'subtitle': subtitle,
        'author': author,
        'body': body,
        'imageUrl': imageUrl,
        'feed': feed,
        'feedUrl': feedUrl,
        'category': category,
        'publishedAt': publishedAt.toIso8601String(),
        'isCached': isCached,
        'cachedReadabilityBody': cachedReadabilityBody,
      };

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    final rawDate = json['publishedAt'];
    final parsedDate = rawDate is String
        ? DateTime.tryParse(rawDate)
        : (rawDate is DateTime ? rawDate : null);

    return FeedItem(
      id: json['id']?.toString() ?? '',
      link: json['link']?.toString() ?? '',
      title: (json['title'] is String && (json['title'] as String).isNotEmpty)
          ? json['title'] as String
          : 'Untitled Article',
      subtitle: json['subtitle']?.toString() ?? '',
      author: (json['author'] is String && (json['author'] as String).isNotEmpty)
          ? json['author'] as String
          : 'Unknown Author',
      body: json['body']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      feed: json['feed']?.toString() ?? '',
      feedUrl: json['feedUrl']?.toString() ?? '',
      category:
          (json['category'] is String && (json['category'] as String).isNotEmpty)
              ? json['category'] as String
              : 'General',
      publishedAt: parsedDate ?? DateTime.now(),
      isCached: json['isCached'] is bool ? json['isCached'] as bool : true,
      cachedReadabilityBody: json['cachedReadabilityBody'] as String?,
    );
  }

  FeedItem copyWith({
    String? id,
    String? link,
    String? title,
    String? subtitle,
    String? author,
    String? body,
    String? imageUrl,
    String? feed,
    String? feedUrl,
    String? category,
    DateTime? publishedAt,
    bool? isCached,
    String? cachedReadabilityBody,
  }) {
    return FeedItem(
      id: id ?? this.id,
      link: link ?? this.link,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      author: author ?? this.author,
      body: body ?? this.body,
      imageUrl: imageUrl ?? this.imageUrl,
      feed: feed ?? this.feed,
      feedUrl: feedUrl ?? this.feedUrl,
      category: category ?? this.category,
      publishedAt: publishedAt ?? this.publishedAt,
      isCached: isCached ?? this.isCached,
      cachedReadabilityBody: cachedReadabilityBody ?? this.cachedReadabilityBody,
    );
  }
}