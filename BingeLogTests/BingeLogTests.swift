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
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        context = ModelContext(try ModelContainer(for: Show.self, Episode.self, Movie.self, configurations: config))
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
        #expect(all.upcoming(now: now) === future)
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

    @Test func unairedEpisodesCannotBeMarkedWatched() {
        let show = Show(id: 3, name: "C")
        context.insert(show)
        let aired = Episode(tmdbID: 1, season: 1, number: 1, airDate: .now.addingTimeInterval(-day))
        let unaired = Episode(tmdbID: 2, season: 1, number: 2, airDate: .now.addingTimeInterval(day))
        for episode in [aired, unaired] {
            context.insert(episode)
            episode.show = show
        }
        show.markThroughWatched(unaired)
        #expect(aired.watchedAt != nil)
        #expect(unaired.watchedAt == nil)
        show.mark(show.episodes, watched: false)
        #expect(aired.watchedAt == nil)
    }

    @Test func rewatchesCountTowardsTimeAndClearOnUnmark() {
        let show = Show(id: 3, name: "C")
        context.insert(show)
        // Aired relative to the real clock, which is what marking checks.
        let seen = Episode(tmdbID: 31, season: 1, number: 1, airDate: .now.addingTimeInterval(-3 * day), runtime: 40)
        let unseen = Episode(tmdbID: 32, season: 1, number: 2, airDate: .now.addingTimeInterval(-2 * day), runtime: 40)
        for episode in [seen, unseen] {
            context.insert(episode)
            episode.show = show
        }
        show.mark([seen], watched: true, backdated: true)
        #expect(seen.watchedAt == seen.airDate) // catching up records the air date, not today
        show.rewatch(show.episodes)
        show.rewatch(show.episodes)
        #expect((seen.rewatches, unseen.rewatches) == (2, 0)) // only watched episodes can be rewatched
        #expect(Stats(episodes: [seen, unseen]).minutes == 120)
        show.rewatch(show.episodes, by: -1)
        #expect(seen.rewatches == 1)
        show.mark([seen], watched: false)
        #expect(seen.rewatches == 0)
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
        let seen = Movie(id: 1, title: "M"), unseen = Movie(id: 2, title: "N")
        [seen, unseen].forEach(context.insert)
        seen.runtime = 100
        seen.genres = ["Comedy"]
        seen.watchedAt = now
        unseen.runtime = 500
        let withMovies = Stats(episodes: watched, movies: [seen, unseen], now: now)
        #expect(withMovies.minutes == 230)
        #expect(withMovies.movies == 1)
        #expect(withMovies.minutesThisMonth == 230)
        #expect(withMovies.byGenre.map(\.genre) == ["Comedy", "Crime", "Drama"])
        seen.rewatches = 2
        #expect(Stats(episodes: watched, movies: [seen, unseen], now: now).minutes == 430) // 130 + 3 viewings of 100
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

        let lists = """
        {"results": [{"id": 1, "title": "Film", "release_date": "2021-05-06", "poster_path": null, "genre_ids": [16], "original_language": "en"},
                     {"id": 2, "name": "Anime", "first_air_date": "2019-04-06", "genre_ids": [16, 10759], "original_language": "ja"}]}
        """
        let items = try TMDBClient.decoder.decode(Page<ShowSummary>.self, from: Data(lists.utf8)).results
        #expect(items.map(\.name) == ["Film", "Anime"])
        #expect(items.map(\.firstAirDate) == ["2021-05-06", "2019-04-06"])
        #expect(items.map(\.isAnime) == [false, true])

        let season = """
        {"episodes": [{"id": 1, "name": "Pilot", "season_number": 1, "episode_number": 1, "overview": "It begins.", "air_date": "2024-03-05", "runtime": 45},
                      {"id": 2, "name": "TBA", "season_number": 1, "episode_number": 2, "air_date": null, "runtime": null}]}
        """
        let episodes = try TMDBClient.decoder.decode(SeasonDetails.self, from: Data(season.utf8)).episodes
        #expect(episodes.map(\.runtime) == [45, nil])
        #expect(episodes.map(\.overview) == ["It begins.", nil])
        let date = try #require(TMDBClient.day(episodes[0].airDate))
        #expect(Calendar.current.dateComponents([.year, .month, .day], from: date) == DateComponents(year: 2024, month: 3, day: 5))
        #expect(TMDBClient.day(episodes[1].airDate) == nil)
        #expect(TMDBClient.day("") == nil)
    }
}
