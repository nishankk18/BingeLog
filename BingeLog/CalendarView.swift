import SwiftData
import SwiftUI

struct CalendarView: View {
    // shortcut: loads every episode and filters in memory, fine for a personal library;
    // move the date filter into the query if it ever feels slow.
    @Query(sort: \Episode.airDate) private var episodes: [Episode]
    @Query(filter: #Predicate<Movie> { $0.watchedAt == nil && $0.releaseDate != nil }) private var movies: [Movie]
    @Environment(\.modelContext) private var context
    @State private var week: Int? = 0 // weeks from the one starting today
    @State private var selected: Date?
    private let weeks = Array(-8...26)

    var body: some View {
        NavigationStack {
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            let byDay = Dictionary(grouping: episodes.filter { $0.airDate != nil && $0.show != nil }) { $0.airDate! }
                .mapValues(\.ordered)
            let moviesByDay = Dictionary(grouping: movies) { $0.releaseDate! }
            let start = day(7 * (week ?? 0), from: today)
            let days = (0..<7).map { day($0, from: start) }
                .filter { (byDay[$0] != nil || moviesByDay[$0] != nil) && (selected == nil || $0 == selected) }

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        arrow("Previous week", "chevron.left", by: -1)
                        Text((start..<day(6, from: start)).formatted(.interval.month(.wide).day()))
                            .font(.title2.weight(.regular))
                            .frame(maxWidth: .infinity)
                        arrow("Next week", "chevron.right", by: 1)
                    }

                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 0) {
                            ForEach(weeks, id: \.self) { index in
                                HStack(spacing: 6) {
                                    ForEach(0..<7, id: \.self) { offset in
                                        let date = day(7 * index + offset, from: today)
                                        dayCell(date, isToday: date == today, hasEpisodes: byDay[date] != nil || moviesByDay[date] != nil)
                                    }
                                }
                                .containerRelativeFrame(.horizontal)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.paging)
                    .scrollPosition(id: $week)
                    .scrollIndicators(.hidden)

                    ForEach(days, id: \.self) { date in
                        SectionLabel(date == today ? "Today" : date.formatted(.dateTime.weekday(.wide).month().day()))
                        let count = calendar.dateComponents([.day], from: today, to: date).day ?? 0
                        ForEach(byDay[date] ?? []) { episode in
                            ShowRow(show: episode.show!, episode: episode) {
                                when(count, past: episode.watchedAt != nil ? "Watched" : "Aired")
                            }
                        }
                        ForEach(moviesByDay[date] ?? []) { movie in
                            HStack(spacing: 12) {
                                NavigationLink(value: movie.ref) {
                                    HStack(spacing: 12) {
                                        Poster(path: movie.posterPath)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(movie.title).font(.headline.weight(.medium))
                                            Text("Movie release").font(.subheadline).foregroundStyle(.secondary)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                when(count, past: "Released")
                            }
                            .card(padding: 12)
                        }
                    }
                    if days.isEmpty {
                        ContentUnavailableView(selected == nil ? "Nothing this week" : "Nothing on this day",
                                               systemImage: "calendar",
                                               description: Text("Episodes of your shows and movies on your watchlist appear on the day they come out."))
                            .padding(.top, 24)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background { GlowBackground() }
            .refreshable { await Library(context: context).refreshAll() }
            .onChange(of: week) { selected = nil }
            .navigationTitle("Calendar")
            .showDestinations()
        }
    }

    private func day(_ offset: Int, from date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: date)!
    }

    @ViewBuilder private func when(_ count: Int, past: String) -> some View {
        if count == 0 {
            Chip("New")
        } else {
            Text(count == 1 ? "Tomorrow" : count > 1 ? "in \(count) days" : past)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func arrow(_ label: String, _ icon: String, by step: Int) -> some View {
        let target = (week ?? 0) + step
        return Button(label, systemImage: icon) {
            withAnimation { week = target }
        }
        .labelStyle(.iconOnly)
        .foregroundStyle(.primary)
        .glassCircle()
        .disabled(!weeks.contains(target))
    }

    private func dayCell(_ date: Date, isToday: Bool, hasEpisodes: Bool) -> some View {
        let isSelected = date == selected
        return Button {
            withAnimation(.snappy) { selected = isSelected ? nil : date }
        } label: {
            VStack(spacing: 8) {
                Text(isToday ? "Today" : date.formatted(.dateTime.weekday(.abbreviated)))
                    .font(.caption)
                    .foregroundStyle(isToday || isSelected ? .primary : .secondary)
                Text(date.formatted(.dateTime.day()))
                    .font(.subheadline.weight(isToday || isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Theme.onAccent : .primary)
                    .frame(width: 40, height: 40)
                    .background(isSelected ? Theme.solid : isToday ? Theme.dim : .clear, in: .circle)
                    .overlay(Circle().stroke(hasEpisodes ? Theme.accent : Theme.dim, lineWidth: hasEpisodes ? 3 : 2))
            }
            .frame(maxWidth: .infinity, minHeight: 68)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide).month().day())), \(hasEpisodes ? "has releases" : "no releases")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
