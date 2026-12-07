import SwiftData
import SwiftUI

struct UpNextView: View {
    @Query(sort: \Show.name) private var shows: [Show]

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
                                    withAnimation { episode.watchedAt = .now }
                                }
                                .labelStyle(.iconOnly)
                                .fontWeight(.bold)
                                .frame(width: 44, height: 44)
                                .overlay(Circle().stroke(Theme.accent, lineWidth: 1.5))
                            }
                        }
                    }
                    if !caughtUp.isEmpty {
                        SectionLabel("Caught up")
                        ScrollView(.horizontal) {
                            HStack(spacing: 10) {
                                ForEach(caughtUp) { show in
                                    NavigationLink(value: ShowRef(id: show.id, name: show.name)) {
                                        Poster(path: show.posterPath, width: 64, radius: 10)
                                    }
                                    .accessibilityLabel(show.name)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background(Theme.ground)
            .overlay {
                if shows.isEmpty {
                    ContentUnavailableView("No shows yet", systemImage: "tv", description: Text("Find a show in Discover to start tracking it."))
                }
            }
            .navigationTitle("Up Next")
            .showDestinations()
        }
    }

    private func hero(_ show: Show, _ episode: Episode) -> some View {
        VStack(spacing: 14) {
            NavigationLink(value: ShowRef(id: show.id, name: show.name)) {
                HStack(alignment: .top, spacing: 14) {
                    Poster(path: show.posterPath, width: 104, radius: 14)
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel("Continue watching", color: Theme.accent)
                        Text(show.name).font(.title2.bold())
                        Text("\(episode.code) · \(episode.name)").font(.callout)
                        if let runtime = episode.runtime {
                            Text("\(runtime) min").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        ProgressView(value: Double(show.watchedCount), total: Double(max(show.episodes.count, 1)))
                        Text("\(show.watchedCount) of \(show.episodes.count) watched")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation { episode.watchedAt = .now }
            } label: {
                Text("Mark watched").fontWeight(.semibold).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .foregroundStyle(Theme.onAccent)
        }
        .card(radius: 24, padding: 16)
    }
}
