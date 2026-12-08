import Foundation
import SwiftData
import UserNotifications

/// Keeps the on-device library in step with TMDB and with pending alerts.
struct Library {
    let context: ModelContext
    var client = TMDBClient()

    /// Adds the show if new, otherwise updates it. Watched marks are kept.
    func sync(showID: Int) async throws {
        // All network first: a failure leaves the library untouched.
        let details = try await client.details(showID)
        var fetched: [SeasonDetails.Episode] = []
        for season in details.seasons where season.seasonNumber > 0 { // specials are skipped
            fetched += try await client.season(season.seasonNumber, of: showID).episodes
        }

        let found = try context.fetch(FetchDescriptor<Show>(predicate: #Predicate { $0.id == showID })).first
        let show = found ?? Show(id: showID, name: details.name)
        if found == nil { context.insert(show) }
        show.name = details.name
        show.posterPath = details.posterPath
        show.genres = details.genres.map(\.name)
        show.status = details.status ?? ""

        var existing = Dictionary(show.episodes.map { ($0.tmdbID, $0) }, uniquingKeysWith: { first, _ in first })
        for item in fetched {
            let episode = existing.removeValue(forKey: item.id) ?? {
                let new = Episode(tmdbID: item.id)
                context.insert(new)
                new.show = show
                return new
            }()
            episode.season = item.seasonNumber
            episode.number = item.episodeNumber
            episode.name = item.name
            episode.overview = item.overview ?? ""
            episode.airDate = TMDBClient.day(item.airDate)
            episode.runtime = item.runtime
        }
        // Episodes TMDB dropped go, unless they hold watch history.
        existing.values.filter { $0.watchedAt == nil }.forEach(context.delete)
        try context.save()
    }

    /// `watchedThrough`: also tick every aired episode up to and including that season.
    func addShow(_ id: Int, watchedThrough: Int? = nil) async throws {
        try await sync(showID: id)
        if let watchedThrough, let show = try context.fetch(FetchDescriptor<Show>(predicate: #Predicate { $0.id == id })).first {
            show.mark(show.episodes.filter { $0.season <= watchedThrough }, watched: true, backdated: true)
        }
        await rescheduleAlerts()
    }

    func addMovie(_ id: Int, watched: Bool) async throws {
        let details = try await client.movie(id)
        let found = try context.fetch(FetchDescriptor<Movie>(predicate: #Predicate { $0.id == id })).first
        let movie = found ?? Movie(id: id, title: details.title)
        if found == nil { context.insert(movie) }
        movie.posterPath = details.posterPath
        movie.genres = details.genres.map(\.name)
        movie.runtime = details.runtime
        movie.releaseDate = TMDBClient.day(details.releaseDate)
        if watched { movie.watchedAt = .now }
        try context.save()
    }

    func refreshAll() async {
        let shows = (try? context.fetch(FetchDescriptor<Show>())) ?? []
        for show in shows where !["Ended", "Canceled"].contains(show.status) {
            try? await sync(showID: show.id) // one show failing must not stop the rest
        }
        // Unreleased watchlist movies are re-fetched because release dates move.
        let movies = (try? context.fetch(FetchDescriptor<Movie>())) ?? []
        for movie in movies where movie.watchedAt == nil && (movie.releaseDate ?? .distantFuture) > .now {
            try? await addMovie(movie.id, watched: false)
        }
        UserDefaults.standard.set(Date.now, forKey: "lastRefresh")
        await rescheduleAlerts()
    }

    func refreshIfStale() async {
        let last = UserDefaults.standard.object(forKey: "lastRefresh") as? Date ?? .distantPast
        if last < .now.addingTimeInterval(-6 * 3600) { await refreshAll() }
    }

    static func refresh(in container: ModelContainer) async {
        await Library(context: container.mainContext).refreshAll()
    }

    func rescheduleAlerts() async {
        let center = UNUserNotificationCenter.current()
        // Each kind of alert can be turned off in Settings; both default to on.
        let wantEpisodes = UserDefaults.standard.object(forKey: "episodeAlerts") as? Bool ?? true
        let wantMovies = UserDefaults.standard.object(forKey: "movieAlerts") as? Bool ?? true
        center.removeAllPendingNotificationRequests()
        guard wantEpisodes || wantMovies,
              (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let episodes = wantEpisodes ? (try? context.fetch(FetchDescriptor<Episode>())) ?? [] : []
        let movies = wantMovies ? (try? context.fetch(FetchDescriptor<Movie>())) ?? [] : []
        // `body` takes "today", "tomorrow" or "in 3 days", so one release can give two alerts.
        var releases = episodes.toNotify().map { episode in
            (date: notifyDate(for: episode)!, id: "\(episode.tmdbID)", title: episode.show?.name ?? "New episode",
             body: { (when: String) in "\(episode.code) airs \(when): \(episode.name)" })
        }
        for movie in movies where movie.watchedAt == nil {
            guard let date = movie.releaseDate?.addingTimeInterval(alertOffset), date > .now else { continue }
            releases.append((date: date, id: "movie-\(movie.id)", title: movie.title, body: { "Out \($0)" }))
        }
        var alerts = releases.map { (date: $0.date, id: $0.id, title: $0.title, body: $0.body("today")) }
        // Optional early reminder, set in Settings: the same alert again some days ahead.
        let lead = UserDefaults.standard.integer(forKey: "alertLeadDays")
        if lead > 0 {
            for release in releases {
                guard let early = Calendar.current.date(byAdding: .day, value: -lead, to: release.date), early > .now else { continue }
                alerts.append((date: early, id: release.id + "-early", title: release.title,
                               body: release.body(lead == 1 ? "tomorrow" : "in \(lead) days")))
            }
        }
        // iOS keeps 64 pending alerts, so only the nearest 60 are scheduled.
        for alert in alerts.sorted(by: { $0.date < $1.date }).prefix(60) {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: alert.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: alert.id, content: content, trigger: trigger))
        }
    }
}

extension Show {
    /// `backdated` records each episode's air date instead of now, so catching up on old seasons
    /// in one go does not land in this month's stats.
    func mark(_ list: some Sequence<Episode>, watched: Bool, backdated: Bool = false) {
        for episode in list where (episode.watchedAt != nil) != watched && (!watched || episode.hasAired) {
            episode.watchedAt = watched ? (backdated ? episode.airDate ?? .now : .now) : nil
            if !watched { episode.rewatches = 0 }
        }
    }

    func markThroughWatched(_ episode: Episode) {
        mark(episodes.filter { ($0.season, $0.number) <= (episode.season, episode.number) }, watched: true, backdated: true)
    }

    /// Adds (or with -1 removes) one full rewatch of the watched episodes in `list`.
    func rewatch(_ list: some Sequence<Episode>, by step: Int = 1) {
        for episode in list where episode.watchedAt != nil {
            episode.rewatches = max(0, episode.rewatches + step)
        }
    }
}
