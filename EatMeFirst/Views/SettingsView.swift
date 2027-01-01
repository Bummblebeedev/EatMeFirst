import SwiftUI
import UserNotifications

struct SettingsView: View {
    @AppStorage("theme") private var theme: AppTheme = .mono
    @AppStorage("appearance") private var appearance: Appearance = .system
    @AppStorage("remindersEnabled") private var remindersEnabled = true
    @AppStorage("reminderMinutes") private var reminderMinutes = 540
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var denied = false

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        } set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            reminderMinutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section("Appearance") {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        ForEach(AppTheme.allCases) { option in
                            Button { withAnimation(.smooth) { theme = option } } label: {
                                VStack(spacing: 8) {
                                    Circle()
                                        .fill(option.accent)
                                        .frame(width: 38, height: 38)
                                        .overlay { if option == theme { Image(systemName: "checkmark").font(.headline).foregroundStyle(option.onAccent) } }
                                        .padding(5)
                                        .glassEffect(.regular.interactive(), in: .circle)
                                    Text(option.title).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(option == theme ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Toggle("Daily Reminder", isOn: $remindersEnabled)
                        .tint(theme == .mono ? .green : theme.accent)
                    if remindersEnabled {
                        DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                        if denied {
                            Button("Allow Notifications in Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                            }
                        }
                    }
                } header: { Text("Reminders") } footer: {
                    Text("You'll only hear from us when food is due today or tomorrow.")
                }
                Section("Siri") {
                    Label("“Ask Eat Me First what to eat”", systemImage: "waveform")
                }
                Section {
                    Label("Your food and photos stay on this iPhone.", systemImage: "lock.fill")
                }
                }
            }
            .scrollContentBackground(.hidden)
            .background { ThemeBackdrop() }
            .navigationTitle("Settings")
            .sensoryFeedback(.selection, trigger: theme)
            .task(id: scenePhase) {
                denied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
            }
            .onChange(of: remindersEnabled) {
                if remindersEnabled { Task { denied = !(await ReminderScheduler.requestPermission()) } }
            }
        }
    }
}
