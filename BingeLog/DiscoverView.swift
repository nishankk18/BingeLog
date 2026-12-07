import SwiftUI

struct DiscoverView: View {
    @State private var query = ""
    @State private var shows: [ShowSummary] = []
    @State private var showingTrending = true
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SectionLabel(showingTrending ? "Trending this week" : "Results")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 3), spacing: 14) {
                        ForEach(Array(shows.enumerated()), id: \.element.id) { index, show in
                            NavigationLink(value: show.ref) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Poster(path: show.posterPath, width: nil, radius: 14)
                                        .overlay(alignment: .topLeading) {
                                            if showingTrending {
                                                Text("\(index + 1)")
                                                    .font(.footnote.bold())
                                                    .foregroundStyle(Theme.accent)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(Theme.ground, in: .capsule)
                                                    .padding(8)
                                                    .accessibilityHidden(true)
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
            .background(Theme.ground)
            .overlay {
                if let error {
                    ContentUnavailableView("Can't load shows", systemImage: "wifi.exclamationmark", description: Text(error))
                } else if shows.isEmpty, !showingTrending {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Discover")
            .searchable(text: $query, prompt: "Search shows")
            .task(id: query) {
                do {
                    let text = query.trimmingCharacters(in: .whitespaces)
                    if !text.isEmpty { try await Task.sleep(for: .milliseconds(350)) } // wait for typing to pause
                    shows = try await text.isEmpty ? TMDBClient().trending() : TMDBClient().search(text)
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
}
