import Foundation
import SwiftData
import Testing
@testable import BingeLog

@MainActor
struct BingeLogTests {
    let context: ModelContext
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let day = 86_400.0

    init() throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        context = ModelContext(try ModelContainer(for: Show.self, Episode.self, configurations: config))
    }

    private func episode(_ season: Int, _ number: Int, airs offset: Double, runtime: Int? = nil, in show: Show? = nil) -> Episode {
        let episode = Episode(tmdbID: season * 100 + number + (show?.id ?? 0) * 10_000, season: season, number: number,
                              airDate: now.addingTimeInterval(offset * day), runtime: runtime)
        context.insert(episode)
        episode.show = show
        return episode
    }

    @Test func nextIsFirstAiredUnwatched() {
        let first = episode(1, 1, airs: -20), second = episode(1, 2, airs: -10)
        let tenth = episode(1, 10, airs: -5), future = episode(2, 1, airs: 5)
        let all = [future, tenth, second, first]
        first.watchedAt = now
        #expect(all.next(now: now) === second)
        second.watchedAt = now
        #expect(all.next(now: now) === tenth) // 10 sorts after 2, not as text
        tenth.watchedAt = now
        #expect(all.next(now: now) == nil) // the only one left has not aired
    }

    @Test func alertsAreFutureUnwatchedSoonestFirstAndCapped() {
        let past = episode(1, 1, airs: -1)
        let watched = episode(1, 2, airs: 1)
        watched.watchedAt = now
        let unknown = Episode(tmdbID: 9)
        let future = (1...70).map { episode(2, $0, airs: Double(71 - $0)) }
        let picked = ([past, watched, unknown] + future).toNotify(now: now)
        #expect(picked.count == 60)
        #expect(picked.first === future.last) // airs soonest
        #expect(!picked.contains { $0 === past || $0 === watched || $0 === unknown })
    }

    @Test func statsTotals() {
        let drama = Show(id: 1, name: "A"), comedy = Show(id: 2, name: "B")
        context.insert(drama)
        context.insert(comedy)
        drama.genres = ["Drama", "Crime"]
        comedy.genres = ["Comedy"]
        let watched = [episode(1, 1, airs: -9, runtime: 60, in: drama), episode(1, 2, airs: -8, runtime: 50, in: drama),
                       episode(1, 1, airs: -7, runtime: 20, in: comedy), episode(1, 2, airs: -6, in: comedy)]
        watched.forEach { $0.watchedAt = now }
        let unwatched = episode(1, 3, airs: -5, runtime: 99, in: comedy)

        let stats = Stats(episodes: watched + [unwatched], now: now)
        #expect(stats.minutes == 130) // missing runtime counts as 0
        #expect(stats.episodes == 4)
        #expect(stats.shows == 2)
        #expect(stats.byGenre.map(\.genre) == ["Crime", "Drama", "Comedy"])
        #expect(stats.byGenre.map(\.minutes) == [110, 110, 20])
        #expect(stats.byMonth.map(\.episodes) == [4])
        #expect(stats.minutesThisMonth == 130)
        #expect(Stats(episodes: watched, now: now.addingTimeInterval(40 * day)).minutesThisMonth == 0)
        #expect(drama.watchedCount == 2)
        #expect(comedy.minutesLeft == 99)
    }

    @Test func decodesTMDBResponses() throws {
        let json = """
        {"id": 7, "name": "Show", "poster_path": "/p.jpg", "overview": "o", "status": "Returning Series",
         "genres": [{"id": 1, "name": "Drama"}], "seasons": [{"season_number": 0}, {"season_number": 1}],
         "watch/providers": {"results": {"US": {"flatrate": [{"provider_name": "Netflix", "logo_path": "/n.jpg"}]}, "GB": {}}},
         "recommendations": {"results": [{"id": 8, "name": "Other", "poster_path": null, "first_air_date": "2020-01-02"}]}}
        """
        let details = try TMDBClient.decoder.decode(ShowDetails.self, from: Data(json.utf8))
        #expect(details.seasons.map(\.seasonNumber) == [0, 1])
        #expect(details.streaming(in: "US").map(\.providerName) == ["Netflix"])
        #expect(details.streaming(in: "GB").isEmpty)
        #expect(details.streaming(in: "FR").isEmpty)
        #expect(details.recommendations?.results.first?.name == "Other")

        let season = """
        {"episodes": [{"id": 1, "name": "Pilot", "season_number": 1, "episode_number": 1, "air_date": "2024-03-05", "runtime": 45},
                      {"id": 2, "name": "TBA", "season_number": 1, "episode_number": 2, "air_date": null, "runtime": null}]}
        """
        let episodes = try TMDBClient.decoder.decode(SeasonDetails.self, from: Data(season.utf8)).episodes
        #expect(episodes.map(\.runtime) == [45, nil])
        let date = try #require(TMDBClient.day(episodes[0].airDate))
        #expect(Calendar.current.dateComponents([.year, .month, .day], from: date) == DateComponents(year: 2024, month: 3, day: 5))
        #expect(TMDBClient.day(episodes[1].airDate) == nil)
        #expect(TMDBClient.day("") == nil)
    }
}
