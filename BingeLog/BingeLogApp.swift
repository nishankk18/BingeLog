import BackgroundTasks
import SwiftData
import SwiftUI

private let refreshTaskID = "com.bingelog.refresh"

@main
struct BingeLogApp: App {
    @Environment(\.scenePhase) private var phase
    @State private var tab = AppTab.upNext
    @AppStorage("appearance") private var appearance = Appearance.dark
    private let container: ModelContainer

    init() {
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: UIFont.systemFont(ofSize: 36, weight: .regular)]
        let schema = Schema([Show.self, Episode.self, Movie.self])
        do {
            // Syncs through the iCloud container named in the entitlements.
            container = try ModelContainer(for: schema, configurations: ModelConfiguration(cloudKitDatabase: .automatic))
        } catch {
            do {
                // iCloud unavailable for this build: keep working on-device rather than refusing to open.
                container = try ModelContainer(for: schema, configurations: ModelConfiguration(cloudKitDatabase: .none))
            } catch {
                fatalError("Could not open the library: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                Tab(value: AppTab.upNext) { UpNextView().toolbar(.hidden, for: .tabBar) }
                Tab(value: AppTab.calendar) { CalendarView().toolbar(.hidden, for: .tabBar) }
                Tab(value: AppTab.stats) { StatsView().toolbar(.hidden, for: .tabBar) }
                Tab(value: AppTab.discover) { DiscoverView().toolbar(.hidden, for: .tabBar) }
            }
            .safeAreaInset(edge: .bottom) { GlassTabBar(selection: $tab) }
            .tint(Theme.accent)
            .preferredColorScheme(appearance.scheme)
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

enum AppTab: String, CaseIterable {
    case upNext = "Up Next", calendar = "Calendar", stats = "Stats", discover = "Discover"

    var icon: String {
        switch self {
        case .upNext: "play"
        case .calendar: "calendar"
        case .stats: "chart.bar"
        case .discover: "magnifyingglass"
        }
    }
}

/// Floating glass pill of icon tabs, with search as its own round button.
struct GlassTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                ForEach([AppTab.upNext, .calendar, .stats], id: \.self) { button($0) }
            }
            .padding(6)
            .background(.ultraThinMaterial, in: .capsule)
            .overlay(Capsule().stroke(Theme.dim, lineWidth: 1))

            button(.discover)
                .padding(6)
                .background(.ultraThinMaterial, in: .circle)
                .overlay(Circle().stroke(Theme.dim, lineWidth: 1))
        }
        .padding(.bottom, 4)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func button(_ tab: AppTab) -> some View {
        let selected = selection == tab
        return Button {
            withAnimation(.snappy) { selection = tab }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: tab.icon).symbolVariant(.fill).font(.system(size: 19, weight: .semibold))
                if selected, tab != .discover {
                    Text(tab.rawValue).font(.subheadline.weight(.semibold)).fixedSize()
                }
            }
            .foregroundStyle(selected ? Theme.onAccent : .primary.opacity(0.85))
            // Search is a true circle; the other tabs are pills that grow with their label.
            .padding(.horizontal, tab == .discover ? 0 : 18)
            .frame(minWidth: tab == .discover ? 48 : 52, minHeight: 48)
            .background(selected ? Theme.solid : .clear, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
