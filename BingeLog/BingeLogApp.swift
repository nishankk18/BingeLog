import BackgroundTasks
import SwiftData
import SwiftUI

private let refreshTaskID = "com.bingelog.refresh"

@main
struct BingeLogApp: App {
    @Environment(\.scenePhase) private var phase
    private let container: ModelContainer

    init() {
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFont.systemFont(ofSize: 36, weight: .regular)]
        do {
            container = try ModelContainer(for: Show.self, Episode.self, Movie.self)
        } catch {
            fatalError("Could not open the library: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                Tab("Up Next", systemImage: "play.circle") { UpNextView() }
                Tab("Calendar", systemImage: "calendar") { CalendarView() }
                Tab("Discover", systemImage: "magnifyingglass") { DiscoverView() }
                Tab("Stats", systemImage: "chart.bar") { StatsView() }
            }
            .tint(Theme.accent)
            .preferredColorScheme(.dark)
            .task { await Library(context: container.mainContext).refreshIfStale() }
        }
        .modelContainer(container)
        .onChange(of: phase) {
            guard phase == .background else { return }
            let request = BGAppRefreshTaskRequest(identifier: refreshTaskID)
            request.earliestBeginDate = .now.addingTimeInterval(12 * 3600)
            try? BGTaskScheduler.shared.submit(request)
        }
        .backgroundTask(.appRefresh(refreshTaskID)) { [container] in
            await Library.refresh(in: container)
        }
    }
}
