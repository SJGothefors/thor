import Combine
import Foundation

struct TrainingSet: Codable, Equatable, Identifiable {
    let id: UUID
    let reps: Int
    let weight: Double

    static let maxReps = 999
    static let maxWeight = 1_000.0

    init?(id: UUID = UUID(), reps: Int, weight: Double) {
        guard (1...Self.maxReps).contains(reps), (0...Self.maxWeight).contains(weight) else { return nil }
        self.id = id
        self.reps = reps
        self.weight = (weight * 100).rounded() / 100
    }

    init?(id: UUID = UUID(), reps: String, weight: String) {
        let normalized = weight.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard let count = Int(reps.trimmingCharacters(in: .whitespacesAndNewlines)),
              normalized.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }),
              let load = Double(normalized) else { return nil }
        self.init(id: id, reps: count, weight: load)
    }
}

struct Workout: Codable, Identifiable {
    let id: UUID
    let day: TrainingDay
    var date: Date
    var entries: [String: [TrainingSet]] = [:]
    var completed: Set<String> = []
    var suggestedSetIDs: Set<UUID> = []
    var cardioMinutes: Int?

    static let cardioRange = 1...90

    var recordedExercises: Set<String> { completed.union(entries.keys) }
    var exerciseCount: Int { recordedExercises.count }
    var setCount: Int { entries.values.reduce(0) { $0 + $1.count } }
    var hasActivity: Bool { exerciseCount > 0 || cardioMinutes != nil }

    func sets(for exercise: Exercise) -> [TrainingSet] { entries[exercise.id, default: []] }

    init(day: TrainingDay, date: Date) {
        id = UUID()
        self.day = day
        self.date = date
    }

    private enum CodingKeys: String, CodingKey { case id, day, date, entries, completed, suggestedSetIDs, cardioMinutes }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        day = try container.decode(TrainingDay.self, forKey: .day)
        date = try container.decode(Date.self, forKey: .date)
        entries = try container.decode([String: [TrainingSet]].self, forKey: .entries)
        completed = try container.decodeIfPresent(Set<String>.self, forKey: .completed) ?? Set(entries.keys)
        suggestedSetIDs = try container.decodeIfPresent(Set<UUID>.self, forKey: .suggestedSetIDs) ?? []
        cardioMinutes = try container.decodeIfPresent(Int.self, forKey: .cardioMinutes)
    }
}

@MainActor
final class WorkoutStore: ObservableObject {
    static let historyLimit = 5

    enum CompletionResult { case updated, needsWeight, unavailable }

    private struct Storage: Codable {
        var mode = TrainingMode.his
        var drafts: [TrainingMode: Workout] = [:]
        var history: [TrainingDay: [Workout]] = [:]

        init() {}

        private enum CodingKeys: String, CodingKey { case mode, drafts, history }
        private enum LegacyKeys: String, CodingKey { case draft }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            mode = try container.decodeIfPresent(TrainingMode.self, forKey: .mode) ?? .his
            drafts = try container.decodeIfPresent([TrainingMode: Workout].self, forKey: .drafts) ?? [:]
            history = try container.decode([TrainingDay: [Workout]].self, forKey: .history)

