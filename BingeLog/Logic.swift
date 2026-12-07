import Foundation

extension Sequence where Element == Episode {
    var ordered: [Episode] {
        sorted { ($0.season, $0.number) < ($1.season, $1.number) }
    }

    /// First aired episode not yet watched.
    func next(now: Date = .now) -> Episode? {
        ordered.first { $0.watchedAt == nil && ($0.airDate ?? .distantFuture) <= now }
    }

    /// Unwatched future episodes, soonest first. iOS keeps at most 64 pending
    /// local notifications, so the caller gets the nearest `limit`.
    func toNotify(now: Date = .now, limit: Int = 60) -> [Episode] {
        Array(
            filter { $0.watchedAt == nil && notifyDate(for: $0).map { $0 > now } == true }
                .sorted { $0.airDate! < $1.airDate! }
                .prefix(limit)
        )
    }
}

// shortcut: TMDB gives a date with no time, so alerts fire at 09:00 local on the air date;
// upgrade if per-network air times are ever needed.
func notifyDate(for episode: Episode) -> Date? {
    episode.airDate.map { $0.addingTimeInterval(9 * 3600) }
}

struct Stats {
    var minutes = 0
    var episodes = 0
    var shows = 0
    var byGenre: [(genre: String, minutes: Int)] = []
    var byMonth: [(month: Date, episodes: Int)] = []
    var minutesThisMonth = 0
    var thisMonth: Date

    init(episodes all: [Episode], now: Date = .now, calendar: Calendar = .current) {
        thisMonth = calendar.dateInterval(of: .month, for: now)!.start
        var genres: [String: Int] = [:]
        var months: [Date: Int] = [:]
        var showIDs = Set<Int>()
        for episode in all {
            guard let watchedAt = episode.watchedAt else { continue }
            let runtime = episode.runtime ?? 0
            minutes += runtime
            episodes += 1
            if let show = episode.show {
                showIDs.insert(show.id)
                for genre in show.genres { genres[genre, default: 0] += runtime }
            }
            let month = calendar.dateInterval(of: .month, for: watchedAt)!.start
            months[month, default: 0] += 1
            if month == thisMonth { minutesThisMonth += runtime }
        }
        shows = showIDs.count
        byGenre = genres.map { ($0.key, $0.value) }.sorted { ($1.minutes, $0.genre) < ($0.minutes, $1.genre) }
        byMonth = months.map { ($0.key, $0.value) }.sorted { $0.month < $1.month }
    }
}

extension Show {
    var watchedCount: Int { episodes.count { $0.watchedAt != nil } }
    var lastWatched: Date { episodes.compactMap(\.watchedAt).max() ?? addedAt }
    var minutesLeft: Int { episodes.filter { $0.watchedAt == nil }.reduce(0) { $0 + ($1.runtime ?? 0) } }
}
