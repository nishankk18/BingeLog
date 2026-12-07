import SwiftUI
import UserNotifications

enum Appearance: String, CaseIterable {
    case system, light, dark

    var scheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct SettingsView: View {
    @AppStorage("appearance") private var appearance = Appearance.dark
    @AppStorage("hideSynopses") private var hideSynopses = false
    @AppStorage("episodeAlerts") private var episodeAlerts = true
    @AppStorage("movieAlerts") private var movieAlerts = true
    @AppStorage("alertMinutes") private var alertMinutes = 540 // minutes after midnight
    @AppStorage("alertLeadDays") private var alertLeadDays = 0
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @State private var refreshing = false
    @State private var lastRefresh = UserDefaults.standard.object(forKey: "lastRefresh") as? Date
    @State private var alertsDenied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel("Appearance")
                PillPicker(options: [(Appearance.system, "System", "circle.lefthalf.filled"),
                                     (.light, "Light", "sun.max.fill"),
                                     (.dark, "Dark", "moon.fill")],
                           selection: $appearance)

                SectionLabel("Spoilers").padding(.top, 8)
                Toggle(isOn: $hideSynopses) {
                    row("Hide synopses until watched", "An episode's summary appears once you mark it watched.")
                }
                .card(padding: 16)

                SectionLabel("Alerts").padding(.top, 8)
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: $episodeAlerts) { row("New episodes", "On the day an episode airs.") }
                    Divider().overlay(Theme.line)
                    Toggle(isOn: $movieAlerts) { row("Movie releases", "On the day a watchlist movie comes out.") }
                    if episodeAlerts || movieAlerts {
                        Divider().overlay(Theme.line)
                        DatePicker(selection: alertTime, displayedComponents: .hourAndMinute) {
                            row("Alert time", "When alerts arrive on the day.")
                        }
                        Divider().overlay(Theme.line)
                        HStack {
                            row("Early reminder", "An extra alert ahead of the release.")
                            Spacer()
                            Picker("Early reminder", selection: $alertLeadDays) {
                                Text("None").tag(0)
                                Text("1 day before").tag(1)
                                Text("3 days before").tag(3)
                                Text("1 week before").tag(7)
                            }
                            .labelsHidden()
                        }
                    }
                    if alertsDenied, episodeAlerts || movieAlerts {
                        Divider().overlay(Theme.line)
                        Text("Notifications are turned off for BingeLog, so no alerts will arrive.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("Open notification settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                        }
                        .font(.footnote.weight(.semibold))
                    }
                }
                .card(padding: 16)

                SectionLabel("Library").padding(.top, 8)
                VStack(alignment: .leading, spacing: 14) {
                    let signedIn = FileManager.default.ubiquityIdentityToken != nil
                    HStack {
                        row("iCloud sync", signedIn ? "Your library is backed up and follows you to a new iPhone."
                            : "Sign in to iCloud on this iPhone to back up your library.")
                        Spacer()
                        Text(signedIn ? "On" : "Off").foregroundStyle(.secondary)
                    }
                    Divider().overlay(Theme.line)
                    HStack {
                        row("Show and movie data", lastRefresh.map { "Updated \($0.formatted(.relative(presentation: .named)))." } ?? "Not updated yet.")
                        Spacer()
                        if refreshing {
                            ProgressView()
                        } else {
                            Button("Update now") {
                                refreshing = true
                                Task {
                                    await Library(context: context).refreshAll()
                                    lastRefresh = UserDefaults.standard.object(forKey: "lastRefresh") as? Date
                                    refreshing = false
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                    }
                }
                .card(padding: 16)

                SectionLabel("About").padding(.top, 8)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "").foregroundStyle(.secondary)
                    }
                    Divider().overlay(Theme.line)
                    Text("This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming availability provided by JustWatch.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .card(padding: 16)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 90) // clears the floating tab bar
        }
        .background { GlowBackground() }
        .navigationTitle("Settings")
        .task { await checkPermission() }
        .onChange(of: [episodeAlerts ? 1 : 0, movieAlerts ? 1 : 0, alertMinutes, alertLeadDays]) {
            Task {
                await Library(context: context).rescheduleAlerts()
                await checkPermission()
            }
        }
    }

    /// The stored minutes shown as a time of day for the picker.
    private var alertTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: alertMinutes / 60, minute: alertMinutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            alertMinutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
        }
    }

    private func row(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
            Text(detail).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func checkPermission() async {
        alertsDenied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }
}
