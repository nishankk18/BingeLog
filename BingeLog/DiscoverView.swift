import SwiftData
import SwiftUI

struct DiscoverView: View {
    @Environment(\.modelContext) private var context
    @Query private var tracked: [Show]
    @Query private var movies: [Movie]
    @State private var kind = MediaKind.tv
    @State private var query = ""
    @State private var shows: [ShowSummary] = []
    @State private var showingTrending = true
    @State private var error: String?

    var body: some View {
        NavigationStack {
            let trackedIDs = Set(kind == .movies ? movies.map(\.id) : tracked.map(\.id))
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PillPicker(options: [(.tv, "TV Shows", "tv"), (.anime, "Anime", "sparkles"), (.movies, "Movies", "film")],
                               selection: $kind)
                    SectionLabel(!showingTrending ? "Results" : kind == .anime ? "Popular anime" : "Trending this week")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 3), spacing: 14) {
                        ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                            NavigationLink(value: ShowRef(id: show.id, name: show.name, isMovie: kind == .movies)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Poster(path: show.posterPath, width: nil, radius: 20)
                                        .overlay(alignment: .topLeading) {
                                            if showingTrending {
                                                Text("\(index + 1)")
                                                    .font(.footnote.bold())
                                                    .foregroundStyle(.primary)
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 4)
                                                    .background(.ultraThinMaterial, in: .capsule)
                                                    .padding(8)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                        .overlay(alignment: .bottomTrailing) {
                                            if trackedIDs.contains(show.id) {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.title3)
                                                    .foregroundStyle(Theme.onAccent, Theme.accent)
                                                    .padding(8)
                                                    .accessibilityLabel("Already added")
                                            } else {
                                                Menu {
                                                    Button(kind == .movies ? "Add to watchlist" : "Add to my shows", systemImage: "plus") { add(show.id, watched: false) }
                                                    Button(kind == .movies ? "Watched" : "Watched everything", systemImage: "checkmark") { add(show.id, watched: true) }
                                                } label: {
                                                    Image(systemName: "plus.circle.fill")
                                                        .font(.title)
                                                        .foregroundStyle(.primary, .ultraThinMaterial)
                                                        .padding(6)
                                                        .contentShape(.rect)
                                                }
                                                .accessibilityLabel("Add \(show.name)")
                                            }
                                        }
                                    Text(show.name).font(.footnote.weight(.semibold)).lineLimit(1)
                                    Text(show.firstAirDate?.prefix(4) ?? "").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background { GlowBackground() }
            .overlay {
                if let error {
                    ContentUnavailableView("Can't load shows", systemImage: "wifi.exclamationmark", description: Text(error))
                } else if shows.isEmpty, !showingTrending {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Discover")
            .searchable(text: $query, prompt: kind == .tv ? "Search TV shows" : kind == .anime ? "Search anime" : "Search movies")
            .onChange(of: kind) { shows = [] } // old results belong to the other category
            .task(id: "\(kind.rawValue) \(query)") {
                do {
                    let text = query.trimmingCharacters(in: .whitespaces)
                    if !text.isEmpty { try await Task.sleep(for: .milliseconds(350)) } // wait for typing to pause
                    shows = try await TMDBClient().browse(kind, text)
                    showingTrending = text.isEmpty
                    error = nil
                } catch is CancellationError {
                } catch let urlError as URLError where urlError.code == .cancelled {
                } catch {
                    self.error = error.localizedDescription
                }
            }
            .showDestinations()
        }
    }

    private func add(_ id: Int, watched: Bool) {
        let isMovie = kind == .movies // read now: the picker may change before the task runs
        Task {
            do {
                let library = Library(context: context)
                if isMovie { try await library.addMovie(id, watched: watched) }
                else { try await library.addShow(id, watchedThrough: watched ? .max : nil) }
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
