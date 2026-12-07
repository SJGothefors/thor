import SwiftUI

struct SetLogView: View {
    let exercise: Exercise
    let target: Progression
    let sets: [TrainingSet]
    let canLog: Bool
    let isLoggingPlan: Bool
    let save: (TrainingSet) -> Void
    let remove: (TrainingSet) -> Void
    let logPlan: (Double) -> Void
    let cancelPlan: () -> Void

    @State private var editing: TrainingSet?
    @State private var adjusting = false
    @State private var reps = 1
    @State private var repsCeiling = 25
    @State private var weight: Double?
    @State private var weightCeiling = 100.0
    @State private var weightStep = 2.5
    @Environment(\.trainingAccent) private var accent

    private static let weightSteps = [0.01, 0.1, 0.25, 0.5, 1, 2.5, 5, 10, 25]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(isLoggingPlan ? "Choose a weight to log the plan" : target.action.title, systemImage: "target")
                .font(.caption)
                .foregroundStyle(TrainingStyle.muted)
            if !sets.isEmpty { loggedSets }
            pendingGoals
            if canLog {
                if isLoggingPlan {
                    weightEditor
                } else if adjusting {
                    controls
                }
                actions
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TrainingStyle.fill, in: RoundedRectangle(cornerRadius: 10))
        .onAppear {
            weightStep = exercise.equipment.weightStep
            loadNext(after: sets.count, last: sets.last)
        }
        .onChange(of: sets) { _, updated in
            if let editing, updated.contains(where: { $0.id == editing.id }) { return }
            loadNext(after: updated.count, last: updated.last)
        }
    }

    private var pendingGoals: some View {
        ForEach(target.sets.indices.dropFirst(sets.count), id: \.self) { index in
            let suggested = goal(at: index, last: sets.last)
            let goal = Progression.SetGoal(reps: suggested.reps, weight: suggested.weight ?? (isLoggingPlan ? weight : nil))
            HStack(spacing: 8) {
                Text("Set \(index + 1)").font(.footnote.weight(.medium))
                Spacer(minLength: 4)
                Text(goal.summary(for: exercise)).font(.footnote.monospacedDigit())
                Image(systemName: "circle.dashed")
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(TrainingStyle.muted)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Goal for set \(index + 1), \(goal.summary(for: exercise))")
        }
    }

    private var loggedSets: some View {
        VStack(spacing: 0) {
            ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                HStack(spacing: 0) {
                    Button {
                        editing = set
                        loadValues(reps: set.reps, weight: set.weight)
                        adjusting = true
                    } label: {
                        HStack(spacing: 8) {
                            SetSummary(exercise: exercise, set: set, number: index + 1)
                            Image(systemName: "pencil")
                                .font(.caption)
                                .foregroundStyle(accent)
                                .accessibilityHidden(true)
                        }
                        .padding(.leading, 8)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Edit this set")
                    .accessibilityIdentifier("edit-set-\(index + 1)")
                    Button(role: .destructive) {
                        let remaining = sets.filter { $0.id != set.id }
                        remove(set)
                        if editing == nil || editing?.id == set.id {
                            loadNext(after: remaining.count, last: remaining.last)
                        }
                    } label: {
                        Image(systemName: "minus.circle")
                            .font(.subheadline)
                            .foregroundStyle(TrainingStyle.muted)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove set \(index + 1)")
                    .accessibilityIdentifier("remove-set-\(index + 1)")
                }
                .background(editing?.id == set.id ? accent.opacity(0.1) : .clear,
                            in: RoundedRectangle(cornerRadius: 8))
                if index + 1 < sets.count { Divider().padding(.leading, 8) }
            }
        }
    }

    private var controls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 7) {
                repsEditor
                weightEditor
            }
            VStack(alignment: .leading, spacing: 5) {
                repsEditor
                weightEditor
            }
        }
    }

    private var repsEditor: some View {
        VStack(spacing: 1) {
            repsControl
            Slider(value: Binding(get: { Double(reps) }, set: { setReps(Int($0)) }),
                   in: 1...Double(repsCeiling), step: 1)
                .accessibilityLabel("Reps slider")
                .accessibilityValue("\(reps) reps")
        }
    }

    private var weightEditor: some View {
        VStack(spacing: 1) {
            weightControl
            Slider(value: Binding(get: { weight ?? 0 }, set: setWeight),
                   in: 0...weightCeiling, step: exercise.equipment.weightStep) { isEditing in
                if isEditing && weight == nil { setWeight(0) }
            }
            .accessibilityLabel("Weight slider")
            .accessibilityValue(weight.map(exercise.loadText) ?? "No weight selected")
            .accessibilityIdentifier("weight-slider")
        }
    }

    private var repsControl: some View {
        ValueAdjuster(title: "Reps", value: String(reps), metric: "reps",
                      canDecrease: reps > 1, canIncrease: reps < TrainingSet.maxReps) {
            setReps(reps - 1)
        } increase: {
            setReps(reps + 1)
        }
    }

    private var weightControl: some View {
        ValueAdjuster(title: exercise.equipment.weightLabel, value: weight.map(Exercise.weightText) ?? "–",
                      metric: "weight", canDecrease: weight != 0, canIncrease: (weight ?? 0) < TrainingSet.maxWeight) {
            setWeight((weight ?? 0) - weightStep)
        } increase: {
            setWeight((weight ?? 0) + weightStep)
        }
    }

    private var weightIncrement: some View {
        Menu {
            Picker("Weight increment", selection: $weightStep) {
                ForEach(Self.weightSteps, id: \.self) { step in
                    Text("\(Exercise.weightText(step)) kg").tag(step)
                }
            }
        } label: {
            Label("±\(Exercise.weightText(weightStep)) kg", systemImage: "chevron.up.chevron.down")
                .font(.caption.monospacedDigit())
                .fixedSize()
                .frame(minHeight: 44)
        }
        .accessibilityLabel("Weight increment")
        .accessibilityValue("\(Exercise.weightText(weightStep)) kilograms")
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 9) { actionButtons }
            VStack(alignment: .leading, spacing: 2) { actionButtons }
        }
    }

    @ViewBuilder private var actionButtons: some View {
        Button(action: saveCurrent) {
            Label(logButtonTitle, systemImage: "checkmark")
                .font(.footnote.weight(.semibold))
                .frame(minHeight: 30)
        }
        .modifier(TrainingButton())
        .disabled(weight == nil)
        .accessibilityIdentifier("save-set")

        if isLoggingPlan {
            weightIncrement
            secondaryButton("Cancel", action: cancelPlan)
        } else if adjusting {
            weightIncrement
            if editing != nil || goal(at: sets.count, last: sets.last).weight != nil {
                secondaryButton("Cancel") { loadNext(after: sets.count, last: sets.last) }
            }
        } else {
            secondaryButton("Adjust") { adjusting = true }
        }
    }

    private var logButtonTitle: String {
        if isLoggingPlan {
            let remaining = target.sets.dropFirst(sets.count).count
            return remaining == 1 ? "Log 1 set" : "Log \(remaining) sets"
        }
        return editing == nil ? "Log set \(sets.count + 1)" : "Save set"
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.footnote.weight(.medium))
            .frame(minHeight: 44)
    }

    private func saveCurrent() {
        guard let weight else { return }
        if isLoggingPlan {
            logPlan(weight)
            return
        }
        guard let set = TrainingSet(id: editing?.id ?? UUID(), reps: reps, weight: weight) else { return }
        let last = editing == nil || sets.last?.id == set.id ? set : sets.last
        let count = sets.count + (editing == nil ? 1 : 0)
        save(set)
        loadNext(after: count, last: last)
    }

    private func goal(at index: Int, last: TrainingSet?) -> Progression.SetGoal {
        let suggested = target.sets[min(index, target.sets.count - 1)]
        if index >= target.sets.count, let last {
            return Progression.SetGoal(reps: last.reps, weight: last.weight)
        }
        return Progression.SetGoal(reps: suggested.reps, weight: suggested.weight ?? last?.weight)
    }

    private func loadNext(after count: Int, last: TrainingSet?) {
        let next = goal(at: count, last: last)
        editing = nil
        adjusting = next.weight == nil
        loadValues(reps: next.reps, weight: next.weight)
    }

    private func loadValues(reps: Int, weight: Double?) {
        self.reps = reps
        repsCeiling = min(TrainingSet.maxReps, max(25, reps + 5))
        self.weight = weight
        weightCeiling = max(100, ((weight ?? 0) / 100).rounded(.up) * 100)
    }

    private func setReps(_ value: Int) {
        reps = min(TrainingSet.maxReps, max(1, value))
        if reps > repsCeiling { repsCeiling = min(TrainingSet.maxReps, reps + 5) }
    }

    private func setWeight(_ value: Double) {
        let clamped = min(TrainingSet.maxWeight, max(0, (value * 100).rounded() / 100))
        weight = clamped
        if clamped > weightCeiling { weightCeiling = (clamped / 100).rounded(.up) * 100 }
    }
}

