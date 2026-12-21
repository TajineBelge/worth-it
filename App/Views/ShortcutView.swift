import SwiftUI
import UIKit

struct ShortcutView: View {
    @ObservedObject private var reading = LastReading.shared

    private let creation = [
        "Ouvre Raccourcis et touche +.",
        "Ajoute l'action qui prend une capture d'écran.",
        "Ajoute « Analyser la course » de Worth It.",
        "Pour l'entendre : ajoute l'action qui énonce un texte.",
        "Nomme-le « Score »."
    ]

    private let trigger = [
        "Réglages > Accessibilité > Toucher > AssistiveTouch : active-le.",
        "Dans les actions personnalisées, choisis le toucher simple.",
        "Sélectionne le raccourci « Score »."
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("1. Créer le raccourci") { steps(creation) }

                Section("2. Le lancer avec la bulle") { steps(trigger) }

                Section {
                    Text("Duplique « Score », active « Dernière course » dans l'action, puis attribue-le à l'appui long de la bulle.")
                } header: {
                    Text("3. Dernière course")
                }

                Section {
                    if reading.lines.isEmpty {
                        Text("Rien pour l'instant.").foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(reading.addresses.enumerated()), id: \.offset) { index, address in
                            LabeledContent(label(for: index), value: address)
                        }
                        Text(reading.lines.joined(separator: "\n"))
                            .font(.footnote.monospaced())
                            .textSelection(.enabled)
                        Button("Copier le texte") {
                            UIPasteboard.general.string = reading.lines.joined(separator: "\n")
                        }
                        Button("Effacer", role: .destructive) { reading.clear() }
                    }
                } header: {
                    Text("Dernière lecture")
                } footer: {
                    Text("Utile si l'app se trompe d'adresse. Rien n'est enregistré : le texte disparaît quand l'app se ferme. Retire le nom et l'adresse du client avant de le partager.")
                }
            }
            .navigationTitle("Raccourci")
        }
    }

    private func label(for index: Int) -> String {
        index == 0 ? "Resto" : "Arrêt \(index + 1)"
    }

    private func steps(_ items: [String]) -> some View {
        ForEach(Array(items.enumerated()), id: \.offset) { index, item in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("\(index + 1)").font(.headline).foregroundStyle(.secondary).monospacedDigit()
                Text(item)
            }
        }
    }
}
