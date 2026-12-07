import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query private var episodes: [Episode]

    var body: some View {
        NavigationStack {
            let stats = Stats(episodes: episodes)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        SectionLabel("Time watched", color: Theme.accent)
                        Text(duration(stats.minutes)).font(.system(.largeTitle, weight: .bold)).monospacedDigit()
                        Text("\(duration(stats.minutesThisMonth)) this month").font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card(radius: 24, padding: 18)

                    HStack(spacing: 12) {
                        tile(stats.episodes, "Episodes")
                        tile(stats.shows, "Shows")
                    }

                    if !stats.byMonth.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel("Episodes per month")
                            Chart(stats.byMonth.suffix(6), id: \.month) { item in
                                BarMark(x: .value("Month", item.month, unit: .month), y: .value("Episodes", item.episodes))
                                    .foregroundStyle(item.month == stats.thisMonth ? Theme.accent : Theme.dim)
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
                            Chart(stats.byGenre.prefix(6), id: \.genre) { item in
                                BarMark(x: .value("Hours", Double(item.minutes) / 60), y: .value("Genre", item.genre), height: 8)
                                    .foregroundStyle(Theme.accent)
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
            .background(Theme.ground)
            .overlay {
                if stats.episodes == 0 {
                    ContentUnavailableView("No stats yet", systemImage: "chart.bar", description: Text("Mark episodes watched to see your totals."))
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
            Text(value.formatted()).font(.title.bold()).monospacedDigit()
            Text(label).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
