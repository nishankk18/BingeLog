<div align="center">

<img src="docs/images/icon.png" width="112" alt="BingeLog app icon">

# BingeLog

### The open-source TV, anime and movie tracker for iPhone

**Track what you watch, see what's next, and get told when new episodes land. No account, no ads, no tracking: your library stays on your phone and in your own iCloud.**

[![Stars](https://img.shields.io/github/stars/nishankk18/BingeLog?style=flat-square&logo=github&color=C77DFF)](https://github.com/nishankk18/BingeLog/stargazers)
[![CI](https://img.shields.io/github/actions/workflow/status/nishankk18/BingeLog/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/nishankk18/BingeLog/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/nishankk18/BingeLog?style=flat-square&color=C77DFF)](https://github.com/nishankk18/BingeLog/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/nishankk18/BingeLog?style=flat-square)](https://github.com/nishankk18/BingeLog/commits/main)
[![Swift](https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![iOS](https://img.shields.io/badge/iOS-18%2B-000000?style=flat-square&logo=apple&logoColor=white)](#quick-start)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen?style=flat-square)](CONTRIBUTING.md)

**[Quick start](#quick-start)** · **[Screenshots](#screenshots)** · **[Features](#features)** · **[Compare](#how-it-compares)** · **[FAQ](#faq)** · **[Roadmap](#roadmap)** · **[Report a bug](https://github.com/nishankk18/BingeLog/issues/new?template=bug_report.yml)**

</div>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/banner-dark.png">
  <img alt="BingeLog: track every show, anime and movie you watch" src="docs/images/banner-light.png">
</picture>

<div align="center">
  <img src="docs/images/demo.gif" width="320" alt="BingeLog demo: Up Next, Discover, quick add, a show page, episodes, Calendar and Stats">
  <br>
  <sub><i>Up Next → Discover → quick add → show page → episodes → Calendar → Stats</i></sub>
</div>

## Run it in four commands

```bash
brew install xcodegen
git clone https://github.com/nishankk18/BingeLog.git && cd BingeLog
cp Secrets.example.xcconfig Secrets.xcconfig   # add your free TMDB token and Apple team ID
xcodegen generate && open BingeLog.xcodeproj
```

Then press Run in Xcode. The [Quick start](#quick-start) explains each step.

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

## How it compares

Checked on 2026-12-12. Cells with a link are taken from that page; a dash means I couldn't confirm it. The unlinked rows describe how a hosted service works compared with an app that has no server.

| | **BingeLog** | Trakt | Simkl | Serializd |
|---|---|---|---|---|
| Price | Free, MIT | Free tier; VIP $5.99/month or $60/year ([App Store](https://apps.apple.com/us/app/trakt/id1514873602)) | Free tier; paid Pro and VIP ([docs](https://docs.simkl.org/how-to-use-simkl/account-and-billing/subscription-plans)) | Free ([App Store](https://apps.apple.com/us/app/id1581244120)) |
| Limits on the free plan | None | 250 watchlist items, 5 personal lists ([Trakt, 2026](https://forums.trakt.tv/t/updating-trakt-limits-for-2026/101592)) | 1,000 titles in the favourites list ([docs](https://docs.simkl.org/how-to-use-simkl/account-and-billing/subscription-plans/free)) | — |
| Ads | None | — | On the free plan ([docs](https://docs.simkl.org/how-to-use-simkl/account-and-billing/subscription-plans/pro)) | — |
| Account | None | Required | Required | Required |
| Where your history lives | Your phone and your own iCloud | Trakt's servers | Simkl's servers | Serializd's servers |
| Source code | Open | Closed | Closed | Closed |
| Reviews, friends, social feed | No | Yes | Yes | Yes |
| Android, web | No, iPhone only | Yes | Yes | — |
| Install from the App Store | **No, you build it yourself** | Yes | Yes | Yes |

Pick one of the others if you want a social feed, a web version or a one-tap install. Pick BingeLog if you want a private tracker with no limits that nobody can switch off.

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

## FAQ

<details>
<summary><b>Is it on the App Store?</b></summary>

No. Today you build it with Xcode and run it on your own iPhone. A free Apple ID is enough for the Simulator; installing on a phone with iCloud sync needs a paid Apple Developer account.
</details>

<details>
<summary><b>Why do I need my own TMDB key?</b></summary>

Show and movie data comes from TMDB, whose free API is for personal, non-commercial use, so each person who builds the app uses their own key. The key is free and takes a couple of minutes to get. It stays in a git-ignored file on your Mac.
</details>

<details>
<summary><b>Does it cost anything?</b></summary>

No. There is no paid tier, no ads and no in-app purchase.
</details>

<details>
<summary><b>Can I import my history from TV Time or Trakt?</b></summary>

Not yet. TV Time deleted its users' data when it closed, so there is nothing to import from there. To catch up quickly, add a show with <b>Watched everything</b> or <b>Watched up to season N</b>.
</details>

<details>
<summary><b>Is there an Android, iPad or web version?</b></summary>

No. It is an iPhone app. It runs on iPad in iPhone layout only.
</details>

<details>
<summary><b>What happens to my data if this project stops?</b></summary>

Nothing. The app has no server to turn off, and your library is in your phone's storage and your own iCloud. The app would keep working for as long as TMDB's API does.
</details>

## Roadmap

None of this is started and there are no dates. Vote with a 👍 on an issue, or [open a feature request](https://github.com/nishankk18/BingeLog/issues/new?template=feature_request.yml).

- A TestFlight or App Store build, so nobody needs Xcode
- Import from Trakt and from a CSV file
- Home Screen and Lock Screen widgets for Up Next
- Export your library to a file
- A proper iPad layout
- More languages

## Contributing

| I want to… | Do this |
|---|---|
| Report a bug | [Open a bug report](https://github.com/nishankk18/BingeLog/issues/new?template=bug_report.yml) |
| Suggest a feature | [Open a feature request](https://github.com/nishankk18/BingeLog/issues/new?template=feature_request.yml) |
| Ask a question | [Start a discussion](https://github.com/nishankk18/BingeLog/discussions) |
| Fix something | Read [CONTRIBUTING.md](CONTRIBUTING.md), then send a pull request |
| Report a security problem | Follow [SECURITY.md](SECURITY.md), privately |

## Status

This started as a personal app for one household and is shared as is. It is not on the App Store. iCloud sync is wired up but has had little real-world testing across devices. Bug reports and pull requests are welcome.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming availability is provided by JustWatch. Posters and artwork in the screenshots belong to their respective owners. BingeLog is not affiliated with TV Time.

## Star history

[![Star history chart](https://api.star-history.com/svg?repos=nishankk18/BingeLog&type=Date)](https://star-history.com/#nishankk18/BingeLog&Date)

## License

[MIT](LICENSE)
