import SwiftUI

enum Theme {
    // Each colour has a light-mode and a dark-mode value.
    static let ground = Color(light: 0xF6F1F8, dark: 0x0F0D12)
    static let card = Color(light: 0xFFFFFF, dark: 0xFFFFFF, lightAlpha: 0.6, darkAlpha: 0.07)
    static let line = Color(light: 0x000000, dark: 0xFFFFFF, lightAlpha: 0.08, darkAlpha: 0.12)
    static let dim = Color(light: 0x000000, dark: 0xFFFFFF, lightAlpha: 0.14, darkAlpha: 0.2)
    static let accent = Color(light: 0xB5379F, dark: 0xF0A6E8)
    /// Fill of the selected pill, chips and primary buttons: white in dark mode, near-black in light.
    static let solid = Color(light: 0x1B1320, dark: 0xFFFFFF)
    /// Text and icons on `solid` and on `accent`.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x1B1320)
    static let violet = Color(hex: 0x9B4DCA)
    static let pink = Color(hex: 0xE46BB3)
    /// Chart colours: pastel on the dark ground, deeper on the light one.
    static let palette: [Color] = zip([0xC43FB4, 0x1E8FD6, 0xD98200, 0x1FA86A, 0x7A55E0, 0xE0496A],
                                      [0xF0A6E8, 0x7FD1FF, 0xFFC56B, 0x7BE3B0, 0xB69CFF, 0xFF8FA3])
        .map { Color(light: $0, dark: $1) }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(light: UInt32, dark: UInt32, lightAlpha: Double = 1, darkAlpha: Double = 1) {
        // @Sendable keeps this off the main actor: SwiftUI also resolves colours on background threads.
        self.init(uiColor: UIColor { @Sendable traits in
            let isDark = traits.userInterfaceStyle == .dark
            let hex = isDark ? dark : light
            return UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: isDark ? darkAlpha : lightAlpha)
        })
    }
}

/// Ground colour with soft violet, pink and amber glows, fainter in light mode.
struct GlowBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Theme.ground
            RadialGradient(colors: [Theme.violet.opacity(0.55), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Theme.pink.opacity(0.3), .clear], center: UnitPoint(x: 0, y: 0.6), startRadius: 0, endRadius: 360)
            RadialGradient(colors: [Color(hex: 0xF2A65A).opacity(0.16), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 300)
        }
        .opacity(scheme == .dark ? 1 : 0.45)
        .background(Theme.ground)
        .ignoresSafeArea()
    }
}

func tmdbImage(_ path: String?, size: String = "w342") -> URL? {
    path.flatMap { URL(string: "https://image.tmdb.org/t/p/\(size)\($0)") }
}

extension View {
    /// Glass card: faint fill with a thin light outline.
    func card(radius: CGFloat = 26, padding: CGFloat = 10) -> some View {
        self.padding(padding)
            .background(Theme.card, in: .rect(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
    }

    /// Round glass button face, 44 pt.
    func glassCircle() -> some View {
        frame(width: 44, height: 44)
            .background(Theme.card, in: .circle)
            .overlay(Circle().stroke(Theme.dim, lineWidth: 1))
    }

    /// Every tab pushes show and movie pages the same way.
    func showDestinations() -> some View {
        navigationDestination(for: ShowRef.self) { ref in
            if ref.isMovie { MovieDetailView(ref: ref) } else { ShowDetailView(ref: ref) }
        }
    }
}

struct SectionLabel: View {
    let title: String
    var color: Color = .primary

    init(_ title: String, color: Color = .primary) {
        self.title = title
        self.color = color
    }

    var body: some View {
        Text(title)
            .font(.title3.weight(.medium))
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Small white capsule label, e.g. "New" or "Continue".
struct Chip: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Theme.solid, in: .capsule)
    }
}

/// TMDB image. `width: nil` fills the available width.
struct Poster: View {
    let path: String?
    var width: CGFloat? = 44
    var ratio: CGFloat = 1.5 // height over width
    var radius: CGFloat = 12
    @State private var image: UIImage?

    var body: some View {
        Theme.line
            .aspectRatio(1 / ratio, contentMode: .fit)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() }
            }
            .clipShape(.rect(cornerRadius: radius))
            .frame(width: width)
            .accessibilityHidden(true)
            // Not AsyncImage: it stays blank for good once a load is cancelled (scrolling, list updates).
            // This task starts again each time the poster appears; URLSession's cache makes repeats cheap.
            .task(id: path) {
                guard image == nil || path == nil, let url = tmdbImage(path) else { return }
                if let (data, _) = try? await URLSession.shared.data(from: url) { image = UIImage(data: data) }
            }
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
                        Text(show.name).font(.headline.weight(.medium))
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
        .card(padding: 12)
    }
}

/// Glass segmented control: the selected option is a white capsule that slides between segments.
struct PillPicker<Value: Hashable>: View {
    let options: [(value: Value, title: String, icon: String)]
    @Binding var selection: Value
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    withAnimation(.snappy) { selection = option.value }
                } label: {
                    Label(option.title, systemImage: option.icon)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .foregroundStyle(selected ? Theme.onAccent : .primary.opacity(0.85))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if selected { Capsule().fill(Theme.solid).matchedGeometryEffect(id: "selection", in: namespace) }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(5)
        .background(Theme.card, in: .capsule)
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        .sensoryFeedback(.selection, trigger: selection)
    }
}
