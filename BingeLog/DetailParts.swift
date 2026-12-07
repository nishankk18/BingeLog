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
    let items: [ShowSummary]
    var isMovie = false

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("More like this")
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: ShowRef(id: item.id, name: item.name, isMovie: isMovie)) {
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
