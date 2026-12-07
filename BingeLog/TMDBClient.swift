import Foundation

enum TMDBError: LocalizedError {
    case missingToken
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .missingToken: "Add your TMDB token to Secrets.xcconfig, then rebuild."
        case .http(401): "TMDB rejected the token in Secrets.xcconfig."
        case .http(let code): "TMDB returned an error (\(code))."
        }
    }
}

struct Page<T: Decodable>: Decodable {
    let results: [T]
}

enum MediaKind: String, CaseIterable, Identifiable {
    case tv = "TV Shows", anime = "Anime", movies = "Movies"
    var id: Self { self }
}

/// A show or a movie in a list. Movies call the same fields `title` and `release_date`.
struct ShowSummary: Decodable, Identifiable {
    let id: Int
    let name: String
    let posterPath: String?
    let firstAirDate: String?
    let genreIds: [Int]?
    let originalLanguage: String?

    enum CodingKeys: String, CodingKey {
        case id, name, title, posterPath, firstAirDate, releaseDate, genreIds, originalLanguage
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? c.decode(String.self, forKey: .title)
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        firstAirDate = try c.decodeIfPresent(String.self, forKey: .firstAirDate) ?? c.decodeIfPresent(String.self, forKey: .releaseDate)
        genreIds = try c.decodeIfPresent([Int].self, forKey: .genreIds)
        originalLanguage = try c.decodeIfPresent(String.self, forKey: .originalLanguage)
    }

    // TMDB has no anime type: it is Japanese-language animation (genre 16).
    var isAnime: Bool { genreIds?.contains(16) == true && originalLanguage == "ja" }
}

struct ShowDetails: Decodable {
    struct Genre: Decodable { let name: String }
    struct Season: Decodable { let seasonNumber: Int }
    struct Provider: Decodable, Hashable {
        let providerName: String
        let logoPath: String?
    }
    struct Region: Decodable { let flatrate: [Provider]? }
    struct Providers: Decodable { let results: [String: Region] }

    let id: Int
    let name: String
    let posterPath: String?
    let backdropPath: String?
    let overview: String?
    let status: String?
    let genres: [Genre]
    let seasons: [Season]
    let watchProviders: Providers?
    let recommendations: Page<ShowSummary>?

    enum CodingKeys: String, CodingKey {
        case id, name, posterPath, backdropPath, overview, status, genres, seasons, recommendations
        case watchProviders = "watch/providers"
    }

    func streaming(in region: String) -> [Provider] {
        watchProviders?.results[region]?.flatrate ?? []
    }
}

struct MovieDetails: Decodable {
    let id: Int
    let title: String
    let posterPath: String?
    let backdropPath: String?
    let overview: String?
    let releaseDate: String?
    let runtime: Int?
    let genres: [ShowDetails.Genre]
    let watchProviders: ShowDetails.Providers?
    let recommendations: Page<ShowSummary>?

    enum CodingKeys: String, CodingKey {
        case id, title, posterPath, backdropPath, overview, releaseDate, runtime, genres, recommendations
        case watchProviders = "watch/providers"
    }

    func streaming(in region: String) -> [ShowDetails.Provider] {
        watchProviders?.results[region]?.flatrate ?? []
    }
}

struct SeasonDetails: Decodable {
    struct Episode: Decodable {
        let id: Int
        let name: String
        let seasonNumber: Int
        let episodeNumber: Int
        let overview: String?
        let airDate: String?
        let runtime: Int?
    }
    let episodes: [Episode]
}

struct TMDBClient {
    var token = Bundle.main.object(forInfoDictionaryKey: "TMDBToken") as? String ?? ""

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    /// TMDB dates are "yyyy-MM-dd" with no time; read them as local days.
    static func day(_ string: String?) -> Date? {
        guard let string, !string.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: string)
    }

    private func get<T: Decodable>(_ path: String, _ query: [String: String] = [:]) async throws -> T {
        guard !token.isEmpty else { throw TMDBError.missingToken }
        var components = URLComponents(string: "https://api.themoviedb.org/3/\(path)")!
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw TMDBError.http(code) }
        return try Self.decoder.decode(T.self, from: data)
    }

    /// Trending (or popular anime) when `text` is empty, otherwise search results.
    func browse(_ kind: MediaKind, _ text: String) async throws -> [ShowSummary] {
        let page: Page<ShowSummary>
        switch (kind, text.isEmpty) {
        case (.tv, true): page = try await get("trending/tv/week")
        case (.movies, true): page = try await get("trending/movie/week")
        case (.anime, true):
            page = try await get("discover/tv", ["with_genres": "16", "with_original_language": "ja", "sort_by": "popularity.desc"])
        case (.movies, false): page = try await get("search/movie", ["query": text])
        case (.tv, false): page = try await get("search/tv", ["query": text])
        case (.anime, false): return try await (get("search/tv", ["query": text]) as Page<ShowSummary>).results.filter(\.isAnime)
        }
        return page.results
    }

    func movie(_ id: Int) async throws -> MovieDetails {
        try await get("movie/\(id)", ["append_to_response": "watch/providers,recommendations"])
    }

    func details(_ id: Int) async throws -> ShowDetails {
        try await get("tv/\(id)", ["append_to_response": "watch/providers,recommendations"])
    }

    func season(_ number: Int, of id: Int) async throws -> SeasonDetails {
        try await get("tv/\(id)/season/\(number)")
    }
}
