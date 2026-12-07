import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query private var episodes: [Episode]
    @Query private var movies: [Movie]

    var body: some View {
        NavigationStack {
            let stats = Stats(episodes: episodes, movies: movies)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Time watched").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                        Text(duration(stats.minutes)).font(.system(size: 48, weight: .regular)).monospacedDigit()
                        Text("\(duration(stats.minutesThisMonth)) this month").font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(LinearGradient(colors: [Theme.violet.opacity(0.6), Theme.pink.opacity(0.35)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 32))
                    .overlay(RoundedRectangle(cornerRadius: 32).stroke(Theme.line, lineWidth: 1))

                    HStack(spacing: 12) {
                        tile(stats.episodes, "Episodes")
                        tile(stats.shows, "Shows")
                        tile(stats.movies, "Movies")
                    }

                    if !stats.byMonth.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("Episodes per month")
                            Chart(stats.byMonth.suffix(6), id: \.month) { item in
                                BarMark(x: .value("Month", item.month, unit: .month), y: .value("Episodes", item.episodes))
                                    .foregroundStyle(Theme.palette[Calendar.current.component(.month, from: item.month) % Theme.palette.count].gradient)
                                    .cornerRadius(5)
                            }
                            .chartXAxis { AxisMarks(values: .stride(by: .month)) { AxisValueLabel(format: .dateTime.month(.abbreviated)) } }
                            .frame(height: 140)
                        }
                        .card(padding: 16)
                    }

                    if !stats.byGenre.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("Hours by genre")
                            Chart(Array(stats.byGenre.prefix(6).enumerated()), id: \.element.genre) { index, item in
                                BarMark(x: .value("Hours", Double(item.minutes) / 60), y: .value("Genre", item.genre), height: 8)
                                    .foregroundStyle(Theme.palette[index % Theme.palette.count].gradient)
                                    .cornerRadius(4)
                                    .annotation(position: .trailing) {
                                        Text("\((Double(item.minutes) / 60).formatted(.number.precision(.fractionLength(0...1)))) h")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                            }
                            .chartXAxis(.hidden)
                            .frame(height: CGFloat(min(stats.byGenre.count, 6)) * 34)
                        }
                        .card(padding: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background { GlowBackground() }
            .overlay {
                if stats.episodes + stats.movies == 0 {
                    ContentUnavailableView("No stats yet", systemImage: "chart.bar", description: Text("Mark episodes or movies watched to see your totals."))
                        .background(Theme.ground)
                }
            }
            .navigationTitle("Stats")
        }
    }

    private func duration(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.days, .hours, .minutes], width: .narrow))
    }

    private func tile(_ value: Int, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value.formatted()).font(.title.weight(.regular)).monospacedDigit()
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
