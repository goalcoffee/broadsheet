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

factory FeedItem.fromJson(Map<String, dynamic> json) => FeedItem(
        id: json['id'] ?? '',
        link: json['link'] ?? '',
        title: json['title'] ?? 'Untitled Article',
        subtitle: json['subtitle'] ?? '',
        author: json['author'] ?? 'Unknown Author',
        body: json['body'] ?? '',
        imageUrl: json['imageUrl'] ?? '',
        feed: json['feed'] ?? '',
        feedUrl: json['feedUrl'] ?? '',
        category: json['category'] ?? 'General',
        publishedAt: json['publishedAt'] != null 
            ? DateTime.parse(json['publishedAt']) 
            : DateTime.now(),
        isCached: json['isCached'] ?? true,
        cachedReadabilityBody: json['cachedReadabilityBody'] as String?, 
      );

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