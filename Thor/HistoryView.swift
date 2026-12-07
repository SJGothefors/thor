import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: WorkoutStore
    @State private var day: TrainingDay

    init(store: WorkoutStore, initialDay: TrainingDay) {
        self.store = store
        _day = State(initialValue: initialDay)
    }

    var body: some View {
        VStack(spacing: 0) {
            DayTabs(selected: day) { day = $0 }

            if store.history(for: day).isEmpty {
                ContentUnavailableView(
                    "No \(day.title) sessions yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("End a session to see it here.")
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Last \(WorkoutStore.historyLimit) sessions")
                            .font(.footnote)
                            .foregroundStyle(TrainingStyle.muted)
                        ForEach(store.history(for: day)) { session in
                            sessionRow(session)
                        }
                    }
                    .padding(12)
                }
            }
        }
        .background(TrainingStyle.background.ignoresSafeArea())
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sessionRow(_ session: Workout) -> some View {
        NavigationLink {
            WorkoutDetail(session: session) { store.delete(session) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline.weight(.semibold))
                    Text(summary(session))
                        .font(.caption)
                        .foregroundStyle(TrainingStyle.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(TrainingStyle.muted)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .contentShape(Rectangle())
            .modifier(TrainingPanel())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("history-session")
    }

    private func summary(_ session: Workout) -> String {
        var stats: [String] = []
        if session.exerciseCount > 0 {
            stats.append("\(session.exerciseCount) \(session.exerciseCount == 1 ? "exercise" : "exercises")")
            stats.append("\(session.setCount) \(session.setCount == 1 ? "set" : "sets")")
        }
        if let minutes = session.cardioMinutes { stats.append("\(minutes) min cardio") }
        return stats.joined(separator: " · ")
    }
}

private struct WorkoutDetail: View {
    let session: Workout
    let delete: () -> Void
    @State private var confirmingDeletion = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.trainingAccent) private var accent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(session.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.footnote)
                    .foregroundStyle(TrainingStyle.muted)
                exerciseCards(session.day.exercises)

                let core = session.day.mode.coreExercises.filter { session.recordedExercises.contains($0.id) }
                if !core.isEmpty {
                    Text("Core")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    exerciseCards(core)
                }
                if let minutes = session.cardioMinutes {
                    Label("\(minutes) min cardio", systemImage: "figure.walk")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .modifier(TrainingPanel())
                }
            }
            .padding(12)
        }
        .background(TrainingStyle.background.ignoresSafeArea())
        .navigationTitle("\(session.day.title) session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Delete session", systemImage: "trash", role: .destructive) {
                    confirmingDeletion = true
                }
                .labelStyle(.iconOnly)
                .tint(.red)
            }
        }
        .alert("Delete this session?", isPresented: $confirmingDeletion) {
            Button("Delete session", role: .destructive) {
                delete()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func exerciseCards(_ exercises: [Exercise]) -> some View {
        ForEach(exercises.filter { session.recordedExercises.contains($0.id) }) { exercise in
            let sets = session.sets(for: exercise)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    if session.completed.contains(exercise.id) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(accent)
                            .accessibilityLabel("Done")
                    }
                }
                ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                    SetSummary(exercise: exercise, set: set, number: index + 1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .modifier(TrainingPanel())
        }
    }
}
