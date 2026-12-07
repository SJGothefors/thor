import SwiftUI

struct ContentView: View {
    @ObservedObject var store: WorkoutStore
    @State private var visibleDay: TrainingDay?
    @State private var showSettings = false
    @State private var choosingSessionEnd = false
    @State private var wasBackgrounded = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.trainingAccent) private var accent

    init(store: WorkoutStore) {
        self.store = store
        _visibleDay = State(initialValue: store.active?.day ?? store.nextDay)
    }

    private var day: TrainingDay {
        if let visibleDay, visibleDay.mode == store.mode { return visibleDay }
        return store.active?.day ?? store.nextDay
    }

    var body: some View {
        VStack(spacing: 0) {
            masthead
            DayTabs(selected: day, select: select)
            sessionHeader
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(store.mode.days) { day in
                        WorkoutPage(store: store, day: day)
                            .containerRelativeFrame(.horizontal)
                            .id(day)
                            .accessibilityHidden(day != self.day)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $visibleDay, anchor: .center)
        }
        .background(TrainingStyle.background.ignoresSafeArea())
        .sheet(isPresented: $showSettings) { SettingsView(store: store, initialDay: day) }
        .onChange(of: store.mode) { _, _ in
            choosingSessionEnd = false
            visibleDay = store.active?.day ?? store.nextDay
        }
        .onChange(of: day) { _, _ in choosingSessionEnd = false }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                wasBackgrounded = true
                choosingSessionEnd = false
            }
            if phase == .active && wasBackgrounded {
                wasBackgrounded = false
                visibleDay = store.active?.day ?? store.nextDay
            }
        }
    }

    private var masthead: some View {
        HStack(spacing: 6) {
            Image(systemName: "bolt.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(accent)
                .accessibilityHidden(true)
            Text("Thor")
                .font(.headline)
            Spacer()
            Button { showSettings = true } label: {
                Label("Settings", systemImage: "gearshape")
                    .font(.footnote.weight(.medium))
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(accent)
        }
        .padding(.horizontal, 16)
        .background(TrainingStyle.panel)
    }

    private var sessionHeader: some View {
        Group {
            if let active = store.active {
                TimelineView(.periodic(from: active.date, by: 1)) { context in
                    let sameDay = active.day == day
                    let status = sessionStatus(day: active.day, date: active.date,
                                               elapsed: context.date.timeIntervalSince(active.date))
                    if sameDay && choosingSessionEnd {
                        sessionEndChoices(status: status)
                    } else {
                        sessionButton(sameDay ? "End session" : "Return to session", status: status) {
                            if sameDay {
                                choosingSessionEnd = true
                            } else {
                                select(active.day)
                            }
                        }
                    }
                }
            } else {
                sessionButton("Start", status: sessionStatus(day: day, date: .now, elapsed: 0)) {
                    store.start(day)
                }
            }
        }
        .background(TrainingStyle.panel)
        .overlay(alignment: .bottom) {
            if store.active != nil { ActiveSessionEdge() } else { Divider().allowsHitTesting(false) }
        }
    }

    private func finishSession() {
        let hasWorkout = store.active?.hasActivity == true
        choosingSessionEnd = false
        store.finish()
        if hasWorkout { select(store.nextDay) }
    }

    private func sessionStatus(day: TrainingDay, date: Date, elapsed: TimeInterval) -> String {
        let seconds = Int(max(0, elapsed))
        let time = String(format: "%02d:%02d", seconds / 60, seconds % 60)
        let weekday = date.formatted(.dateTime.weekday(.wide))
        return "\(weekday) - \(day.title) - \(time)"
    }

    private func sessionButton(_ title: String, status: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                sessionActionLabel(title)
                sessionStatusLabel(status)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 49)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(status)
    }

    private func sessionEndChoices(status: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button {
                    choosingSessionEnd = false
                } label: {
                    sessionActionLabel("Resume")
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Resume")
                .accessibilityIdentifier("resume-session")

                Divider().frame(height: 15)

                Button(action: finishSession) {
                    sessionActionLabel("Finish session", color: .red)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Finish session")
                .accessibilityIdentifier("finish-session")
            }
            .buttonStyle(.plain)

            sessionStatusLabel(status).padding(.bottom, 7)
        }
    }

    private func sessionActionLabel(_ title: String, color: Color? = nil) -> some View {
        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(2.2)
            .foregroundStyle(color ?? accent)
    }

    private func sessionStatusLabel(_ status: String) -> some View {
        Text(status).font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
    }

    private func select(_ day: TrainingDay) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { visibleDay = day }
    }
}

