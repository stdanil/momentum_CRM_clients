import SwiftUI
import MomentumCore

struct ClientProfileView: View {
    @EnvironmentObject var state: AppState
    let client: Client
    @State private var showingAddSession = false
    @State private var exportResult: String?

    var body: some View {
        let summary = state.summary(for: client)
        let sessions = state.sessionsByClient[client.id] ?? []

        VStack(alignment: .leading, spacing: 24) {
            header(summary: summary)
            momentumCard(summary: summary)
            sessionsTimeline(sessions: sessions)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .sheet(isPresented: $showingAddSession) {
            AddSessionView(client: client)
        }
        .alert("Export", isPresented: Binding(
            get: { exportResult != nil },
            set: { _ in exportResult = nil }
        )) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(exportResult ?? "")
        }
    }

    private func header(summary: MomentumSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(client.name)
                .font(.largeTitle.weight(.bold))
            Text(client.contact)
                .foregroundColor(.gray)
            if !client.tags.isEmpty {
                Text(client.tags.joined(separator: " • "))
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            HStack(spacing: 12) {
                Button("Add Session") { showingAddSession = true }
                    .keyboardShortcut(.return)
                    .buttonStyle(.borderedProminent)
                Button("Apply Referral Bonus") { }
                Button("Edit") { }
                Button("Export History") {
                    if let url = state.exportHistoryCSV(for: client) {
                        exportResult = "Saved to \(url.lastPathComponent)"
                    } else {
                        exportResult = "Export failed"
                    }
                }
            }
        }
    }

    private func momentumCard(summary: MomentumSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Momentum")
                    .font(.title2.weight(.bold))
                Spacer()
                StatusPill(status: summary.momentumStatus)
            }
            Text("€\(summary.currentPrice)")
                .font(.system(size: 40, weight: .bold))
            if let expiresAt = summary.momentumExpiresAt {
                Text("Expires \(expiresAt.formatted(date: .abbreviated, time: .omitted))")
                    .foregroundColor(.gray)
            } else if summary.momentumStatus == .fixed {
                Text("Fixed price for all future sessions")
                    .foregroundColor(.gray)
            } else {
                Text("No active cycle")
                    .foregroundColor(.gray)
            }
        }
        .padding(20)
        .frame(maxWidth: 420)
        .background(Color.blue.opacity(0.2))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sessionsTimeline(sessions: [Session]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sessions")
                .font(.title3.weight(.semibold))
            ForEach(sessions.sorted { $0.date > $1.date }) { session in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.headline)
                        if let notes = session.notes {
                            Text(notes)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    Spacer()
                    Text("€\(session.price)")
                        .font(.headline)
                }
                .padding(12)
                .background(Color.black.opacity(0.6))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }
}
