import Foundation
import SwiftData

// iCloud (CloudKit) rules for these models: every property has a default, relationships are
// optional, and there are no unique constraints. Library looks a record up by id before inserting.
@Model
final class Show {
    var id: Int = 0
    var name: String = ""
    var posterPath: String?
    var genres: [String] = []
    var status: String = ""
    var addedAt: Date = Date.now
    @Relationship(deleteRule: .cascade, originalName: "episodes", inverse: \Episode.show)
    var storedEpisodes: [Episode]? = []

    var episodes: [Episode] { storedEpisodes ?? [] }

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

@Model
final class Episode {
    var tmdbID: Int = 0
    var season: Int = 0
    var number: Int = 0
    var name: String = ""
    var overview: String = ""
    var airDate: Date?
    var runtime: Int?
    var watchedAt: Date?
    /// Extra full viewings after the first.
    var rewatches: Int = 0
    var show: Show?

    init(tmdbID: Int, season: Int = 0, number: Int = 0, name: String = "", airDate: Date? = nil, runtime: Int? = nil) {
        self.tmdbID = tmdbID
        self.season = season
        self.number = number
        self.name = name
        self.airDate = airDate
        self.runtime = runtime
    }

    var code: String { "S\(season) E\(number)" }
    var hasAired: Bool { (airDate ?? .distantFuture) <= .now }
}

@Model
final class Movie {
    var id: Int = 0
    var title: String = ""
    var posterPath: String?
    var genres: [String] = []
    var runtime: Int?
    var releaseDate: Date?
    var addedAt: Date = Date.now
    var watchedAt: Date?
    /// Extra viewings after the first.
    var rewatches: Int = 0

    init(id: Int, title: String) {
        self.id = id
        self.title = title
    }

    var ref: ShowRef { ShowRef(id: id, name: title, isMovie: true) }
}

/// Navigation value for a show or movie, tracked or not.
struct ShowRef: Hashable {
    let id: Int
    let name: String
    var isMovie = false
}