private struct ActiveSessionEdge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.trainingAccent) private var accent

    var body: some View {
        ZStack(alignment: .bottom) {
            Rectangle()
                .fill(.linearGradient(colors: [accent.opacity(0.16), accent.opacity(0.58), accent.opacity(0.16)],
                                      startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
                .shadow(color: accent.opacity(0.38), radius: 4, y: 1)
            if !reduceMotion && scenePhase == .active { SessionFlare() }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct SessionFlare: View {
    @State private var travelsRight = false
    @Environment(\.trainingAccent) private var accent

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let flareWidth = min(180, width * 0.55)

            Capsule()
                .fill(.linearGradient(colors: [.clear, accent.opacity(0.64), .clear],
                                      startPoint: .leading, endPoint: .trailing))
                .frame(width: flareWidth, height: 3)
                .blur(radius: 1.5)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(x: (width - flareWidth) * (travelsRight ? 0.94 : 0.06), y: travelsRight ? -1 : 0)
        }
        .frame(height: 6)
        .onAppear {
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) { travelsRight = true }
        }
    }
}

private struct WorkoutPage: View {
    @ObservedObject var store: WorkoutStore
    let day: TrainingDay
    @State private var expanded: String?
    @State private var awaitingPlanLoad: String?
    @Environment(\.trainingAccent) private var accent

    private var draft: Workout? { store.active?.day == day ? store.active : nil }
    private var canLog: Bool { store.active == nil || draft != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 13) {
                group("Exercises", exercises: day.exercises)
                group(day.mode == .hers ? "Core (choose one)" : "Core", exercises: day.mode.coreExercises)
                if let minutes = day.cardioGoal {
                    CardioLogView(goal: minutes, logged: draft?.cardioMinutes, canLog: canLog) {
                        store.saveCardio(minutes: $0, on: day)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .accessibilityIdentifier("day-\(day.id)")
        .onChange(of: draft?.id) { old, new in
            if old != nil && new == nil {
                expanded = nil
                awaitingPlanLoad = nil
            }
        }
    }

    private func group(_ title: String, exercises: [Exercise]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let draft {
                    Text("\(exercises.filter { draft.completed.contains($0.id) }.count) done")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(TrainingStyle.muted)
                }
            }
            .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(exercises) { exercise in
                    if exercise.id != exercises.first?.id { Divider().padding(.leading, 44) }
                    exerciseRow(exercise)
                }
            }
            .modifier(TrainingPanel())
        }
    }

    private func exerciseRow(_ exercise: Exercise) -> some View {
        let sets = draft?.sets(for: exercise) ?? []
        let complete = draft?.completed.contains(exercise.id) == true
        let hasSuggestedSets = sets.contains { draft?.suggestedSetIDs.contains($0.id) == true }
        let target = store.progression(for: exercise, on: day)
        let isExpanded = expanded == exercise.id

        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button {
                    if store.toggleCompletion(for: exercise, on: day) == .needsWeight {
                        expanded = exercise.id
                        awaitingPlanLoad = exercise.id
                    } else {
                        awaitingPlanLoad = nil
                    }
                } label: {
                    Image(systemName: complete ? "checkmark.circle.fill" : "circle")
                        .font(.body.weight(.medium))
                        .foregroundStyle(complete ? accent : TrainingStyle.muted)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canLog)
                .opacity(canLog ? 1 : 0.4)
                .accessibilityLabel(complete ? "Uncheck \(exercise.name)" : "Log suggested sets for \(exercise.name)")
                .accessibilityHint(hasSuggestedSets && complete ? "Removes sets added from the plan" : "")
                .accessibilityIdentifier("complete-\(exercise.id)")
                .accessibilityAddTraits(complete ? .isSelected : [])

                Button {
                    expanded = isExpanded ? nil : exercise.id
                    awaitingPlanLoad = nil
                } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name)
                                .font(.subheadline.weight(.semibold))
                            Text(rowSummary(exercise, sets: sets, target: target))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(TrainingStyle.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(TrainingStyle.muted)
                            .accessibilityHidden(true)
                    }
                    .padding(.trailing, 12)
                    .padding(.vertical, 5)
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("exercise-\(exercise.id)")
                .accessibilityHint(isExpanded ? "Collapses exercise details" : "Expands the set log")
            }

            if isExpanded {
                SetLogView(exercise: exercise, target: target, sets: sets, canLog: canLog,
                           isLoggingPlan: awaitingPlanLoad == exercise.id) { set in
                    store.save(set, for: exercise, on: day)
                } remove: { set in
                    store.remove(set, from: exercise, on: day)
                } logPlan: { weight in
                    if store.logSuggestedSets(for: exercise, on: day, startingWeight: weight) == .updated {
                        awaitingPlanLoad = nil
                    }
                } cancelPlan: {
                    awaitingPlanLoad = nil
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
        }
    }

    private func rowSummary(_ exercise: Exercise, sets: [TrainingSet], target: Progression) -> String {
        guard let last = sets.last else { return target.targetText(for: exercise) }
        let count = "\(sets.count) \(sets.count == 1 ? "set" : "sets")"
        return "\(count) · Last \(last.reps) × \(exercise.loadText(last.weight))"
    }
}
