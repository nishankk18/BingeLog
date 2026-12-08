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
    @State private var confirmingUnmark = false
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
                        quickActions(show)
                    } else {
                        HStack(spacing: 12) {
                            PrimaryButton(title: adding ? "Adding…" : "Add to my shows", systemImage: "plus") { add() }
                            let seasons = (details?.seasons ?? []).map(\.seasonNumber).filter { $0 > 0 }.sorted()
                            Group {
                                if seasons.count > 1 {
                                    Menu("Watched", systemImage: "checkmark") {
                                        Button("Watched everything") { add(watchedThrough: .max) }
                                        ForEach(seasons.dropLast(), id: \.self) { season in
                                            Button("Watched up to season \(season)") { add(watchedThrough: season) }
                                        }
                                    }
                                } else {
                                    Button("Watched", systemImage: "checkmark") { add(watchedThrough: .max) }
                                }
                            }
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
        .confirmationDialog("Unmark every episode of \(ref.name)?", isPresented: $confirmingUnmark, titleVisibility: .visible) {
            Button("Unmark all", role: .destructive) {
                if let show { show.mark(show.episodes, watched: false) }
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

    /// The season the page is showing: the picked one, else the one holding the next episode.
    private func currentSeason(_ show: Show) -> Int {
        pickedSeason ?? show.episodes.next()?.season ?? show.episodes.map(\.season).min() ?? 1
    }

    /// One-tap marking, kept near the top so a long episode list never has to be scrolled.
    private func quickActions(_ show: Show) -> some View {
        let current = currentSeason(show)
        let season = show.episodes.filter { $0.season == current }
        let seasonAired = season.filter(\.hasAired)
        let seasonDone = !seasonAired.isEmpty && seasonAired.allSatisfy { $0.watchedAt != nil }
        let aired = show.episodes.filter(\.hasAired)
        let allDone = !aired.isEmpty && aired.allSatisfy { $0.watchedAt != nil }
        let ended = ["Ended", "Canceled"].contains(show.status)
        return HStack(spacing: 10) {
            Button {
                show.mark(season, watched: !seasonDone, backdated: true)
            } label: {
                Label(seasonDone ? "Unmark season \(current)" : "Mark season \(current) watched",
                      systemImage: seasonDone ? "arrow.uturn.backward" : "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.card, in: .capsule)
                    .overlay(Capsule().stroke(Theme.dim, lineWidth: 1))
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .disabled(seasonAired.isEmpty)

            Menu {
                Button(ended ? "Watched the whole show" : "Caught up to the latest episode", systemImage: "checkmark.circle") {
                    show.mark(show.episodes, watched: true, backdated: true)
                }
                .disabled(allDone || aired.isEmpty)
                Section("Rewatches") {
                    Button("Rewatched season \(current)", systemImage: "repeat") { show.rewatch(season) }
                        .disabled(!seasonDone)
                    Button("Rewatched the whole show", systemImage: "repeat.circle") { show.rewatch(show.episodes) }
                        .disabled(!allDone)
                    if show.episodes.contains(where: { $0.rewatches > 0 }) {
                        Button("Undo one rewatch", systemImage: "arrow.uturn.backward") { show.rewatch(show.episodes, by: -1) }
                    }
                }
                Section {
                    Button("Unmark every episode", systemImage: "xmark.circle", role: .destructive) { confirmingUnmark = true }
                        .disabled(show.watchedCount == 0)
                }
            } label: {
                Image(systemName: "ellipsis").fontWeight(.bold).foregroundStyle(.primary).glassCircle()
            }
            .accessibilityLabel("More marking options")
        }
        .sensoryFeedback(.success, trigger: show.watchedCount)
    }

    @ViewBuilder
    private func seasons(_ show: Show) -> some View {
        let bySeason = Dictionary(grouping: show.episodes.ordered, by: \.season)
        let numbers = bySeason.keys.sorted()
        let next = show.episodes.next()
        let current = currentSeason(show)
        let episodes = bySeason[current] ?? []
        // Wide enough for the longest number in the season, so 100 does not wrap.
        let numberWidth = max(26, CGFloat(String(episodes.map(\.number).max() ?? 0).count) * 11 + 4)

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
                episodeRow(episode, in: show, isNext: episode === next, numberWidth: numberWidth)
                if episode !== episodes.last { Divider().overlay(Theme.line) }
            }
        }
        .card(padding: 0)
    }

    private func episodeRow(_ episode: Episode, in show: Show, isNext: Bool, numberWidth: CGFloat) -> some View {
        let watched = episode.watchedAt != nil
        let runtime = episode.runtime.map { " · \($0) min" } ?? ""
        let date = episode.airDate?.formatted(date: .abbreviated, time: .omitted) ?? "Date to be announced"
        return Button {
            show.mark([episode], watched: !watched)
        } label: {
            HStack(spacing: 12) {
                Text("\(episode.number)")
                    .font(.headline)
                    .foregroundStyle(isNext ? Theme.accent : .secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .frame(width: numberWidth, alignment: .leading)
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
                VStack(spacing: 2) {
                    Image(systemName: watched ? "checkmark.circle.fill" : episode.hasAired ? "circle" : "clock")
                        .font(.title2)
                        .foregroundStyle(watched || isNext ? Theme.accent : Theme.dim)
                    if episode.rewatches > 0 {
                        Text("×\(episode.rewatches + 1)").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!watched && !episode.hasAired)
        .sensoryFeedback(.selection, trigger: watched)
        .accessibilityValue(watched ? (episode.rewatches > 0 ? "Watched \(episode.rewatches + 1) times" : "Watched") : episode.hasAired ? "Not watched" : "Not aired yet")
        .contextMenu {
            Button("Mark this and all previous watched", systemImage: "checkmark.circle") {
                show.markThroughWatched(episode)
            }
        }
    }

    /// `watchedThrough`: also tick every aired episode up to and including that season.
    private func add(watchedThrough: Int? = nil) {
        adding = true
        Task {
            let library = Library(context: context)
            do {
                try await library.sync(showID: ref.id)
                let id = ref.id // fetched, not `tracked`: the query may not have refreshed yet
                if let watchedThrough, let show = try context.fetch(FetchDescriptor<Show>(predicate: #Predicate { $0.id == id })).first {
                    show.mark(show.episodes.filter { $0.season <= watchedThrough }, watched: true, backdated: true)
                }
                error = nil
                await library.rescheduleAlerts()
            } catch {
                self.error = error.localizedDescription
            }
            adding = false
        }
    }
}
