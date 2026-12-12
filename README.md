<div align="center">

<img src="docs/images/icon.png" width="112" alt="BingeLog app icon">

# BingeLog

### The open-source TV, anime and movie tracker for iPhone

**Track what you watch, see what's next, and get told when new episodes land. No account, no ads, no tracking: your library stays on your phone and in your own iCloud.**

[![Stars](https://img.shields.io/github/stars/nishankk18/BingeLog?style=flat-square&logo=github&color=C77DFF)](https://github.com/nishankk18/BingeLog/stargazers)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/nishankk18/BingeLog?style=flat-square)](https://github.com/nishankk18/BingeLog/commits/main)
[![Swift](https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![iOS](https://img.shields.io/badge/iOS-18%2B-000000?style=flat-square&logo=apple&logoColor=white)](#quick-start)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-SwiftData-0A84FF?style=flat-square)](#how-it-is-built)

**[Screenshots](#screenshots)** · **[Features](#features)** · **[Quick start](#quick-start)** · **[Privacy](#privacy)** · **[Report a bug](https://github.com/nishankk18/BingeLog/issues/new)**

</div>

<img src="docs/images/banner.png" alt="BingeLog: track every show, anime and movie you watch">

<div align="center">
  <img src="docs/images/demo.gif" width="320" alt="BingeLog demo: Up Next, Discover, quick add, a show page, episodes, Calendar and Stats">
  <br>
  <sub><i>Up Next → Discover → quick add → show page → episodes → Calendar → Stats</i></sub>
</div>

## Screenshots

<div align="center">
<table>
<tr>
<td><img src="docs/images/up-next.png" width="180" alt="Up Next: the next episode of each show, one tap to mark watched"></td>
<td><img src="docs/images/discover.png" width="180" alt="Discover: trending TV shows with a plus button on each poster"></td>
<td><img src="docs/images/show.png" width="180" alt="Show page: add, mark watched, where to watch, more like this"></td>
<td><img src="docs/images/calendar.png" width="180" alt="Calendar: upcoming episodes by day"></td>
<td><img src="docs/images/stats.png" width="180" alt="Stats: time watched, episodes, shows, movies and a six-month chart"></td>
</tr>
<tr>
<td align="center"><sub><b>Up Next</b></sub></td>
<td align="center"><sub><b>Discover</b></sub></td>
<td align="center"><sub><b>Show page</b></sub></td>
<td align="center"><sub><b>Calendar</b></sub></td>
<td align="center"><sub><b>Stats</b></sub></td>
</tr>
</table>
</div>

## Why BingeLog

TV Time [shut down in July 2026](https://www.macrumors.com/2026/07/02/show-tracking-app-tv-time-shutting-down/) and its users' watch histories went with it. BingeLog is a tracker that can't do that to you:

| The problem | What BingeLog does |
|---|---|
| **The service closes and your history is gone.** | There is no service. Your library is a database on your phone, synced through your own iCloud. |
| **Ads, feeds and redesigns between you and your list.** | Four tabs: Up Next, Calendar, Stats, Discover. Nothing else. |
| **You need an account to tick an episode.** | No sign-up. Install it and start adding shows. |
| **Catching up means ticking 200 episodes one by one.** | Add a show as "Watched everything" or "Watched up to season 3" in one tap. |

## Features

<table>
<tr>
<td width="50%" valign="top">

### ▶️ Up Next
- The next unwatched episode of every show you follow
- One tap to mark it watched
- Your movie watchlist on the same screen
- Progress bar per show

</td>
<td width="50%" valign="top">

### 🔎 Discover
- Trending TV, popular anime and trending movies
- Search across all three
- **+** on every poster: add it, or add it as already watched, without opening it
- "More like this" on every show and movie page

</td>
</tr>
<tr>
<td valign="top">

### 📺 Shows and movies
- Seasons, episodes, air dates and synopses
- Mark an episode, a season, everything before an episode, or the whole show
- Rewatches for episodes, shows and movies
- Where to watch in your country
- Hide synopses to avoid spoilers

</td>
<td valign="top">

### 🗓️ Calendar and alerts
- Upcoming episodes and movie releases by day
- A notification when a new episode airs or a watchlist movie comes out
- Pick the alert time, and add an early reminder
- All alerts are local to the phone

</td>
</tr>
<tr>
<td valign="top">

### 📊 Stats
- Total time watched, and this month
- Episodes, shows and movies
- Last six months as a chart
- Top genres

</td>
<td valign="top">

### 🎨 The rest
- Light and dark mode
- iCloud sync through your own account (CloudKit)
- VoiceOver labels on controls
- No third-party packages

</td>
</tr>
</table>

## Quick start

You need a Mac with Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen), and a free [TMDB](https://www.themoviedb.org/settings/api) API key. The project was built with Xcode 27.2 and targets iOS 18.

```bash
brew install xcodegen
```

```bash
git clone https://github.com/nishankk18/BingeLog.git && cd BingeLog
```

```bash
cp Secrets.example.xcconfig Secrets.xcconfig
```

Open `Secrets.xcconfig` and fill in two values:

| Key | What to put there |
|---|---|
| `TMDB_TOKEN` | Your TMDB "API Read Access Token" (themoviedb.org → Settings → API) |
| `DEVELOPMENT_TEAM` | Your Apple Developer team ID, needed for signing and iCloud |

`Secrets.xcconfig` is git-ignored, so your key never leaves your machine.

```bash
xcodegen generate && open BingeLog.xcodeproj
```

Pick a simulator or your iPhone and press Run. To install on your own phone, change `bundleIdPrefix` in `project.yml` to something of your own first, since bundle IDs are unique per developer.

### Tests

```bash
xcodebuild test -project BingeLog.xcodeproj -scheme BingeLog -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

## How it is built

| Part | Choice |
|---|---|
| UI | SwiftUI, one app target |
| Storage | SwiftData, mirrored to CloudKit |
| Show and movie data | [TMDB](https://www.themoviedb.org) v3 API through one small `URLSession` client |
| Where to watch | TMDB watch providers (JustWatch data) |
| Alerts | Local notifications scheduled from air dates |
| Charts | Swift Charts |
| Tests | Swift Testing |
| Project file | Generated by XcodeGen from `project.yml` |

The whole app is about a dozen Swift files in [`BingeLog/`](BingeLog). `Library.swift` holds adding, syncing and marking; `Logic.swift` holds next-episode and stats maths; the rest are screens.

## Privacy

BingeLog has no server, no analytics and no account. It talks to exactly two hosts:

- `api.themoviedb.org` for show, movie and where-to-watch data
- `image.tmdb.org` for posters and backdrops

Your library and watch history are stored on the device and, if you are signed in to iCloud, in your private iCloud database. Nobody else can read it, including the author.

## Status

This started as a personal app for one household and is shared as is. It is not on the App Store. iCloud sync is wired up but has had little real-world testing across devices. Bug reports and pull requests are welcome.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming availability is provided by JustWatch. Posters and artwork in the screenshots belong to their respective owners. BingeLog is not affiliated with TV Time.

## Star history

[![Star history chart](https://api.star-history.com/svg?repos=nishankk18/BingeLog&type=Date)](https://star-history.com/#nishankk18/BingeLog&Date)

## License

[MIT](LICENSE)
