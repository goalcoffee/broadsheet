enum ReadingMode {
  feed,
  reader,
  browser,
}

class FeedSource {
  final String id;
  final String url;
  final String title;
  final String category;
  final ReadingMode readingMode;

  FeedSource({
    required this.id,
    required this.url,
    required this.title,
    required this.category,
    this.readingMode = ReadingMode.feed,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'title': title,
    'category': category,
    'readingMode': readingMode.name,
  };

  FeedSource copyWith({
    String? id,
    String? title,
    String? url,
    String? category,
    ReadingMode? readingMode,
  }) {
    return FeedSource(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      category: category ?? this.category,
      readingMode: readingMode ?? this.readingMode,
    );
  }

  factory FeedSource.fromJson(Map<String, dynamic> json) {
    ReadingMode resolvedMode = ReadingMode.feed;
    final rawMode = json['readingMode'];

    if (rawMode is String) {
      resolvedMode = ReadingMode.values.firstWhere(
        (e) => e.name == rawMode,
        orElse: () => ReadingMode.feed,
      );
    } else if (rawMode is int && rawMode >= 0 && rawMode < ReadingMode.values.length) {
      resolvedMode = ReadingMode.values[rawMode];
    }

    return FeedSource(
      id: json['id'] ?? '',
      url: json['url'] ?? '',
      title: json['title'] ?? 'Untitled Feed',
      category: json['category'] ?? 'News',
      readingMode: resolvedMode,
    );
  }
}