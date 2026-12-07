import Foundation
import SwiftData

@Model
final class Show {
    @Attribute(.unique) var id: Int
    var name: String
    var posterPath: String?
    var genres: [String] = []
    var status: String = ""
    var addedAt: Date = Date.now
    @Relationship(deleteRule: .cascade, inverse: \Episode.show) var episodes: [Episode] = []

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

@Model
final class Episode {
    var tmdbID: Int
    var season: Int
    var number: Int
    var name: String
    var airDate: Date?
    var runtime: Int?
    var watchedAt: Date?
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
    @Attribute(.unique) var id: Int
    var title: String
    var posterPath: String?
    var genres: [String] = []
    var runtime: Int?
    var releaseDate: Date?
    var addedAt: Date = Date.now
    var watchedAt: Date?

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
