import Foundation
import SwiftUI
import MomentumCore

@MainActor
final class AppState: ObservableObject {
    @Published var clients: [Client] = []
    @Published var sessionsByClient: [UUID: [Session]] = [:]
    @Published var selectedClient: Client?
    @Published var searchQuery: String = ""
    @Published var filterStatus: MomentumStatus? = nil
    @Published var sortOption: SortOption = .expiresAsc
    @Published var settings = AppSettings()

    let engine = MomentumEngine()
    private let store: SQLiteStore

    enum SortOption: String, CaseIterable, Identifiable {
        case expiresAsc = "Expires soon"
        case lastSessionDesc = "Last session"
        case totalSessionsDesc = "Total sessions"

        var id: String { rawValue }
    }

    init(store: SQLiteStore) {
        self.store = store
    }

    func load() {
        do {
            clients = try store.fetchClients()
            var sessionsMap: [UUID: [Session]] = [:]
            for client in clients {
                sessionsMap[client.id] = try store.fetchSessions(for: client.id)
            }
            sessionsByClient = sessionsMap
        } catch {
            clients = sampleClients
            sessionsByClient = sampleSessions
        }
    }

    func addClient(name: String, contact: String) {
        let client = Client(name: name, contact: contact)
        do {
            try store.addClient(client)
            clients.insert(client, at: 0)
        } catch {
            clients.insert(client, at: 0)
        }
    }

    func addSession(for client: Client, session: Session) {
        do {
            try store.addSession(session)
        } catch {
            // Fallback: keep in memory
        }
        sessionsByClient[client.id, default: []].append(session)
        objectWillChange.send()
    }

    func exportHistoryCSV(for client: Client) -> URL? {
        let sessions = sessionsByClient[client.id] ?? []
        let header = \"date,price,duration,notes,usedReferralBonus,referralBonusAmount\\n\"
        let rows = sessions.map { session in
            let date = ISO8601DateFormatter().string(from: session.date)
            let duration = session.durationMinutes.map(String.init) ?? \"\"
            let notes = session.notes?.replacingOccurrences(of: \",\", with: \";\") ?? \"\"
            return \"\\(date),\\(session.price),\\(duration),\\(notes),\\(session.usedReferralBonus),\\(session.referralBonusAmount)\"
        }
        let csv = header + rows.joined(separator: \"\\n\")

        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        let filename = \"Momentum-\\(client.name.replacingOccurrences(of: \" \", with: \"-\"))-history.csv\"
        guard let url = downloads?.appendingPathComponent(filename) else { return nil }
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    func summary(for client: Client) -> MomentumSummary {
        let sessions = sessionsByClient[client.id] ?? []
        return engine.compute(client: client, sessions: sessions, settings: settings).summary
    }

    func suggestedPrice(for client: Client) -> Decimal {
        let sessions = sessionsByClient[client.id] ?? []
        let computed = engine.compute(client: client, sessions: sessions, settings: settings)
        return computed.nextSuggestedPrice
    }

    func filteredClients(now: Date = Date()) -> [Client] {
        var filtered = clients
        if !searchQuery.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) || $0.contact.localizedCaseInsensitiveContains(searchQuery) }
        }

        if let filterStatus {
            filtered = filtered.filter { summary(for: $0).momentumStatus == filterStatus }
        }

        switch sortOption {
        case .expiresAsc:
            filtered.sort { lhs, rhs in
                let lhsExpiry = summary(for: lhs).momentumExpiresAt ?? .distantFuture
                let rhsExpiry = summary(for: rhs).momentumExpiresAt ?? .distantFuture
                return lhsExpiry < rhsExpiry
            }
        case .lastSessionDesc:
            filtered.sort { lhs, rhs in
                let lhsDate = summary(for: lhs).lastSessionDate ?? .distantPast
                let rhsDate = summary(for: rhs).lastSessionDate ?? .distantPast
                return lhsDate > rhsDate
            }
        case .totalSessionsDesc:
            filtered.sort { lhs, rhs in
                summary(for: lhs).totalSessionsCount > summary(for: rhs).totalSessionsCount
            }
        }

        return filtered
    }

    private var sampleClients: [Client] {
        [
            Client(name: "Іра К.", contact: "@ira.k"),
            Client(name: "Олег Н.", contact: "oleg@email.com"),
            Client(name: "Марина С.", contact: "@marina"),
            Client(name: "Денис М.", contact: "@dennis"),
            Client(name: "Іван П.", contact: "ivan@email.com")
        ]
    }

    private var sampleSessions: [UUID: [Session]] {
        let now = Date()
        return Dictionary(uniqueKeysWithValues: sampleClients.map { client in
            let sessions = [
                Session(clientId: client.id, date: Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now, price: 70),
                Session(clientId: client.id, date: Calendar.current.date(byAdding: .day, value: -35, to: now) ?? now, price: 80)
            ]
            return (client.id, sessions)
        })
    }
}
