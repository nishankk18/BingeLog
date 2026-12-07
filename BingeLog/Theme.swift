import SwiftUI

enum Theme {
    static let ground = Color(hex: 0x0E0F13)
    static let card = Color(hex: 0x1B1D24)
    static let line = Color(hex: 0x2A2D37)
    static let dim = Color(hex: 0x3A3E4A)
    static let accent = Color(hex: 0xF5B544)
    static let onAccent = Color(hex: 0x17130A)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension View {
    func card(radius: CGFloat = 18, padding: CGFloat = 10) -> some View {
        self.padding(padding).background(Theme.card, in: .rect(cornerRadius: radius))
    }

    /// Every tab pushes show pages the same way.
    func showDestinations() -> some View {
        navigationDestination(for: ShowRef.self) { ShowDetailView(ref: $0) }
    }
}

struct SectionLabel: View {
    let title: String
    var color: Color = .secondary

    init(_ title: String, color: Color = .secondary) {
        self.title = title
        self.color = color
    }

    var body: some View {
        Text(title.uppercased())
            .font(.footnote.weight(.semibold))
            .kerning(1)
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

/// TMDB image. `width: nil` fills the available width.
struct Poster: View {
    let path: String?
    var width: CGFloat? = 44
    var ratio: CGFloat = 1.5 // height over width
    var radius: CGFloat = 8

    var body: some View {
        Theme.line
            .aspectRatio(1 / ratio, contentMode: .fit)
            .overlay {
                AsyncImage(url: path.flatMap { URL(string: "https://image.tmdb.org/t/p/w342\($0)") }) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Color.clear
                }
            }
            .clipShape(.rect(cornerRadius: radius))
            .frame(width: width)
            .accessibilityHidden(true)
    }
}

/// Poster, title and episode line, as used in Up Next and Calendar rows.
struct ShowRow<Trailing: View>: View {
    let show: Show
    let episode: Episode
    var showsProgress = false
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            NavigationLink(value: ShowRef(id: show.id, name: show.name)) {
                HStack(spacing: 12) {
                    Poster(path: show.posterPath)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(show.name).font(.headline)
                        Text("\(episode.code) · \(episode.name)").font(.subheadline).foregroundStyle(.secondary)
                        if showsProgress {
                            ProgressView(value: Double(show.watchedCount), total: Double(max(show.episodes.count, 1)))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            trailing
        }
        .card()
    }
}
