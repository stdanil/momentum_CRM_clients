import SwiftUI
import MomentumCore

struct StatusPill: View {
    let status: MomentumStatus

    var body: some View {
        Text(status.rawValue)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .foregroundColor(color)
            .clipShape(Capsule())
    }

    private var color: Color {
        switch status {
        case .active: return .green
        case .soon: return .yellow
        case .paused: return .red
        case .fixed: return .blue
        }
    }
}

struct ClientCardView: View {
    let client: Client
    let summary: MomentumSummary
    let quickAdd: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color.blue.opacity(0.3))
                .frame(width: 44, height: 44)
                .overlay(Text(String(client.name.prefix(1))).foregroundColor(.white))

            VStack(alignment: .leading, spacing: 6) {
                Text(client.name)
                    .font(.headline)
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text("€\(summary.currentPrice)")
                    .font(.title2.weight(.bold))
                StatusPill(status: summary.momentumStatus)
            }

            Button(action: quickAdd) {
                Image(systemName: "plus.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundColor(.blue)
        }
        .padding()
        .background(Color.black.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.4), radius: 12, x: 0, y: 6)
    }

    private var statusText: String {
        guard let lastSessionDate = summary.lastSessionDate else {
            return "No sessions yet"
        }
        switch summary.momentumStatus {
        case .paused:
            let days = Calendar.current.dateComponents([.day], from: lastSessionDate, to: Date()).day ?? 0
            return "Paused since \(days) days"
        case .fixed:
            return "Fixed price unlocked"
        default:
            if let expiresAt = summary.momentumExpiresAt {
                let days = Calendar.current.dateComponents([.day], from: Date(), to: expiresAt).day ?? 0
                return "Expires in \(max(days, 0)) days"
            }
            return "Momentum active"
        }
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("Momentum")
                .font(.largeTitle.weight(.bold))
            Text("Select a client to see their momentum history.")
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
    }
}

struct KeyboardHint: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.white.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
