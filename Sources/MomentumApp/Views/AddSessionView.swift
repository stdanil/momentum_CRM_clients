import SwiftUI
import MomentumCore

struct AddSessionView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let client: Client

    @State private var date: Date = Date()
    @State private var price: Decimal = 0
    @State private var duration: String = ""
    @State private var notes: String = ""
    @State private var useReferralBonus: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Session")
                .font(.title2.weight(.bold))

            DatePicker("Date", selection: $date, displayedComponents: .date)
            HStack {
                Text("Price")
                Spacer()
                TextField("Price", value: $price, format: .number)
                    .frame(width: 120)
                    .textFieldStyle(.roundedBorder)
            }
            Toggle("Use referral bonus €20", isOn: $useReferralBonus)
            TextField("Duration (min)", text: $duration)
            TextField("Notes", text: $notes)

            HStack {
                Spacer()
                Button("Save") {
                    let bonusAmount: Decimal = useReferralBonus ? 20 : 0
                    let finalPrice = max(price - bonusAmount, 0)
                    let session = Session(
                        clientId: client.id,
                        date: date,
                        price: finalPrice,
                        durationMinutes: Int(duration),
                        notes: notes.isEmpty ? nil : notes,
                        usedReferralBonus: useReferralBonus,
                        referralBonusAmount: useReferralBonus ? 20 : 0
                    )
                    state.addSession(for: client, session: session)
                    dismiss()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 420)
        .background(Color.black)
        .foregroundColor(.white)
        .onAppear {
            price = state.suggestedPrice(for: client)
        }
    }
}
