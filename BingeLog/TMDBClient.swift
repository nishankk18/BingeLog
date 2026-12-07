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

struct ShowSummary: Decodable, Identifiable {
    let id: Int
    let name: String
    let posterPath: String?
    let firstAirDate: String?

    var ref: ShowRef { ShowRef(id: id, name: name) }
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

struct SeasonDetails: Decodable {
    struct Episode: Decodable {
        let id: Int
        let name: String
        let seasonNumber: Int
        let episodeNumber: Int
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

    func search(_ text: String) async throws -> [ShowSummary] {
        try await (get("search/tv", ["query": text]) as Page<ShowSummary>).results
    }

    func trending() async throws -> [ShowSummary] {
        try await (get("trending/tv/week") as Page<ShowSummary>).results
    }

    func details(_ id: Int) async throws -> ShowDetails {
        try await get("tv/\(id)", ["append_to_response": "watch/providers,recommendations"])
    }

    func season(_ number: Int, of id: Int) async throws -> SeasonDetails {
        try await get("tv/\(id)/season/\(number)")
    }
}
