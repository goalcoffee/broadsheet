# Broadsheet — Google Play Store Listing & Console Guide

Ready-to-paste copy, asset checks, and Play Console form answers for publishing **Broadsheet** (`io.github.goalcoffee.broadsheet`).

---

## 1. Store Listing Text

### App Name *(10 / 30 characters)*
```text
Broadsheet
```
*(Alternative with subtitle, 27 / 30 characters: `Broadsheet: RSS Feed Reader`)*

### Short Description *(79 / 80 characters)*
```text
Offline-first RSS & Atom reader with newspaper & magazine layouts. No tracking.
```

### Full Description *(1,894 / 4,000 characters)*
```text
Broadsheet is a calm, offline-first RSS and Atom reader designed for people who love great typography and want complete control over how they read.

Bring your own feeds—or start with optional open, public-domain feeds—and turn your daily reading into a clean, customizable edition. No accounts, no algorithms, no ads, and no third-party news proxies.

DESIGN YOUR FRONT PAGE
Choose how each category in Today's Edition is laid out:
• Broadsheet — classic lead story with supporting sidebars and a multi-column grid
• Magazine — editorial hero spread with visual vignettes
• Gallery — photo-forward card grid
• List — clean, scannable headlines and summaries

Sections automatically balance stories across your subscribed feeds and adapt smoothly from phones to tablets, foldables, and Chromebooks.

READ YOUR WAY (PER FEED OR PER ARTICLE)
Configure each feed's default reading mode and switch with one tap inside any article:
• Feed Contents — fast, lightweight rendering of the publisher's RSS/Atom summary
• Web Reader — 100% on-device article extraction for distraction-free long-form reading
• External Browser — open the original webpage directly whenever you prefer

BUILT FOR READING COMFORT
• 9 WCAG-verified color palettes: Espresso, Parchment, Leaf, Slate, Nord Mist, Dusk, Terracotta, Printing Press, and OLED Night
• 5 editorial typography pairings: Literature, Cozy, Modern Sans, Clarity (Atkinson Hyperlegible), and Space
• Live in-reader Aa controls for font size, line spacing, theme switching, and gentle dark-mode image dimming

OFFLINE-FIRST & PRIVATE BY DESIGN
• Articles, extracted reader views, and images are cached locally for smooth offline reading
• Import and export your categorized subscriptions, category order, and layouts via standard OPML files
• Zero accounts, zero analytics, zero ad SDKs—Broadsheet connects only to the feeds and articles you choose to read
```

### Release Notes — v1.0.0 *(260 / 500 characters)*
```text
Initial release of Broadsheet:
• Per-category Broadsheet, Magazine, Gallery, and List layouts
• 9 WCAG-verified color palettes and 5 typography pairings
• 100% on-device Web Reader & offline caching
• OPML import/export and optional public-domain starter feeds
```

---

## 2. Graphic Assets Checklist

| Asset | File / Spec | Status |
| :--- | :--- | :--- |
| **App Icon** | `store_listing/play_store_icon_512.png` (`512 × 512 px`, 32-bit RGBA PNG, 47 KB) | Ready |
| **Feature Graphic** | `store_listing/feature_graphic_1024x500.png` (`1024 × 500 px`, 24-bit RGB PNG, no alpha, 54 KB) | Ready |
| **Phone Screenshots** | Capture 4–8 screenshots (`1080 × 1920 px`, PNG/JPG, no alpha) on your phone using the open starter feeds | Capture on device |
| **Tablet Screenshots** *(optional, recommended)* | Capture 2–4 landscape screenshots on a tablet/emulator to showcase the collapsible nav rail & multi-column spreads | Optional |

### Recommended Screenshots to Capture (Using Open Public-Domain Starter Feeds)
1. **Today's Edition (Broadsheet layout)** — Espresso or Parchment Light theme with NASA & NOAA stories.
2. **Today's Edition (Magazine & Gallery layouts)** — Library of Congress + NASA Image of the Day.
3. **Article Reader + live `Aa` appearance sheet** — showing typography and calm margins.
4. **Dark Mode / OLED Night** — showing dark-mode reading comfort.
5. **Settings — 9 Color Palettes & Typography preview card**.
6. **Library & Layouts** — showing per-category layout dropdowns and drag-to-reorder categories.

---

## 3. Play Console Configuration & App Content Declarations

Use these exact values when completing the Play Console setup forms:

- **Application ID:** `io.github.goalcoffee.broadsheet`
- **Version:** `1.0.0` (`versionCode: 1`, `targetSdk: 36`)
- **Category:** `News & Magazines` *(or `Books & Reference` / `Productivity` if you prefer not to market as a news app—if using `News & Magazines`, complete the News declaration below)*
- **Public Developer Email:** `goalcoffee.dev@gmail.com`
- **Website:** `https://goalcoffee.github.io/broadsheet/`
- **Source Repository:** `https://github.com/goalcoffee/broadsheet`
- **Privacy Policy URL:** `https://goalcoffee.github.io/broadsheet/privacy.html`
- **Support / Contact URL (use the same URL in News declaration as in-app):** `https://goalcoffee.github.io/broadsheet/support.html`

### App Content Declarations Cheat Sheet
| Declaration | Answer |
| :--- | :--- |
| **Privacy policy** | `https://goalcoffee.github.io/broadsheet/privacy.html` |
| **App access** | All functionality is available without special access (no login required). |
| **Ads** | No, my app does not contain ads. |
| **Permissions** | Only `INTERNET` is declared (OPML import/export uses the system file picker—no broad storage permissions). |
| **Content rating (IARC)** | Complete questionnaire honestly (note that users can subscribe to external RSS feeds from the open web). |
| **Target audience & content** | Select **13–15, 16–17, and 18 and over** (or **18 and over**). Do **not** select under-13. |
| **News & Magazines apps** | Declare **Yes** if listed in News & Magazines. Use `https://goalcoffee.github.io/broadsheet/support.html` as the contact URL (matches the in-app *Settings → Support & Contact* link). |
| **Data safety** | **Does your app collect or share any of the required user data types?** → **No.** |
| **Advertising ID** | **No** (Broadsheet does not use Advertising ID). |
| **Government / Financial / Health** | **No** for all. |
