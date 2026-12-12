# Security

## Reporting a problem

Please report security problems privately, not as a public issue.

Use GitHub's private reporting: go to the [Security tab](https://github.com/nishankk18/BingeLog/security/advisories/new) and choose **Report a vulnerability**. Include what you found, how to reproduce it and what an attacker could do with it.

You should get a reply within a week. This is a small personal project, so there is no bounty.

## What is in scope

- Anything that exposes a user's library, watch history or iCloud data.
- Anything that leaks the TMDB token from a built app in a way the README does not already describe.
- Problems in how the app handles data returned by TMDB.

## What BingeLog stores and sends

- The library and watch history live on the device and in the user's private iCloud database.
- The app talks to two hosts only: `api.themoviedb.org` and `image.tmdb.org`.
- There is no server, no analytics and no account.

## Supported versions

Only the latest release and the `main` branch receive fixes.
