import SwiftData
import SwiftUI

struct CalendarView: View {
    // shortcut: loads every episode and filters in memory, fine for a personal library;
    // move the date filter into the query if it ever feels slow.
    @Query(sort: \Episode.airDate) private var episodes: [Episode]
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            let upcoming = episodes.filter { ($0.airDate ?? .distantPast) >= today && $0.show != nil }
            let byDay = Dictionary(grouping: upcoming) { $0.airDate! }.mapValues(\.ordered)
            let days = byDay.keys.sorted()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    let end = calendar.date(byAdding: .day, value: 6, to: today)!
                    Text("\(today.formatted(.dateTime.month(.wide).day())) – \(end.formatted(.dateTime.day()))")
                        .font(.title2.weight(.regular))
                        .frame(maxWidth: .infinity)
                    HStack(spacing: 6) {
                        ForEach(0..<7, id: \.self) { offset in
                            let day = calendar.date(byAdding: .day, value: offset, to: today)!
                            weekCell(day, isToday: offset == 0, hasEpisodes: byDay[day] != nil)
                        }
                    }
                    ForEach(days, id: \.self) { day in
                        let isToday = day == today
                        SectionLabel(isToday ? "Today" : day.formatted(.dateTime.weekday(.wide).month().day()),
                                     color: isToday ? .primary : .secondary)
                        ForEach(byDay[day]!) { episode in
                            ShowRow(show: episode.show!, episode: episode) {
                                if isToday {
                                    Chip("New")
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
            .background { GlowBackground() }
            .refreshable { await Library(context: context).refreshAll() }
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
        VStack(spacing: 8) {
            Text(day.formatted(.dateTime.weekday(.abbreviated)))
                .font(.caption)
                .foregroundStyle(isToday ? .primary : .secondary)
            Text(day.formatted(.dateTime.day()))
                .font(.subheadline.weight(isToday ? .semibold : .regular))
                .foregroundStyle(isToday ? Theme.onAccent : .primary)
                .frame(width: 40, height: 40)
                .background(isToday ? Color.white : .clear, in: .circle)
                .overlay(Circle().stroke(hasEpisodes ? Theme.accent : Theme.dim, lineWidth: hasEpisodes ? 3 : 2))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).day())), \(hasEpisodes ? "has episodes" : "no episodes")")
    }
}
