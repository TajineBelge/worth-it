import WorthItCore
import SwiftUI

/// Calcul à la main, pour tester la formule sans capture d'écran.
struct CalculatorView: View {
    @EnvironmentObject private var store: SettingsStore

    @State private var restaurant = ""
    @State private var customer = ""
    @State private var lastRide = false
    @State private var isLoading = false
    @State private var result: OfferResult?
    @State private var errorText: String?
    @FocusState private var focus: Field?

    private enum Field { case restaurant, customer }

    var body: some View {
        NavigationStack {
            Form {
                if let result {
                    Section {
                        ScoreCard(result: result)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    } footer: {
                        Text(result.stops.joined(separator: "\n"))
                    }
                }

                Section("Course") {
                    TextField("Adresse du resto", text: $restaurant)
                        .focused($focus, equals: .restaurant)
                        .submitLabel(.next)
                        .onSubmit { focus = .customer }
                    TextField("Adresse du client", text: $customer)
                        .focused($focus, equals: .customer)
                        .submitLabel(.go)
                        .onSubmit(calculate)
                    Toggle("Dernière course", isOn: $lastRide)
                }
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()

                Section("Demande du moment") {
                    Picker("Demande", selection: $store.score.demand) {
                        ForEach(Demand.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button(action: calculate) {
                        HStack {
                            Text(isLoading ? "Calcul en cours" : "Calculer")
                            if isLoading {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isLoading)
                } footer: {
                    if let errorText {
                        Text(errorText).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Worth It?")
        }
    }

    private func calculate() {
        let from = restaurant.trimmingCharacters(in: .whitespacesAndNewlines)
        let to = customer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !from.isEmpty, !to.isEmpty else {
            errorText = "Remplis les deux adresses."
            return
        }
        focus = nil
        errorText = nil
        isLoading = true
        Task {
            do {
                result = try await OfferAnalyzer.analyze(stops: [from, to], price: nil, lastRide: lastRide)
            } catch {
                result = nil
                errorText = error.localizedDescription
            }
            isLoading = false
        }
    }
}
