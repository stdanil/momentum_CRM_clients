import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        Form {
            Section("Currency") {
                TextField("Currency", text: $state.settings.currencyCode)
            }
            Section("Momentum") {
                Toggle("Reset to base price after pause", isOn: $state.settings.resetToBaseAfterPause)
                Stepper("Expiring threshold: \(state.settings.expiringThresholdDays) days", value: $state.settings.expiringThresholdDays, in: 1...14)
            }
            Section("Notifications") {
                DatePicker("Daily summary time", selection: Binding(
                    get: {
                        Calendar.current.date(from: state.settings.dailySummaryTime) ?? Date()
                    },
                    set: { newValue in
                        state.settings.dailySummaryTime = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                    }
                ), displayedComponents: .hourAndMinute)
            }
        }
        .padding(24)
        .frame(maxWidth: 520)
    }
}
