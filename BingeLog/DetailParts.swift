import SwiftData
import SwiftUI

// Pieces shared by the show page and the movie page.

struct DetailHeader: View {
    let backdropPath: String?
    let posterPath: String?
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: 200)
                .overlay {
                    AsyncImage(url: backdropPath.flatMap { URL(string: "https://image.tmdb.org/t/p/w780\($0)") }) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Color.clear
                    }
                }
                .clipped()
                .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
                .accessibilityHidden(true)

            HStack(alignment: .bottom, spacing: 14) {
                Poster(path: posterPath, width: 96, radius: 14)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.ground, lineWidth: 3))
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.title.weight(.medium))
                    Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(.top, -48)
            .padding(.horizontal, 20)
        }
    }
}

struct ProvidersSection: View {
    let providers: [ShowDetails.Provider]

    var body: some View {
        if !providers.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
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
                            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                        }
                    }
                }
                .scrollIndicators(.hidden)
                Text("Streaming availability provided by JustWatch.").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}

struct SimilarRow: View {
    @Query private var shows: [Show]
    @Query private var movies: [Movie]
    let items: [ShowSummary]
    var isMovie = false

    var body: some View {
        if !items.isEmpty {
            let trackedIDs = Set(isMovie ? movies.map(\.id) : shows.map(\.id))
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("More like this")
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: ShowRef(id: item.id, name: item.name, isMovie: isMovie)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Poster(path: item.posterPath, width: 100, radius: 12)
                                        .overlay(alignment: .bottomTrailing) {
                                            AddBadge(id: item.id, name: item.name, isMovie: isMovie, tracked: trackedIDs.contains(item.id))
                                        }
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
    }
}

/// Full-width amber button used for the main action on a detail page.
struct PrimaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage).fontWeight(.semibold).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .tint(Theme.solid)
        .foregroundStyle(Theme.onAccent)
    }
}

var deviceRegion: String { Locale.current.region?.identifier ?? "US" }

/// Corner badge on a poster: a checkmark once added, otherwise a plus menu that adds without opening the page.
struct AddBadge: View {
    @Environment(\.modelContext) private var context
    @State private var error: String?
    let id: Int
    let name: String
    let isMovie: Bool
    let tracked: Bool

    var body: some View {
        if tracked {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Theme.onAccent, Theme.accent)
                .padding(8)
                .accessibilityLabel("Already added")
        } else {
            Menu {
                Button(isMovie ? "Add to watchlist" : "Add to my shows", systemImage: "plus") { add(watched: false) }
                Button(isMovie ? "Watched" : "Watched everything", systemImage: "checkmark") { add(watched: true) }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title)
                    .foregroundStyle(.primary, .ultraThinMaterial)
                    .padding(6)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Add \(name)")
            .alert("Can't add \(name)", isPresented: Binding(get: { error != nil }, set: { _ in error = nil })) {
            } message: { Text(error ?? "") }
        }
    }

    private func add(watched: Bool) {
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