            let legacy = try decoder.container(keyedBy: LegacyKeys.self)
            if let draft = try legacy.decodeIfPresent(Workout.self, forKey: .draft), drafts[draft.day.mode] == nil {
                drafts[draft.day.mode] = draft
            }
        }
    }

    private static let storageKey = "thor.workouts.v1"
    private let defaults: UserDefaults
    @Published private var storage: Storage {
        didSet {
            if let data = try? JSONEncoder().encode(storage) {
                defaults.set(data, forKey: Self.storageKey)
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let data = defaults.data(forKey: Self.storageKey)
        storage = data.flatMap { try? JSONDecoder().decode(Storage.self, from: $0) } ?? Storage()
    }

    var mode: TrainingMode { storage.mode }
    var active: Workout? { storage.drafts[mode] }

    func selectMode(_ mode: TrainingMode) {
        guard mode != self.mode else { return }
        storage.mode = mode
    }

    var nextDay: TrainingDay {
        let latest = mode.days.compactMap { history(for: $0).first }.max { $0.date < $1.date }
        return latest?.day.next ?? mode.days[0]
    }

    func start(_ day: TrainingDay, at date: Date = .now) {
        guard active == nil, day.mode == mode else { return }
        storage.drafts[mode] = Workout(day: day, date: date)
    }

    @discardableResult
    func toggleCompletion(for exercise: Exercise, on day: TrainingDay) -> CompletionResult {
        guard var draft = active, draft.day == day, draft.completed.remove(exercise.id) != nil else {
            return logSuggestedSets(for: exercise, on: day)
        }
        let kept = draft.sets(for: exercise).filter { draft.suggestedSetIDs.remove($0.id) == nil }
        draft.entries[exercise.id] = kept.isEmpty ? nil : kept
        storage.drafts[mode] = draft
        return .updated
    }

    @discardableResult
    func logSuggestedSets(for exercise: Exercise, on day: TrainingDay,
                          startingWeight: Double? = nil) -> CompletionResult {
        guard var draft = editableDraft(on: day) else { return .unavailable }
        let existing = draft.sets(for: exercise)
        let remaining = progression(for: exercise, on: day).sets.dropFirst(existing.count)
        let fallbackWeight = existing.last?.weight ?? startingWeight
        let added = remaining.compactMap { goal -> TrainingSet? in
            guard let weight = goal.weight ?? fallbackWeight else { return nil }
            return TrainingSet(reps: goal.reps, weight: weight)
        }
        guard added.count == remaining.count else { return .needsWeight }

        draft.entries[exercise.id] = existing + added
        draft.suggestedSetIDs.formUnion(added.map(\.id))
        draft.completed.insert(exercise.id)
        storage.drafts[mode] = draft
        return .updated
    }

    func save(_ set: TrainingSet, for exercise: Exercise, on day: TrainingDay) {
        guard var draft = editableDraft(on: day) else { return }
        var sets = draft.sets(for: exercise)
        if let index = sets.firstIndex(where: { $0.id == set.id }) {
            sets[index] = set
        } else {
            sets.append(set)
        }
        draft.entries[exercise.id] = sets
        draft.suggestedSetIDs.remove(set.id)
        draft.completed.insert(exercise.id)
        storage.drafts[mode] = draft
    }

    private func editableDraft(on day: TrainingDay) -> Workout? {
        guard day.mode == mode else { return nil }
        guard let active else { return Workout(day: day, date: .now) }
        return active.day == day ? active : nil
    }

    func remove(_ set: TrainingSet, from exercise: Exercise, on day: TrainingDay) {
        guard var draft = active, draft.day == day else { return }
        let sets = draft.sets(for: exercise).filter { $0.id != set.id }
        draft.entries[exercise.id] = sets.isEmpty ? nil : sets
        draft.suggestedSetIDs.remove(set.id)
        if sets.isEmpty { draft.completed.remove(exercise.id) }
        storage.drafts[mode] = draft
    }

    func saveCardio(minutes: Int?, on day: TrainingDay) {
        guard day.cardioGoal != nil else { return }
        if let minutes, !Workout.cardioRange.contains(minutes) { return }
        guard var draft = minutes == nil ? active : editableDraft(on: day), draft.day == day else { return }
        draft.cardioMinutes = minutes
        storage.drafts[mode] = draft
    }

    func finish(at date: Date = .now) {
        guard var draft = active else { return }
        var updated = storage
        updated.drafts[mode] = nil
        if draft.hasActivity {
            draft.date = date
            updated.history[draft.day] = Array(([draft] + history(for: draft.day)).prefix(Self.historyLimit))
        }
        storage = updated
    }

    func history(for day: TrainingDay) -> [Workout] { storage.history[day, default: []] }

    func delete(_ session: Workout) {
        var sessions = history(for: session.day)
        guard let index = sessions.firstIndex(where: { $0.id == session.id }) else { return }
        sessions.remove(at: index)
        storage.history[session.day] = sessions
    }

    func progression(for exercise: Exercise, on day: TrainingDay) -> Progression {
        let isCore = day.mode.coreExercises.contains { $0.id == exercise.id }
        let sessions = isCore
            ? day.mode.days.flatMap { recentHistory(for: $0) }.sorted { $0.date > $1.date }
            : Array(recentHistory(for: day))
        let recentSets = sessions.map { $0.sets(for: exercise) }.filter { !$0.isEmpty }
        return Progression(exercise: exercise, recentSets: recentSets)
    }

    private func recentHistory(for day: TrainingDay) -> ArraySlice<Workout> {
        history(for: day).prefix(Progression.sessionLimit)
    }
}
