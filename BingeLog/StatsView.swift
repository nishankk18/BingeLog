import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query private var episodes: [Episode]
    @Query private var movies: [Movie]

    var body: some View {
        NavigationStack {
            let stats = Stats(episodes: episodes, movies: movies)
            let calendar = Calendar.current
            // The last six months always get a column, so one busy month doesn't fill the whole card.
            let months = (0..<6).reversed().map { back -> (month: Date, episodes: Int) in
                let month = calendar.date(byAdding: .month, value: -back, to: stats.thisMonth)!
                return (month, stats.byMonth.first { $0.month == month }?.episodes ?? 0)
            }
            let genres = Array(stats.byGenre.prefix(5))
            let topShows = Dictionary(grouping: episodes.filter { $0.watchedAt != nil && $0.show != nil }) { $0.show!.id }
                .values
                .map { (show: $0[0].show!, episodes: $0.count, minutes: $0.reduce(0) { $0 + ($1.runtime ?? 0) }) }
                .sorted { ($1.minutes, $0.show.name) < ($0.minutes, $1.show.name) }
                .prefix(3)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Time watched").font(.subheadline).foregroundStyle(.primary.opacity(0.8))
                        Text(duration(stats.minutes)).font(.system(size: 52, weight: .regular)).monospacedDigit()
                            .minimumScaleFactor(0.6).lineLimit(1)
                        Chip("\(duration(stats.minutesThisMonth)) this month")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .background(LinearGradient(colors: [Theme.violet.opacity(0.6), Theme.pink.opacity(0.35)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 36))
                    .overlay(RoundedRectangle(cornerRadius: 36).stroke(Theme.line, lineWidth: 1))
                    .accessibilityElement(children: .combine)

                    HStack(spacing: 12) {
                        tile(stats.episodes, "Episodes", "play.fill", Theme.palette[0])
                        tile(stats.shows, "Shows", "tv.fill", Theme.palette[1])
                        tile(stats.movies, "Movies", "film.fill", Theme.palette[2])
                    }

                    SectionLabel("Last 6 months")
                    HStack(alignment: .bottom, spacing: 10) {
                        let peak = max(months.map(\.episodes).max() ?? 0, 1)
                        ForEach(Array(months.enumerated()), id: \.element.month) { index, item in
                            VStack(spacing: 8) {
                                Text("\(item.episodes)")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(item.episodes == 0 ? .secondary : .primary)
                                Capsule().fill(Theme.line)
                                    .frame(width: 26, height: 120)
                                    .overlay(alignment: .bottom) {
                                        if item.episodes > 0 {
                                            Capsule().fill(Theme.palette[index % Theme.palette.count].gradient)
                                                .frame(height: max(120 * CGFloat(item.episodes) / CGFloat(peak), 28))
                                        }
                                    }
                                Text(item.month.formatted(.dateTime.month(.abbreviated)))
                                    .font(.caption)
                                    .foregroundStyle(item.month == stats.thisMonth ? .primary : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(item.month.formatted(.dateTime.month(.wide))): \(item.episodes) episodes")
                        }
                    }
                    .card(padding: 16)

                    if !genres.isEmpty {
                        SectionLabel("Top genres")
                        HStack(spacing: 20) {
                            Chart(Array(genres.enumerated()), id: \.element.genre) { index, item in
                                SectorMark(angle: .value("Minutes", item.minutes), innerRadius: .ratio(0.68), angularInset: 2)
                                    .cornerRadius(6)
                                    .foregroundStyle(Theme.palette[index % Theme.palette.count])
                            }
                            .frame(width: 132, height: 132)
                            .overlay {
                                VStack(spacing: 0) {
                                    Text("\(stats.byGenre.count)").font(.title.weight(.regular)).monospacedDigit()
                                    Text("genres").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(genres.enumerated()), id: \.element.genre) { index, item in
                                    HStack(spacing: 8) {
                                        Circle().fill(Theme.palette[index % Theme.palette.count]).frame(width: 10, height: 10)
                                        Text(item.genre).font(.subheadline).lineLimit(1)
                                        Spacer(minLength: 4)
                                        Text("\((Double(item.minutes) / 60).formatted(.number.precision(.fractionLength(0...1)))) h")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .monospacedDigit()
                                    }
                                    .accessibilityElement(children: .combine)
                                }
                            }
                        }
                        .card(padding: 18)
                    }

                    if !topShows.isEmpty {
                        SectionLabel("Most watched")
                        ForEach(Array(topShows.enumerated()), id: \.element.show.id) { index, item in
                            NavigationLink(value: ShowRef(id: item.show.id, name: item.show.name)) {
                                HStack(spacing: 12) {
                                    Poster(path: item.show.posterPath)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.show.name).font(.headline.weight(.medium))
                                        Text("^[\(item.episodes) episode](inflect: true) · \(duration(item.minutes))")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    Text("\(index + 1)")
                                        .font(.headline)
                                        .frame(width: 36, height: 36)
                                        .background(Theme.palette[index % Theme.palette.count].opacity(0.25), in: .circle)
                                        .accessibilityHidden(true)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .card(padding: 12)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 90) // clears the floating tab bar
                .opacity(stats.episodes + stats.movies == 0 ? 0 : 1) // the empty message stands in for all-zero cards
            }
            .background { GlowBackground() }
            .overlay {
                if stats.episodes + stats.movies == 0 {
                    ContentUnavailableView("No stats yet", systemImage: "chart.bar", description: Text("Mark episodes or movies watched to see your totals."))
                }
            }
            .navigationTitle("Stats")
            .showDestinations()
        }
    }

    private func duration(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.days, .hours, .minutes], width: .narrow))
    }

    private func tile(_ value: Int, _ label: String, _ icon: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.18), in: .circle)
            VStack(alignment: .leading, spacing: 0) {
                Text(value.formatted()).font(.title.weight(.regular)).monospacedDigit()
                Text(label).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
