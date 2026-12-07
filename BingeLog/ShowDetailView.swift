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

    init(ref: ShowRef) {
        self.ref = ref
        let id = ref.id
        _tracked = Query(filter: #Predicate<Show> { $0.id == id })
    }

    var body: some View {
        let show = tracked.first
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Theme.line
                    .frame(height: 200)
                    .overlay {
                        AsyncImage(url: details?.backdropPath.flatMap { URL(string: "https://image.tmdb.org/t/p/w780\($0)") }) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color.clear
                        }
                    }
                    .clipped()
                    .accessibilityHidden(true)

                Group {
                    HStack(alignment: .bottom, spacing: 14) {
                        Poster(path: details?.posterPath ?? show?.posterPath, width: 96, radius: 14)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.ground, lineWidth: 3))
                        VStack(alignment: .leading, spacing: 6) {
                            Text(ref.name).font(.title2.bold())
                            Text(subtitle(show)).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, -64)

                    HStack(spacing: 12) {
                        if let show {
                            VStack(alignment: .leading, spacing: 6) {
                                ProgressView(value: Double(show.watchedCount), total: Double(max(show.episodes.count, 1)))
                                Text("\(show.watchedCount) of \(show.episodes.count) watched · \(show.minutesLeft / 60) h left")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Button("In my shows", systemImage: "checkmark") { confirmingRemove = true }
                                .buttonStyle(.bordered)
                                .tint(.primary)
                                .accessibilityHint("Removes the show")
                        } else {
                            Button {
                                add()
                            } label: {
                                Label(adding ? "Adding…" : "Add to my shows", systemImage: "plus")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .foregroundStyle(Theme.onAccent)
                            .disabled(adding)
                        }
                    }

                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                    if let overview = details?.overview, !overview.isEmpty {
                        Text(overview).font(.subheadline).foregroundStyle(.secondary)
                    }

                    let providers = details?.streaming(in: Locale.current.region?.identifier ?? "US") ?? []
                    if !providers.isEmpty {
                        SectionLabel("Where to watch")
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(providers, id: \.self) { provider in
                                    HStack(spacing: 8) {
                                        Poster(path: provider.logoPath, width: 24, ratio: 1, radius: 6)
                                        Text(provider.providerName).font(.subheadline)
                                    }
                                    .padding(.leading, 6)
                                    .padding(.trailing, 12)
                                    .frame(height: 36)
                                    .background(Theme.card, in: .capsule)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                        Text("Streaming availability provided by JustWatch.").font(.caption2).foregroundStyle(.secondary)
                    }

                    if let show { seasons(show) }

                    if let similar = details?.recommendations?.results, !similar.isEmpty {
                        SectionLabel("More like this")
                        ScrollView(.horizontal) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(similar) { item in
                                    NavigationLink(value: item.ref) {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Poster(path: item.posterPath, width: 100, radius: 12)
                                            Text(item.name).font(.caption).lineLimit(1).frame(width: 100, alignment: .leading)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 20)
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.ground)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Remove \(ref.name)? Its watch history will be deleted.", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                if let show { context.delete(show) }
                Task { await Library(context: context).rescheduleAlerts() }
            }
        }
        .task {
            do { details = try await TMDBClient().details(ref.id) } catch { self.error = error.localizedDescription }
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
        let allWatched = episodes.allSatisfy { $0.watchedAt != nil }

        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(numbers, id: \.self) { number in
                    Button("Season \(number)") { pickedSeason = number }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(number == current ? Theme.accent : Theme.card)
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
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: watched ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(watched || isNext ? Theme.accent : Theme.dim)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(watched ? "Watched" : "Not watched")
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
