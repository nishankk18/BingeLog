import SwiftData
import SwiftUI

struct UpNextView: View {
    @Query(sort: \Show.name) private var shows: [Show]
    @Query(sort: \Movie.addedAt, order: .reverse) private var movies: [Movie]
    @Environment(\.modelContext) private var context
    @State private var lastMarked: Episode?

    var body: some View {
        NavigationStack {
            let queue = shows
                .compactMap { show in show.episodes.next().map { (show: show, episode: $0) } }
                .sorted { $0.show.lastWatched > $1.show.lastWatched }
            let caughtUp = shows.filter { $0.episodes.next() == nil }
            let waiting = shows.reduce(0) { $0 + $1.episodes.count { $0.watchedAt == nil && $0.hasAired } }

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let first = queue.first {
                        Text("^[\(waiting) episode](inflect: true) waiting")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        hero(first.show, first.episode)
                    }
                    if queue.count > 1 {
                        SectionLabel("Also waiting")
                        ForEach(queue.dropFirst(), id: \.show.id) { show, episode in
                            ShowRow(show: show, episode: episode, showsProgress: true) {
                                Button("Mark \(show.name) \(episode.code) watched", systemImage: "checkmark") {
                                    mark(episode)
                                }
                                .labelStyle(.iconOnly)
                                .fontWeight(.bold)
                                .foregroundStyle(.primary)
                                .glassCircle()
                            }
                        }
                    }
                    let watchlist = movies.filter { $0.watchedAt == nil }
                    if !watchlist.isEmpty {
                        SectionLabel("Movies to watch")
                        ScrollView(.horizontal) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(watchlist) { movie in
                                    NavigationLink(value: movie.ref) {
                                        VStack(alignment: .leading, spacing: 6) {
                                            Poster(path: movie.posterPath, width: 96, radius: 12)
                                            Text(movie.title).font(.caption).lineLimit(1).frame(width: 96, alignment: .leading)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    if !caughtUp.isEmpty {
                        SectionLabel("Caught up")
                        ForEach(caughtUp) { show in
                            NavigationLink(value: ShowRef(id: show.id, name: show.name)) {
                                HStack(spacing: 12) {
                                    Poster(path: show.posterPath)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(show.name).font(.headline.weight(.medium))
                                        Text(returns(show)).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .card()
                        }
                    }
                }
                // Full width even when empty, or the scroll view and its background shrink to a strip.
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background { GlowBackground() }
            .refreshable { await Library(context: context).refreshAll() }
            .safeAreaInset(edge: .bottom) {
                if let episode = lastMarked {
                    HStack {
                        Text("Marked \(episode.code) watched").font(.subheadline)
                        Spacer()
                        Button("Undo") {
                            withAnimation { episode.watchedAt = nil; lastMarked = nil }
                        }
                        .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .background(.ultraThinMaterial, in: .capsule)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: episode.tmdbID) {
                        try? await Task.sleep(for: .seconds(5))
                        if !Task.isCancelled { withAnimation { lastMarked = nil } }
                    }
                }
            }
            .sensoryFeedback(.success, trigger: lastMarked?.tmdbID) { _, new in new != nil }
            .overlay {
                if shows.isEmpty, movies.allSatisfy({ $0.watchedAt != nil }) {
                    ContentUnavailableView("Nothing to watch yet", systemImage: "tv", description: Text("Find a show or movie in Discover to start tracking it."))
                }
            }
            .navigationTitle("Up Next")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                }
            }
            .showDestinations()
        }
    }

    private func mark(_ episode: Episode) {
        withAnimation {
            episode.watchedAt = .now
            lastMarked = episode
        }
    }

    private func returns(_ show: Show) -> String {
        if let next = show.episodes.upcoming(), let date = next.airDate {
            return "\(next.code) · \(date.formatted(.dateTime.weekday(.abbreviated).month().day()))"
        }
        return ["Ended", "Canceled"].contains(show.status) ? show.status : "No new episodes announced"
    }

    private func hero(_ show: Show, _ episode: Episode) -> some View {
        ZStack(alignment: .bottom) {
            NavigationLink(value: ShowRef(id: show.id, name: show.name)) {
                Theme.line
                    .aspectRatio(0.92, contentMode: .fit)
                    .overlay(alignment: .top) {
                        AsyncImage(url: tmdbImage(show.posterPath, size: "w780")) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Color.clear
                        }
                    }
                    .overlay {
                        LinearGradient(colors: [.clear, Color(hex: 0x2A0F33).opacity(0.75), Color(hex: 0x2A0F33)],
                                       startPoint: .center, endPoint: .bottom)
                    }
                    .overlay(alignment: .topTrailing) { Chip("Continue").padding(16) }
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(show.name).font(.largeTitle.weight(.regular)).lineLimit(2)
                            Text("\(episode.code) · \(episode.name)").font(.callout)
                            HStack(spacing: 14) {
                                if let runtime = episode.runtime { Label("\(runtime) min", systemImage: "clock") }
                                Label("\(show.watchedCount) of \(show.episodes.count)", systemImage: "checkmark.circle")
                            }
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.8))
                            ProgressView(value: Double(show.watchedCount), total: Double(max(show.episodes.count, 1)))
                                .tint(.white)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 84)
                    }
                    .clipShape(.rect(cornerRadius: 36))
                    .overlay(RoundedRectangle(cornerRadius: 36).stroke(Theme.line, lineWidth: 1))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)

            Button {
                mark(episode)
            } label: {
                Label("Mark watched", systemImage: "checkmark").fontWeight(.semibold).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .tint(Theme.solid)
            .foregroundStyle(Theme.onAccent)
            .padding(16)
        }
        // The hero sits on a poster under a dark gradient, so it keeps its dark-mode colours.
        .environment(\.colorScheme, .dark)
    }
}
