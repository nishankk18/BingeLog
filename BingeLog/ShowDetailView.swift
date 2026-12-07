import SwiftData
import SwiftUI

struct ShowDetailView: View {
    let ref: ShowRef
    @Environment(\.modelContext) private var context
    @Query private var tracked: [Show]
    @State private var details: ShowDetails?
    @State private var error: String?
    @State private var adding = false
    @State private var confirmingRemove = false
    @State private var pickedSeason: Int?
    @AppStorage("hideSynopses") private var hideSynopses = false

    init(ref: ShowRef) {
        self.ref = ref
        let id = ref.id
        _tracked = Query(filter: #Predicate<Show> { $0.id == id })
    }

    var body: some View {
        let show = tracked.first
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                DetailHeader(backdropPath: details?.backdropPath, posterPath: details?.posterPath ?? show?.posterPath,
                             title: ref.name, subtitle: subtitle(show))

                Group {
                    if let show {
                        VStack(alignment: .leading, spacing: 6) {
                            ProgressView(value: Double(show.watchedCount), total: Double(max(show.episodes.count, 1)))
                            Text("\(show.watchedCount) of \(show.episodes.count) watched · \(show.minutesLeft / 60) h left")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        PrimaryButton(title: adding ? "Adding…" : "Add to my shows", systemImage: "plus") { add() }
                            .disabled(adding)
                    }

                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    if let overview = details?.overview, !overview.isEmpty {
                        Text(overview).font(.subheadline).foregroundStyle(.secondary)
                    }

                    ProvidersSection(providers: details?.streaming(in: deviceRegion) ?? [])

                    if let show { seasons(show) }

                    SimilarRow(items: details?.recommendations?.results ?? [])
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 20)
        }
        .ignoresSafeArea(edges: .top)
        .background { GlowBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if show != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("In my shows", systemImage: "bookmark.fill") { confirmingRemove = true }
                        .accessibilityHint("Removes the show")
                }
            }
        }
        .confirmationDialog("Remove \(ref.name)? Its watch history will be deleted.", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                if let show { context.delete(show) }
                Task { await Library(context: context).rescheduleAlerts() }
            }
        }
        .task {
            do { details = try await TMDBClient().details(ref.id) } catch { self.error = error.localizedDescription }
            // Shows added before synopses existed, and ended shows that never refresh, get them here.
            if let show = tracked.first, !show.episodes.isEmpty, show.episodes.allSatisfy(\.overview.isEmpty) {
                try? await Library(context: context).sync(showID: ref.id)
            }
        }
    }

    private func subtitle(_ show: Show?) -> String {
        let genres = details?.genres.map(\.name) ?? show?.genres ?? []
        let status = details?.status ?? show?.status ?? ""
        return (genres.prefix(2) + [status]).filter { !$0.isEmpty }.joined(separator: " · ")
    }

    @ViewBuilder
    private func seasons(_ show: Show) -> some View {
        let bySeason = Dictionary(grouping: show.episodes.ordered, by: \.season)
        let numbers = bySeason.keys.sorted()
        let next = show.episodes.next()
        let current = pickedSeason ?? next?.season ?? numbers.first ?? 1
        let episodes = bySeason[current] ?? []
        let aired = episodes.filter(\.hasAired)
        let allWatched = aired.allSatisfy { $0.watchedAt != nil }

        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(numbers, id: \.self) { number in
                    Button("Season \(number)") { pickedSeason = number }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(number == current ? Theme.solid : Theme.card)
                        .foregroundStyle(number == current ? Theme.onAccent : .primary)
                        .fontWeight(.semibold)
                        .accessibilityAddTraits(number == current ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)

        VStack(spacing: 0) {
            ForEach(episodes) { episode in
                episodeRow(episode, in: show, isNext: episode === next)
                if episode !== episodes.last { Divider().overlay(Theme.line) }
            }
        }
        .card(padding: 0)

        Button(allWatched ? "Unmark season \(current)" : "Mark season \(current) watched") {
            show.mark(episodes, watched: !allWatched)
        }
        .font(.subheadline.weight(.semibold))
        .frame(maxWidth: .infinity, minHeight: 44)
        .disabled(aired.isEmpty)
    }

    private func episodeRow(_ episode: Episode, in show: Show, isNext: Bool) -> some View {
        let watched = episode.watchedAt != nil
        let runtime = episode.runtime.map { " · \($0) min" } ?? ""
        let date = episode.airDate?.formatted(date: .abbreviated, time: .omitted) ?? "Date to be announced"
        return Button {
            episode.watchedAt = watched ? nil : .now
        } label: {
            HStack(spacing: 12) {
                Text("\(episode.number)")
                    .font(.headline)
                    .foregroundStyle(isNext ? Theme.accent : .secondary)
                    .frame(width: 26, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(episode.name)
                        .fontWeight(isNext ? .semibold : .regular)
                        .foregroundStyle(watched ? .secondary : .primary)
                    Text(isNext ? "Up next\(runtime)" : date + runtime)
                        .font(.caption)
                        .foregroundStyle(isNext ? Theme.accent : .secondary)
                    if !episode.overview.isEmpty, watched || !hideSynopses {
                        Text(episode.overview)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(isNext ? nil : 3)
                            .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: watched ? "checkmark.circle.fill" : episode.hasAired ? "circle" : "clock")
                    .font(.title2)
                    .foregroundStyle(watched || isNext ? Theme.accent : Theme.dim)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!watched && !episode.hasAired)
        .sensoryFeedback(.selection, trigger: watched)
        .accessibilityValue(watched ? "Watched" : episode.hasAired ? "Not watched" : "Not aired yet")
        .contextMenu {
            Button("Mark this and all previous watched", systemImage: "checkmark.circle") {
                show.markThroughWatched(episode)
            }
        }
    }

    private func add() {
        adding = true
        Task {
            let library = Library(context: context)
            do {
                try await library.sync(showID: ref.id)
                error = nil
                await library.rescheduleAlerts()
            } catch {
                self.error = error.localizedDescription
            }
            adding = false
        }
    }
}
