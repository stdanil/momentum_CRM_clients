import SwiftUI
import MomentumCore

struct DashboardView: View {
    @EnvironmentObject var state: AppState
    @State private var showingAddClient = false
    @State private var showingAddSessionForClient: Client?

    var body: some View {
        VStack(spacing: 20) {
            header
            filterBar
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(state.filteredClients()) { client in
                        Button {
                            state.selectedClient = client
                        } label: {
                            ClientCardView(
                                client: client,
                                summary: state.summary(for: client)
                            ) {
                                showingAddSessionForClient = client
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 24)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .sheet(item: $showingAddSessionForClient) { client in
            AddSessionView(client: client)
        }
        .sheet(isPresented: $showingAddClient) {
            AddClientView()
        }
        .onAppear { state.selectedClient = state.selectedClient ?? state.clients.first }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Momentum")
                    .font(.largeTitle.weight(.bold))
                Text("Умови для своїх")
                    .foregroundColor(.gray)
            }
            Spacer()
            Button("New Client") { showingAddClient = true }
                .keyboardShortcut("n", modifiers: [.command])
                .buttonStyle(.borderedProminent)
        }
    }

    private var filterBar: some View {
        HStack(spacing: 16) {
            TextField("Search", text: $state.searchQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 260)
                .keyboardShortcut("k", modifiers: [.command])

            Picker("Filter", selection: $state.filterStatus) {
                Text("All").tag(MomentumStatus?.none)
                ForEach(MomentumStatus.allCases, id: \.self) { status in
                    Text(status.rawValue).tag(MomentumStatus?.some(status))
                }
            }
            .pickerStyle(.segmented)

            Picker("Sort", selection: $state.sortOption) {
                ForEach(AppState.SortOption.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.menu)

            Spacer()

            HStack(spacing: 8) {
                KeyboardHint(label: "⌘K Search")
                KeyboardHint(label: "⌘N New Client")
                KeyboardHint(label: "⌘↩ Save")
            }
        }
    }
}

struct AddClientView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var contact: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("New Client")
                .font(.title2.weight(.bold))

            TextField("Name", text: $name)
            TextField("Contact", text: $contact)

            HStack {
                Spacer()
                Button("Save") {
                    state.addClient(name: name, contact: contact)
                    dismiss()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 360)
        .background(Color.black)
        .foregroundColor(.white)
    }
}
