# Contributing to BingeLog

Thanks for taking the time. Bug reports, small fixes and focused features are all welcome.

## Before you start

- **Bugs:** open a [bug report](https://github.com/nishankk18/BingeLog/issues/new?template=bug_report.yml). Say what you did, what you expected and what happened, with a screenshot if it is visual.
- **Features:** open a [feature request](https://github.com/nishankk18/BingeLog/issues/new?template=feature_request.yml) before writing code, so we can agree on the shape first.
- **Security problems:** do not open an issue. Follow [SECURITY.md](SECURITY.md).

## Set up

Follow the [Quick start](README.md#quick-start). In short:

```bash
brew install xcodegen
cp Secrets.example.xcconfig Secrets.xcconfig   # then add your TMDB token and team ID
xcodegen generate && open BingeLog.xcodeproj
```

`BingeLog.xcodeproj`, `Info.plist` and the entitlements file are generated from `project.yml` and are git-ignored. Change `project.yml`, not the generated files, and run `xcodegen generate` after adding or removing a source file.

## What a good pull request looks like

- **One change per pull request.** A bug fix and a refactor are two pull requests.
- **The smallest change that fully solves it.** Reuse what is already in `Library.swift`, `Logic.swift` and `Theme.swift` before adding something new.
- **No new dependencies.** The app has none, and that is on purpose.
- **Tests pass.** Run them before you push:

  ```bash
  xcodebuild test -project BingeLog.xcodeproj -scheme BingeLog -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
  ```

- **New logic gets a test.** Anything with a branch or a calculation (next episode, stats, alert selection) belongs in `BingeLogTests`.
- **UI changes include a screenshot**, in dark mode and, if you touched colours, light mode too.
- **Never commit `Secrets.xcconfig`** or any API key.

## Where things live

| File | What it holds |
|---|---|
| `Library.swift` | Adding, syncing and marking shows, episodes and movies |
| `Logic.swift` | Next-episode, stats and alert maths (the tested part) |
| `TMDBClient.swift` | The only code that talks to the network |
| `Theme.swift`, `DetailParts.swift` | Shared colours, poster view and page pieces |
| `*View.swift` | One file per screen |

## Licence

By contributing you agree that your work is released under the [MIT licence](LICENSE).
