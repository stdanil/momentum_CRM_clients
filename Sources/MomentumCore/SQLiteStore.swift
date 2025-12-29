import Foundation
import SQLite3

public final class SQLiteStore {
    private var db: OpaquePointer?
    private let dateFormatter: ISO8601DateFormatter

    public init(databaseURL: URL) throws {
        dateFormatter = ISO8601DateFormatter()
        if sqlite3_open(databaseURL.path, &db) != SQLITE_OK {
            throw StoreError.openFailure
        }
        try createTables()
    }

    deinit {
        sqlite3_close(db)
    }

    public func fetchClients() throws -> [Client] {
        let query = "SELECT id, name, avatar, contact, createdAt, notes, tags, referralCode FROM clients ORDER BY createdAt DESC;"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) != SQLITE_OK {
            throw StoreError.queryFailure
        }
        defer { sqlite3_finalize(statement) }

        var clients: [Client] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let id = UUID(uuidString: columnText(statement, index: 0)) ?? UUID()
            let name = columnText(statement, index: 1)
            let avatar = columnBlob(statement, index: 2)
            let contact = columnText(statement, index: 3)
            let createdAt = dateFormatter.date(from: columnText(statement, index: 4)) ?? Date()
            let notes = columnText(statement, index: 5)
            let tags = columnText(statement, index: 6).split(separator: ",").map { String($0) }
            let referralCode = columnText(statement, index: 7)

            clients.append(Client(
                id: id,
                name: name,
                avatar: avatar,
                contact: contact,
                createdAt: createdAt,
                notes: notes,
                tags: tags,
                referralCode: referralCode.isEmpty ? nil : referralCode
            ))
        }
        return clients
    }

    public func fetchSessions(for clientId: UUID) throws -> [Session] {
        let query = "SELECT id, clientId, date, price, durationMinutes, notes, usedReferralBonus, referralBonusAmount FROM sessions WHERE clientId = ? ORDER BY date ASC;"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) != SQLITE_OK {
            throw StoreError.queryFailure
        }
        sqlite3_bind_text(statement, 1, clientId.uuidString, -1, nil)
        defer { sqlite3_finalize(statement) }

        var sessions: [Session] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let id = UUID(uuidString: columnText(statement, index: 0)) ?? UUID()
            let clientIdValue = UUID(uuidString: columnText(statement, index: 1)) ?? clientId
            let date = dateFormatter.date(from: columnText(statement, index: 2)) ?? Date()
            let price = Decimal(string: columnText(statement, index: 3)) ?? 0
            let duration = columnInt(statement, index: 4)
            let notes = columnText(statement, index: 5)
            let usedReferral = columnInt(statement, index: 6) == 1
            let bonusAmount = Decimal(string: columnText(statement, index: 7)) ?? 20

            sessions.append(Session(
                id: id,
                clientId: clientIdValue,
                date: date,
                price: price,
                durationMinutes: duration == 0 ? nil : duration,
                notes: notes.isEmpty ? nil : notes,
                usedReferralBonus: usedReferral,
                referralBonusAmount: bonusAmount
            ))
        }
        return sessions
    }

    public func addClient(_ client: Client) throws {
        let query = "INSERT INTO clients (id, name, avatar, contact, createdAt, notes, tags, referralCode) VALUES (?, ?, ?, ?, ?, ?, ?, ?);"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) != SQLITE_OK {
            throw StoreError.queryFailure
        }
        defer { sqlite3_finalize(statement) }

        sqlite3_bind_text(statement, 1, client.id.uuidString, -1, nil)
        sqlite3_bind_text(statement, 2, client.name, -1, nil)
        bindBlob(statement, index: 3, data: client.avatar)
        sqlite3_bind_text(statement, 4, client.contact, -1, nil)
        sqlite3_bind_text(statement, 5, dateFormatter.string(from: client.createdAt), -1, nil)
        sqlite3_bind_text(statement, 6, client.notes, -1, nil)
        sqlite3_bind_text(statement, 7, client.tags.joined(separator: ","), -1, nil)
        sqlite3_bind_text(statement, 8, client.referralCode ?? "", -1, nil)

        if sqlite3_step(statement) != SQLITE_DONE {
            throw StoreError.writeFailure
        }
    }

    public func addSession(_ session: Session) throws {
        let query = "INSERT INTO sessions (id, clientId, date, price, durationMinutes, notes, usedReferralBonus, referralBonusAmount) VALUES (?, ?, ?, ?, ?, ?, ?, ?);"
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) != SQLITE_OK {
            throw StoreError.queryFailure
        }
        defer { sqlite3_finalize(statement) }

        sqlite3_bind_text(statement, 1, session.id.uuidString, -1, nil)
        sqlite3_bind_text(statement, 2, session.clientId.uuidString, -1, nil)
        sqlite3_bind_text(statement, 3, dateFormatter.string(from: session.date), -1, nil)
        sqlite3_bind_text(statement, 4, "\(session.price)", -1, nil)
        sqlite3_bind_int(statement, 5, Int32(session.durationMinutes ?? 0))
        sqlite3_bind_text(statement, 6, session.notes ?? "", -1, nil)
        sqlite3_bind_int(statement, 7, session.usedReferralBonus ? 1 : 0)
        sqlite3_bind_text(statement, 8, "\(session.referralBonusAmount)", -1, nil)

        if sqlite3_step(statement) != SQLITE_DONE {
            throw StoreError.writeFailure
        }
    }

    private func createTables() throws {
        let createClients = """
        CREATE TABLE IF NOT EXISTS clients (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            avatar BLOB,
            contact TEXT,
            createdAt TEXT NOT NULL,
            notes TEXT,
            tags TEXT,
            referralCode TEXT
        );
        """

        let createSessions = """
        CREATE TABLE IF NOT EXISTS sessions (
            id TEXT PRIMARY KEY,
            clientId TEXT NOT NULL,
            date TEXT NOT NULL,
            price TEXT NOT NULL,
            durationMinutes INTEGER,
            notes TEXT,
            usedReferralBonus INTEGER NOT NULL,
            referralBonusAmount TEXT NOT NULL,
            FOREIGN KEY(clientId) REFERENCES clients(id)
        );
        """

        if sqlite3_exec(db, createClients, nil, nil, nil) != SQLITE_OK {
            throw StoreError.writeFailure
        }
        if sqlite3_exec(db, createSessions, nil, nil, nil) != SQLITE_OK {
            throw StoreError.writeFailure
        }
    }

    private func columnText(_ statement: OpaquePointer?, index: Int32) -> String {
        guard let cString = sqlite3_column_text(statement, index) else { return "" }
        return String(cString: cString)
    }

    private func columnBlob(_ statement: OpaquePointer?, index: Int32) -> Data? {
        guard let bytes = sqlite3_column_blob(statement, index) else { return nil }
        let length = Int(sqlite3_column_bytes(statement, index))
        return Data(bytes: bytes, count: length)
    }

    private func columnInt(_ statement: OpaquePointer?, index: Int32) -> Int {
        return Int(sqlite3_column_int(statement, index))
    }

    private func bindBlob(_ statement: OpaquePointer?, index: Int32, data: Data?) {
        guard let data else {
            sqlite3_bind_null(statement, index)
            return
        }
        data.withUnsafeBytes { buffer in
            sqlite3_bind_blob(statement, index, buffer.baseAddress, Int32(buffer.count), nil)
        }
    }

    public enum StoreError: Error {
        case openFailure
        case queryFailure
        case writeFailure
    }
}