private struct ValueAdjuster: View {
    let title: String
    let value: String
    let metric: String
    let canDecrease: Bool
    let canIncrease: Bool
    let decrease: () -> Void
    let increase: () -> Void
    @Environment(\.trainingAccent) private var accent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(TrainingStyle.muted)
                .accessibilityHidden(true)
            HStack(spacing: 0) {
                button("minus", label: "Decrease \(metric)", available: canDecrease, action: decrease)
                Text(value)
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .fixedSize()
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("\(title), \(value)")
                button("plus", label: "Increase \(metric)", available: canIncrease, action: increase)
            }
            .background(TrainingStyle.panel, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private func button(_ icon: String, label: String, available: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .foregroundStyle(available ? accent : .secondary.opacity(0.4))
        .disabled(!available)
        .accessibilityLabel(label)
    }
}

struct SetSummary: View {
    let exercise: Exercise
    let set: TrainingSet
    let number: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                label
                Spacer(minLength: 8)
                stats
            }
            VStack(alignment: .leading, spacing: 3) {
                label
                stats
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var label: some View {
        Text("Set \(number)").font(.footnote.weight(.medium))
    }

    private var stats: some View {
        Text("\(set.reps) \(set.reps == 1 ? "rep" : "reps") · \(exercise.loadText(set.weight))")
            .font(.footnote.monospacedDigit())
            .foregroundStyle(TrainingStyle.muted)
    }
}
