import Foundation

public struct Client: Identifiable, Hashable {
    public var id: UUID
    public var name: String
    public var avatar: Data?
    public var contact: String
    public var createdAt: Date
    public var notes: String
    public var tags: [String]
    public var referralCode: String?

    public init(
        id: UUID = UUID(),
        name: String,
        avatar: Data? = nil,
        contact: String = "",
        createdAt: Date = Date(),
        notes: String = "",
        tags: [String] = [],
        referralCode: String? = nil
    ) {
        self.id = id
        self.name = name
        self.avatar = avatar
        self.contact = contact
        self.createdAt = createdAt
        self.notes = notes
        self.tags = tags
        self.referralCode = referralCode
    }
}

public struct Session: Identifiable, Hashable {
    public var id: UUID
    public var clientId: UUID
    public var date: Date
    public var price: Decimal
    public var durationMinutes: Int?
    public var notes: String?
    public var usedReferralBonus: Bool
    public var referralBonusAmount: Decimal

    public init(
        id: UUID = UUID(),
        clientId: UUID,
        date: Date = Date(),
        price: Decimal,
        durationMinutes: Int? = nil,
        notes: String? = nil,
        usedReferralBonus: Bool = false,
        referralBonusAmount: Decimal = 20
    ) {
        self.id = id
        self.clientId = clientId
        self.date = date
        self.price = price
        self.durationMinutes = durationMinutes
        self.notes = notes
        self.usedReferralBonus = usedReferralBonus
        self.referralBonusAmount = referralBonusAmount
    }
}

public enum MomentumStatus: String, Codable, CaseIterable {
    case active = "Active"
    case soon = "Soon"
    case paused = "Paused"
    case fixed = "Fixed"
}

public struct MomentumSummary: Hashable {
    public var totalSessionsCount: Int
    public var lastSessionDate: Date?
    public var momentumStatus: MomentumStatus
    public var momentumExpiresAt: Date?
    public var currentPrice: Decimal
}

public enum ReferralBonusStatus: String, Codable, CaseIterable {
    case available = "Available"
    case used = "Used"
    case expired = "Expired"
}

public struct ReferralBonus: Identifiable, Hashable {
    public var id: UUID
    public var clientId: UUID
    public var status: ReferralBonusStatus
    public var createdAt: Date
    public var expiresAt: Date?
    public var usedAt: Date?
    public var amount: Decimal

    public init(
        id: UUID = UUID(),
        clientId: UUID,
        status: ReferralBonusStatus = .available,
        createdAt: Date = Date(),
        expiresAt: Date? = nil,
        usedAt: Date? = nil,
        amount: Decimal = 20
    ) {
        self.id = id
        self.clientId = clientId
        self.status = status
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.usedAt = usedAt
        self.amount = amount
    }
}

public struct AppSettings: Hashable {
    public var currencyCode: String
    public var resetToBaseAfterPause: Bool
    public var expiringThresholdDays: Int
    public var dailySummaryTime: DateComponents

    public init(
        currencyCode: String = "EUR",
        resetToBaseAfterPause: Bool = false,
        expiringThresholdDays: Int = 7,
        dailySummaryTime: DateComponents = DateComponents(hour: 9, minute: 0)
    ) {
        self.currencyCode = currencyCode
        self.resetToBaseAfterPause = resetToBaseAfterPause
        self.expiringThresholdDays = expiringThresholdDays
        self.dailySummaryTime = dailySummaryTime
    }
}
