import CoreLocation
import WorthItCore
import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: SettingsStore
    @EnvironmentObject private var location: LocationService

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PlaceEditor(placeholder: "Rue, numéro, ville", place: store.home) { store.home = $0 }
                } header: {
                    Text("Chez moi")
                } footer: {
                    Text("Sert au mode « Dernière course ». Reste sur ton téléphone.")
                }

                Section {
                    PlaceEditor(placeholder: "Place ou rue du centre", place: store.zone) { store.zone = $0 }
                } header: {
                    Text("Ma zone active")
                } footer: {
                    Text("Là où tu reviens attendre la prochaine course.")
                }

                Section {
                    LabeledContent("Accès", value: locationText)
                    if location.status == .notDetermined || location.status == .authorizedWhenInUse {
                        Button("Autoriser la position") { location.askPermission() }
                    }
                    if location.status != .authorizedAlways {
                        Button("Ouvrir les réglages iOS") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                } header: {
                    Text("Position")
                } footer: {
                    Text("Choisis « Toujours ». Sinon iOS bloque la position quand Deliveroo est à l'écran.")
                }

                Section("À vélo") {
                    Stepper(value: $store.score.speedKmh, in: 8...35, step: 1) {
                        LabeledContent("Vitesse", value: "\(Int(store.score.speedKmh)) km/h")
                    }
                    Stepper(value: $store.score.waitMinutes, in: 0...20, step: 1) {
                        LabeledContent("Attente au resto", value: "\(Int(store.score.waitMinutes)) min")
                    }
                }

                Section {
                    Stepper(value: $store.score.pricePerOrder, in: 1...20, step: 0.05) {
                        LabeledContent(
                            "Prix par course",
                            value: store.score.pricePerOrder.formatted(.currency(code: "EUR"))
                        )
                    }
                    Stepper(value: $store.score.idealMinutes, in: 5...(store.score.maxMinutes - 5), step: 1) {
                        LabeledContent("100 % à", value: "\(Int(store.score.idealMinutes)) min")
                    }
                    Stepper(value: $store.score.maxMinutes, in: (store.score.idealMinutes + 5)...120, step: 1) {
                        LabeledContent("0 % à", value: "\(Int(store.score.maxMinutes)) min")
                    }
                } header: {
                    Text("Score")
                } footer: {
                    Text("Temps total : trajet au resto, attente, trajet au client et retour.")
                }
            }
            .navigationTitle("Réglages")
        }
    }

    private var locationText: String {
        switch location.status {
        case .authorizedAlways: return "Toujours"
        case .authorizedWhenInUse: return "App active seulement"
        case .denied, .restricted: return "Refusé"
        default: return "Pas encore demandé"
        }
    }
}

/// Champ d'adresse. L'adresse est enregistrée seulement si Plans la trouve.
private struct PlaceEditor: View {
    let placeholder: String
    let place: SavedPlace?
    let onSave: (SavedPlace) -> Void

    @State private var text = ""
    @State private var isLoading = false
    @State private var errorText: String?

    var body: some View {
        Group {
            if let place {
                Label(place.address, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.primary, .green)
            }
            TextField(place == nil ? placeholder : "Changer l'adresse", text: $text)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(save)
            Button(isLoading ? "Recherche en cours" : "Enregistrer", action: save)
                .disabled(isLoading)
            if let errorText {
                Text(errorText).font(.footnote).foregroundStyle(.red)
            }
        }
    }

    private func save() {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            errorText = "Écris une adresse."
            return
        }
        errorText = nil
        isLoading = true
        Task {
            if let found = await MapService.find(query, near: SavedPlace.ghentCentre.coordinate) {
                onSave(
                    SavedPlace(
                        address: found.title,
                        latitude: found.coordinate.latitude,
                        longitude: found.coordinate.longitude
                    )
                )
                text = ""
            } else {
                errorText = "Adresse introuvable autour de Gand. Ajoute le numéro et la ville."
            }
            isLoading = false
        }
    }
}
