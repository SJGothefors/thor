import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: WorkoutStore
    let initialDay: TrainingDay
    @Environment(\.dismiss) private var dismiss

    private var mode: Binding<TrainingMode> {
        Binding(get: { store.mode }, set: store.selectMode)
    }

    private var historyDay: TrainingDay {
        initialDay.mode == store.mode ? initialDay : store.active?.day ?? store.nextDay
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Routine") {
                    Picker("Routine", selection: mode) {
                        ForEach(TrainingMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("training-mode")

                    Text(store.mode == .his ? "Push, Pull and Legs" : "Two glute days, upper body, core and cardio")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    NavigationLink {
                        HistoryView(store: store, initialDay: historyDay)
                    } label: {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
