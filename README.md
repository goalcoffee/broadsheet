# Broadsheet

**Broadsheet** is an offline-first, editorial RSS and Atom news reader built with Flutter. It fetches your subscribed feeds directly—no accounts, trackers, or third-party news APIs required—and presents them in customizable newspaper and magazine layouts.

## Features

- **Today's Edition with Per-Category Layouts**
  Choose how each news category is presented:
  - **Broadsheet** — classic lead-story feature with supporting sidebars and 3-column bottom grid
  - **Magazine** — editorial spread with hero imagery and thumbnail vignettes
  - **Gallery** — visual photo-card grid
  - **List** — clean, scannable headlines and summaries
  Sections automatically balance articles across source feeds and adjust article counts to fill complete rows without orphan gaps.
- **Flexible Reading Modes (Per Feed)**
  Configure each feed to open in **Feed Contents View**, full-text **Web Reader View** (local HTML readability extraction to Markdown with automatic fallback), or your **External Browser**, with one-tap switching inside the reader.
- **Offline-First Caching**
  Feeds, articles, and extracted reader bodies are stored locally in Hive for instant startup and offline reading, with bounded concurrent syncing and automatic cache pruning.
- **Editorial Appearance & Reading Comfort**
  - **9 WCAG-Verified Color Themes:** Espresso, Parchment, Leaf, Slate, Nord Mist, Dusk, Terracotta, Printing Press, and OLED Night
  - **5 Typography Pairings:** Literature (*Playfair Display + Merriweather*), Cozy (*Fraunces + Literata*), Modern Sans (*Plus Jakarta Sans + Source Sans 3*), Clarity (*Atkinson Hyperlegible*), and Space (*Syne + Newsreader*)
  - **In-Reader `Aa` Controls:** Adjust text size, line spacing, dark-mode image dimming, theme mode, palette, and typography live while reading
- **Portable Subscriptions (OPML)**
  Import and export your categorized feed library as standard `.opml` files.
- **Responsive Design**
  Adapts seamlessly from Android phones (navigation drawer) to tablets, foldables, and Chromebooks (collapsible navigation rail and multi-column spreads).

## Tech Stack

- **Framework:** Flutter & Dart
- **State Management:** `flutter_riverpod`
- **Local Storage:** `hive` / `hive_flutter`
- **Feed & Content Parsing:** `webfeed_plus`, `html`, `html2md`, `xml`, `flutter_markdown_plus`
- **Platform Integrations:** `url_launcher`, `share_plus`, `file_picker`

## Getting Started

### Prerequisites

- Flutter SDK (stable channel, Dart `^3.13.5`)
- Android SDK (API 36) for Android builds

### Run Locally

```bash
flutter pub get
flutter run
```

### Run Analysis & Tests

```bash
flutter analyze
flutter test
```

## Building for Android Production

Broadsheet is configured for both **Google Play (`.aab`)** and **direct `.apk`** distribution with R8 code shrinking, resource shrinking, and `key.properties`-based release signing (`applicationId`: `io.github.goalcoffee.broadsheet`).

1. **Create an upload keystore locally** (keep your `.jks` file and passwords private—never commit them):
   ```bash
   keytool -genkey -v -keystore ~/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. **Configure signing credentials:**
   Copy `android/key.properties.example` to `android/key.properties` and fill in your keystore path, alias, and passwords.
3. **Build release artifacts:**
   ```bash
   # Google Play App Bundle (.aab)
   flutter build appbundle --release

   # Direct distribution APKs (lean per-ABI splits)
   flutter build apk --release --split-per-abi
   ```
   Optional Dart symbol obfuscation:
   ```bash
   flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
   ```

## Project Structure

```text
lib/
├── core/               # Theme, HTTP client, Settings, responsive drawer & nav rail, shared widgets
├── features/
│   ├── feeds/          # Today's Edition & Category detail screens
│   ├── layouts/        # Broadsheet, Magazine, Gallery, List layouts & capacity helper
│   ├── library/        # Feed management, dialogs, RSS/Atom/OPML parsing & Riverpod state
│   └── reader/         # Article reader shell, feed view, and web readability view
├── models/             # FeedSource and FeedItem data models
└── services/           # Hive StorageBoxes, readability extraction, navigation helper
```
