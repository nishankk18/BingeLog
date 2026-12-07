import SwiftData
import SwiftUI

struct CalendarView: View {
    // shortcut: loads every episode and filters in memory, fine for a personal library;
    // move the date filter into the query if it ever feels slow.
    @Query(sort: \Episode.airDate) private var episodes: [Episode]

    var body: some View {
        NavigationStack {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            let upcoming = episodes.filter { ($0.airDate ?? .distantPast) >= today && $0.show != nil }
            let byDay = Dictionary(grouping: upcoming) { $0.airDate! }
            let days = byDay.keys.sorted()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 6) {
                        ForEach(0..<7, id: \.self) { offset in
                            let day = calendar.date(byAdding: .day, value: offset, to: today)!
                            weekCell(day, isToday: offset == 0, hasEpisodes: byDay[day] != nil)
                        }
                    }
                    ForEach(days, id: \.self) { day in
                        let isToday = day == today
                        SectionLabel(isToday ? "Today" : day.formatted(.dateTime.weekday(.wide).month().day()),
                                     color: isToday ? Theme.accent : .secondary)
                        ForEach(byDay[day]!) { episode in
                            ShowRow(show: episode.show!, episode: episode) {
                                if isToday {
                                    Text("New")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.accent)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Theme.accent.opacity(0.18), in: .capsule)
                                } else {
                                    let count = calendar.dateComponents([.day], from: today, to: day).day ?? 0
                                    Text(count == 1 ? "Tomorrow" : "in \(count) days")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background(Theme.ground)
            .overlay(alignment: .center) {
                if days.isEmpty {
                    ContentUnavailableView("Nothing scheduled", systemImage: "calendar", description: Text("Upcoming episodes of your shows appear here."))
                        .padding(.top, 80)
                }
            }
            .navigationTitle("Calendar")
            .showDestinations()
        }
    }

    private func weekCell(_ day: Date, isToday: Bool, hasEpisodes: Bool) -> some View {
        VStack(spacing: 2) {
            Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased()).font(.caption2.weight(.semibold))
            Text(day.formatted(.dateTime.day())).font(.headline)
            Circle()
                .fill(hasEpisodes ? (isToday ? Theme.onAccent : Theme.accent) : .clear)
                .frame(width: 5, height: 5)
        }
        .foregroundStyle(isToday ? Theme.onAccent : .primary)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(isToday ? Theme.accent : Theme.card, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).day())), \(hasEpisodes ? "has episodes" : "no episodes")")
    }
}
