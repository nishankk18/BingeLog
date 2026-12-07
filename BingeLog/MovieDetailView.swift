import SwiftData
import SwiftUI

struct MovieDetailView: View {
    let ref: ShowRef
    @Environment(\.modelContext) private var context
    @Query private var tracked: [Movie]
    @State private var details: MovieDetails?
    @State private var error: String?
    @State private var adding = false
    @State private var confirmingRemove = false

    init(ref: ShowRef) {
        self.ref = ref
        let id = ref.id
        _tracked = Query(filter: #Predicate<Movie> { $0.id == id })
    }

    var body: some View {
        let movie = tracked.first
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                DetailHeader(backdropPath: details?.backdropPath, posterPath: details?.posterPath ?? movie?.posterPath,
                             title: ref.name, subtitle: subtitle(movie))
                Group {
                    if let movie {
                        HStack(spacing: 8) {
                            if let watchedAt = movie.watchedAt {
                                // Short date so the three buttons fit on one line: "Dec 7" this year, "Mar 2024" otherwise.
                                let thisYear = Calendar.current.isDate(watchedAt, equalTo: .now, toGranularity: .year)
                                Button("Watched \(watchedAt.formatted(thisYear ? .dateTime.month().day() : .dateTime.month().year()))", systemImage: "checkmark.circle.fill") {
                                    movie.watchedAt = nil
                                    movie.rewatches = 0
                                }
                                .buttonStyle(.bordered)
                                .fixedSize() // the date always shows in full; the other buttons give way
                                .accessibilityHint("Marks the movie as not watched")
                                Button(movie.rewatches > 0 ? "×\(movie.rewatches + 1)" : "Rewatch", systemImage: "repeat") {
                                    movie.rewatches += 1
                                }
                                .buttonStyle(.bordered)
                                .lineLimit(1)
                                .accessibilityLabel("Rewatched")
                                .accessibilityValue("Watched \(movie.rewatches + 1) times")
                                .contextMenu {
                                    if movie.rewatches > 0 {
                                        Button("Undo one rewatch", systemImage: "arrow.uturn.backward") { movie.rewatches -= 1 }
                                    }
                                }
                            } else {
                                PrimaryButton(title: "Mark watched", systemImage: "checkmark") { movie.watchedAt = .now }
                            }
                            Button("Remove", systemImage: "trash", role: .destructive) { confirmingRemove = true }
                                .buttonStyle(.bordered)
                                .labelStyle(.iconOnly)
                        }
                        .sensoryFeedback(.success, trigger: movie.watchedAt != nil)
                        .sensoryFeedback(.selection, trigger: movie.rewatches)
                    } else {
                        HStack(spacing: 12) {
                            PrimaryButton(title: adding ? "Adding…" : "Add to watchlist", systemImage: "plus") { add(watched: false) }
                            Button("Watched", systemImage: "checkmark") { add(watched: true) }
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                                .accessibilityLabel("Add as already watched")
                        }
                        .disabled(adding)
                    }

                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    if let overview = details?.overview, !overview.isEmpty {
                        Text(overview).font(.subheadline).foregroundStyle(.secondary)
                    }
                    ProvidersSection(providers: details?.streaming(in: deviceRegion) ?? [])
                    SimilarRow(items: details?.recommendations?.results ?? [], isMovie: true)
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 20)
        }
        .ignoresSafeArea(edges: .top)
        .background { GlowBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Remove \(ref.name) from your movies?", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                if let movie { context.delete(movie) }
            }
        }
        // Adding, removing or marking a movie changes which release alerts are due.
        .onChange(of: [movie != nil, movie?.watchedAt != nil]) {
            Task { await Library(context: context).rescheduleAlerts() }
        }
        .task {
            do { details = try await TMDBClient().movie(ref.id) } catch { self.error = error.localizedDescription }
        }
    }

    private func subtitle(_ movie: Movie?) -> String {
        let year = details?.releaseDate?.prefix(4).description
            ?? movie?.releaseDate.map { $0.formatted(.dateTime.year()) } ?? ""
        let runtime = (details?.runtime ?? movie?.runtime).flatMap { $0 > 0 ? "\($0) min" : nil } ?? ""
        let genres = details?.genres.map(\.name) ?? movie?.genres ?? []
        return ([year, runtime] + genres.prefix(2)).filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func add(watched: Bool) {
        adding = true
        Task {
            do {
                try await Library(context: context).addMovie(ref.id, watched: watched)
                error = nil
            } catch {
                self.error = error.localizedDescription
            }
            adding = false
        }
    }
}
