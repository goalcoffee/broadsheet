import '../../models/feed_source.dart';

/// A curated open or public-domain RSS feed offered as an optional starter
/// subscription during first-run onboarding.
class StarterFeed {
  final String id;
  final String title;
  final String url;
  final String category;
  final String description;
  final String licenseLabel;
  final String suggestedLayout;
  final bool selectedByDefault;

  const StarterFeed({
    required this.id,
    required this.title,
    required this.url,
    required this.category,
    required this.description,
    required this.licenseLabel,
    required this.suggestedLayout,
    required this.selectedByDefault,
  });

  FeedSource toFeedSource() => FeedSource(
    id: id,
    url: url,
    title: title,
    category: category,
    readingMode: ReadingMode.feed,
  );
}

/// Curated open and public-domain feeds presented during onboarding so new
/// readers can choose their own starting edition without auto-subscribing to
/// proprietary news outlets.
const List<StarterFeed> kStarterFeeds = [
  StarterFeed(
    id: 'starter_nasa_news',
    title: 'NASA News Releases',
    url: 'https://www.nasa.gov/news-release/feed/',
    category: 'Science & Space',
    description: 'Official space exploration and mission announcements.',
    licenseLabel: 'Public Domain',
    suggestedLayout: 'Broadsheet',
    selectedByDefault: true,
  ),
  StarterFeed(
    id: 'starter_noaa_news',
    title: 'NOAA News',
    url: 'https://www.noaa.gov/rss.xml',
    category: 'Science & Space',
    description: 'Oceans, weather, climate, and Earth science dispatches.',
    licenseLabel: 'Public Domain',
    suggestedLayout: 'Broadsheet',
    selectedByDefault: true,
  ),
  StarterFeed(
    id: 'starter_loc_timeless',
    title: 'Library of Congress — Timeless',
    url: 'https://blogs.loc.gov/loc/feed/',
    category: 'History & Culture',
    description: 'Stories and archival treasures from the Library of Congress.',
    licenseLabel: 'Public Domain',
    suggestedLayout: 'Magazine',
    selectedByDefault: true,
  ),
  StarterFeed(
    id: 'starter_nasa_iotd',
    title: 'NASA Image of the Day',
    url: 'https://www.nasa.gov/feeds/iotd-feed/',
    category: 'Photography',
    description: 'Daily high-resolution astronomy and Earth photography.',
    licenseLabel: 'Public Domain',
    suggestedLayout: 'Gallery',
    selectedByDefault: true,
  ),
  StarterFeed(
    id: 'starter_pdr',
    title: 'The Public Domain Review',
    url: 'https://publicdomainreview.org/rss.xml',
    category: 'History & Culture',
    description:
        'Illustrated essays exploring out-of-copyright art, literature, and ideas.',
    licenseLabel: 'CC BY-SA',
    suggestedLayout: 'Magazine',
    selectedByDefault: false,
  ),
  StarterFeed(
    id: 'starter_nasa_science',
    title: 'NASA Science',
    url: 'https://science.nasa.gov/feed/',
    category: 'Science & Space',
    description:
        'Research updates across astrophysics, planets, and heliophysics.',
    licenseLabel: 'Public Domain',
    suggestedLayout: 'Broadsheet',
    selectedByDefault: false,
  ),
];
