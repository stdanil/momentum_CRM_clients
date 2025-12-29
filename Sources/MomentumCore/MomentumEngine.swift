import Foundation

public struct MomentumEngine {
    public struct PricingTier {
        public let minSession: Int
        public let price: Decimal
    }

    public struct Constants {
        public let basePrice: Decimal
        public let cycleDays: Int
        public let tiers: [PricingTier]

        public init(
            basePrice: Decimal = 80,
            cycleDays: Int = 28,
            tiers: [PricingTier] = [
                PricingTier(minSession: 1, price: 80),
                PricingTier(minSession: 2, price: 70),
                PricingTier(minSession: 3, price: 60),
                PricingTier(minSession: 4, price: 50),
                PricingTier(minSession: 5, price: 40)
            ]
        ) {
            self.basePrice = basePrice
            self.cycleDays = cycleDays
            self.tiers = tiers
        }
    }

    public struct Computed {
        public let summary: MomentumSummary
        public let nextSuggestedPrice: Decimal
    }

    private let calendar: Calendar
    private let constants: Constants

    public init(calendar: Calendar = .current, constants: Constants = Constants()) {
        self.calendar = calendar
        self.constants = constants
    }

    public func compute(client: Client, sessions: [Session], now: Date = Date(), settings: AppSettings) -> Computed {
        let sortedSessions = sessions.sorted { $0.date < $1.date }
        let totalSessions = sortedSessions.count
        let lastSessionDate = sortedSessions.last?.date

        let tierPrice = price(forSessionCount: totalSessions)
        let statusAndExpiry = status(for: lastSessionDate, totalSessions: totalSessions, now: now, settings: settings)
        let currentPrice = statusAndExpiry.status == .fixed ? constants.tiers.last?.price ?? tierPrice : tierPrice

        let summary = MomentumSummary(
            totalSessionsCount: totalSessions,
            lastSessionDate: lastSessionDate,
            momentumStatus: statusAndExpiry.status,
            momentumExpiresAt: statusAndExpiry.expiresAt,
            currentPrice: currentPrice
        )

        let nextPrice = suggestedPrice(
            totalSessions: totalSessions,
            lastSessionDate: lastSessionDate,
            status: statusAndExpiry.status,
            settings: settings
        )

        return Computed(summary: summary, nextSuggestedPrice: nextPrice)
    }

    public func suggestedPrice(
        totalSessions: Int,
        lastSessionDate: Date?,
        status: MomentumStatus,
        settings: AppSettings
    ) -> Decimal {
        if status == .paused, settings.resetToBaseAfterPause {
            return constants.basePrice
        }
        return price(forSessionCount: totalSessions + 1)
    }

    public func price(forSessionCount count: Int) -> Decimal {
        let tier = constants.tiers.last { count >= $0.minSession }
        return tier?.price ?? constants.basePrice
    }

    public func status(
        for lastSessionDate: Date?,
        totalSessions: Int,
        now: Date,
        settings: AppSettings
    ) -> (status: MomentumStatus, expiresAt: Date?) {
        guard let lastSessionDate else {
            return (.paused, nil)
        }

        if totalSessions >= 5 {
            return (.fixed, nil)
        }

        guard let expiresAt = calendar.date(byAdding: .day, value: constants.cycleDays, to: lastSessionDate) else {
            return (.paused, nil)
        }

        if now > expiresAt {
            return (.paused, expiresAt)
        }

        let thresholdDate = calendar.date(byAdding: .day, value: -settings.expiringThresholdDays, to: expiresAt) ?? expiresAt
        if now >= thresholdDate {
            return (.soon, expiresAt)
        }

        return (.active, expiresAt)
    }
}
