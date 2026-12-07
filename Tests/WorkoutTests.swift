import Foundation

@main
struct WorkoutTests {
    @MainActor static func main() {
        let push = TrainingDay.push
        let pull = TrainingDay.pull
        let bench = push.exercises[0]
        let incline = push.exercises[1]
        let pushdown = push.exercises[4]
        let core = Exercise.core[0]
        check(TrainingMode.his.days.allSatisfy { $0.exercises.count == 10 }, "ten choices per original day")
        for mode in TrainingMode.allCases {
            let exercises = mode.days.flatMap(\.exercises) + mode.coreExercises
            check(Set(exercises.map(\.id)).count == exercises.count, "stable, unique exercise IDs within each routine")
        }

        let suite = "thor.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WorkoutStore(defaults: defaults)
        let startingPlan = store.progression(for: bench, on: push)
        check(startingPlan.sets.map(\.reps) == [6, 6, 6], "first workout prefills all three set targets")
        check(startingPlan.sets.allSatisfy { $0.weight == nil }, "no invented starting load")
        check(store.progression(for: core, on: push).sets.allSatisfy { $0.weight == 0 }, "bodyweight starts at zero added load")
        check(TrainingSet(reps: "10", weight: "12,5")?.weight == 12.5, "decimal comma")
        check(TrainingSet(reps: "10", weight: "12.5")?.weight == 12.5, "decimal point")
        check(TrainingSet(reps: "0", weight: "12") == nil, "zero reps invalid")
        check(TrainingSet(reps: 10, weight: .infinity) == nil, "nonfinite weight invalid")

        check(store.nextDay == .push, "rotation starts with Push")
        store.start(push, at: date(0))
        store.start(pull)
        check(store.active?.day == push, "a second start preserves the draft")
        check(store.active?.completed.isEmpty == true, "new sessions start unchecked")
        store.finish()
        check(store.history(for: push).isEmpty, "empty sessions never enter history")
        check(store.nextDay == .push, "empty sessions do not advance rotation")

        check(store.toggleCompletion(for: bench, on: push) == .needsWeight && store.active == nil,
              "quick logging asks for a real initial load before recording anything")
        check(store.logSuggestedSets(for: bench, on: push, startingWeight: 20) == .updated,
              "one chosen load can log all proposed sets")
        let suggested = store.active!.sets(for: bench)
        check(suggested.map(\.weight) == [20, 20, 20] && suggested.map(\.reps) == [6, 6, 6], "quick logging uses the goal and chosen load")
        store.logSuggestedSets(for: bench, on: push, startingWeight: 20)
        check(store.active?.sets(for: bench) == suggested, "repeated quick logging does not duplicate sets")
        let editedGoal = TrainingSet(id: suggested[0].id, reps: 7, weight: 22.5)!
        store.save(editedGoal, for: bench, on: push)
        store.toggleCompletion(for: bench, on: push)
        check(store.active?.sets(for: bench) == [editedGoal], "undo removes suggested sets and keeps edited actuals")
        check(store.active?.completed.isEmpty == true, "undo unchecks the exercise")
        store.toggleCompletion(for: bench, on: push)
        check(store.active?.sets(for: bench).map(\.weight) == [22.5, 22.5, 22.5], "rechecking fills only the missing sets")
        check(store.active?.sets(for: bench).first == editedGoal, "quick logging preserves manually logged reps and load")
        store.toggleCompletion(for: bench, on: push)
        store.remove(editedGoal, from: bench, on: push)
        store.finish()

        check(store.toggleCompletion(for: core, on: push) == .updated, "checking an exercise with a known load can start a session")
        check(store.active?.completed == [core.id] && store.active?.sets(for: core).count == 3, "checking an exercise logs the plan")
        check(store.toggleCompletion(for: bench, on: pull) == .unavailable, "another day cannot change the active draft")
        let original = TrainingSet(reps: 4, weight: 20)!
        let second = TrainingSet(reps: 5, weight: 22.5)!
        store.save(original, for: bench, on: pull)
        check(store.active?.setCount == 3, "sets cannot enter the wrong day")
        store.save(original, for: bench, on: push)
        check(store.active?.completed.contains(bench.id) == true, "logging one set checks the exercise")
        store.save(second, for: bench, on: push)
        store.save(TrainingSet(id: original.id, reps: 6, weight: 20)!, for: bench, on: push)
        store.save(TrainingSet(reps: 12, weight: 0)!, for: core, on: push)

        let resumed = WorkoutStore(defaults: defaults)
        check(resumed.active?.completed == [core.id, bench.id], "automatic checkmarks survive relaunch")
        check(resumed.active?.sets(for: bench).map(\.reps) == [6, 5], "edited reps survive relaunch without affecting other sets")
        check(resumed.active?.sets(for: bench).map(\.weight) == [20, 22.5], "sets retain different weights")
        resumed.toggleCompletion(for: core, on: push)
        check(resumed.active?.sets(for: core).count == 1, "unchecking preserves logged sets")
        resumed.remove(original, from: bench, on: push)
        resumed.remove(second, from: bench, on: push)
        check(resumed.active?.exerciseCount == 1, "removing the last set clears the exercise")
        check(resumed.active?.completed.isEmpty == true, "removing the last set clears its checkmark")
        resumed.save(TrainingSet(reps: 12, weight: 20)!, for: pushdown, on: push)
        resumed.finish(at: date(1))
        check(resumed.nextDay == .pull, "finishing Push selects Pull next")
        check(resumed.progression(for: incline, on: push).action == .start, "a different exercise stays at its starting target")
        let corePlan = resumed.progression(for: core, on: pull)
        check(corePlan.sets.map(\.reps) == [12, 8], "core carries the known set forward and starts an extra set at the lower target")

        record(resumed, bench, on: push, sets: [(8, 20), (10, 50), (9, 50), (10, 50)], at: date(2))
        let build = resumed.progression(for: bench, on: push)
        check(build.action == .addReps && build.sets.map(\.reps) == [10, 10, 10]
              && build.sets.allSatisfy { $0.weight == 50 }, "ignore warm-ups and progress the lowest working set")
        record(resumed, bench, on: push, sets: [(10, 50), (10, 50), (10, 50)], at: date(3))
        check(resumed.progression(for: bench, on: push).action == .repeatTarget, "only one workout met the ceiling")
        record(resumed, incline, on: push, sets: [(8, 10)], at: date(4))
        record(resumed, bench, on: push, sets: [(10, 50), (10, 50), (11, 50)], at: date(5))
        let increase = resumed.progression(for: bench, on: push)
        check(increase.action == .addWeight && increase.sets.map(\.reps) == [6, 6, 6]
              && increase.sets.allSatisfy { $0.weight == 52.5 }, "two qualifying sessions, even when skipped once")
        check(resumed.progression(for: incline, on: push).sets.first?.weight == 10, "exercise history is independent")
        check(resumed.history(for: push).map(\.date) == [date(5), date(4), date(3), date(2), date(1)], "keep five sessions for Push")
        check(resumed.history(for: push).last?.setCount == 2, "older sets remain available in history")
        check(resumed.progression(for: pushdown, on: push).action == .start, "older sessions do not fill gaps in the progression window")
        check(resumed.progression(for: core, on: pull).action == .start, "older sessions do not feed shared core progression")

        let topSets = (1...3).map { _ in TrainingSet(reps: 10, weight: 50)! }
        let shortSets = (1...3).map { _ in TrainingSet(reps: 9, weight: 50)! }
        check(Progression(exercise: bench, recentSets: [topSets, shortSets, topSets]).action == .addWeight, "third appearance can confirm today's target")
        check(Progression(exercise: bench, recentSets: [shortSets, topSets, topSets]).action == .addReps, "a below-target latest workout prevents adding weight")
        let mixed = [10, 9, 8, 8].map { TrainingSet(reps: $0, weight: 50)! }
        let mixedPlan = Progression(exercise: bench, recentSets: [mixed, mixed, topSets])
        check(mixedPlan.sets.map(\.reps) == [10, 9, 8, 9], "use typical set count and add only one rep while preserving different targets")
        let missed = [8, 7, 5].map { TrainingSet(reps: $0, weight: 50)! }
        check(Progression(exercise: bench, recentSets: [missed, shortSets]).sets.map(\.reps) == [8, 7, 5], "repeat the reps after missing the lower target")
        let light = (1...3).map { _ in TrainingSet(reps: 10, weight: 10)! }
        let lightPlan = Progression(exercise: bench, recentSets: [light, light])
        check(lightPlan.action == .addReps && lightPlan.sets.map(\.reps) == [10, 10, 11], "oversized load increases stay at the same weight")
        let atBodyweight = (1...2).map { _ in TrainingSet(reps: 12, weight: 0)! }
        let bodyweightPlan = Progression(exercise: core, recentSets: [atBodyweight, atBodyweight])
        check(bodyweightPlan.sets.map(\.reps) == [12, 13] && bodyweightPlan.sets.allSatisfy { $0.weight == 0 }, "bodyweight sets progress without invented added load")

        record(resumed, pull.exercises[0], on: pull, sets: [(6, 0)], at: date(6))
        let reloaded = WorkoutStore(defaults: defaults)
        check(reloaded.history(for: push).count == 5 && reloaded.history(for: pull).count == 1, "history limits are independent")
        check(reloaded.active == nil, "finish clears the persisted draft")
        check(reloaded.nextDay == .legs, "latest completed day across history determines the next session after relaunch")
        check(reloaded.history(for: push).first?.sets(for: bench).map(\.reps) == [10, 10, 11], "review retains each set")

        let activeExercise = TrainingDay.legs.exercises[0]
        reloaded.save(original, for: activeExercise, on: .legs)
        check(reloaded.active?.sets(for: activeExercise) == [original], "logging a set can start a session")
        let startedAt = reloaded.active?.date
        let storageKey = "thor.workouts.v1"
        var oldStorage = try! JSONSerialization.jsonObject(with: defaults.data(forKey: storageKey)!) as! [String: Any]
        let drafts = oldStorage.removeValue(forKey: "drafts") as! [Any]
        var oldDraft = drafts[1] as! [String: Any]
        oldDraft.removeValue(forKey: "completed")
        oldDraft.removeValue(forKey: "suggestedSetIDs")
        oldStorage["draft"] = oldDraft
        oldStorage.removeValue(forKey: "mode")
        oldStorage["plans"] = ["legs", [activeExercise.id]]
        defaults.set(try! JSONSerialization.data(withJSONObject: oldStorage), forKey: storageKey)
        let upgraded = WorkoutStore(defaults: defaults)
        check(upgraded.mode == .his, "existing installs default to the original routine")
        check(upgraded.active?.completed == [activeExercise.id], "pre-upgrade logged exercises keep their old done status")
        upgraded.toggleCompletion(for: activeExercise, on: .legs)
        check(upgraded.active?.sets(for: activeExercise) == [original], "pre-upgrade sets stay saved when unchecked")
        check(upgraded.active?.date == startedAt, "the active timer retains its start date across launches")
        check(upgraded.history(for: push).count == 5, "pre-upgrade storage preserves history")
        upgraded.finish(at: date(7))
        check(upgraded.nextDay == .push, "rotation wraps from Legs to Push")

        record(upgraded, bench, on: push, sets: [(8, 45), (8, 45), (8, 45)], at: date(8))
        let newest = upgraded.history(for: push)[0]
        check(upgraded.history(for: push).map(\.date) == [date(8), date(5), date(4), date(3), date(2)], "finishing a sixth session removes the oldest")
        check(upgraded.progression(for: bench, on: push).sets.first?.weight == 45, "the newest session drives progression")
        upgraded.start(.legs, at: date(9))
        let draftID = upgraded.active?.id
        upgraded.delete(newest)
        upgraded.delete(newest)
        let afterDeletion = WorkoutStore(defaults: defaults)
        check(afterDeletion.history(for: push).map(\.date) == [date(5), date(4), date(3), date(2)], "deleting is persistent and repeatable")
        check(afterDeletion.history(for: pull).count == 1 && afterDeletion.history(for: .legs).count == 1, "deleting a Push session leaves other days alone")
        check(afterDeletion.active?.id == draftID, "deleting a finished session leaves the draft alone")
        check(afterDeletion.progression(for: bench, on: push).sets.first?.weight == 52.5, "deleting recalculates progression from remaining sessions")
        check(afterDeletion.nextDay == .push, "deleting the newest completed session updates the rotation")
        checkModes()
        print("Thor catalog, logging, history, progression, routine isolation, migration, and cardio checks passed.")
    }

    @MainActor private static func checkModes() {
        let suite = "thor.tests.modes.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WorkoutStore(defaults: defaults)
        let hisHipThrust = TrainingDay.legs.exercises.first { $0.id == "hip-thrust" }!
        let hersHipThrust = TrainingDay.glutes.exercises[0]
        let hersCore = TrainingMode.hers.coreExercises[0]

        store.start(.legs)
        store.save(TrainingSet(reps: 10, weight: 55)!, for: hisHipThrust, on: .legs)
        store.save(TrainingSet(reps: 11, weight: 0)!, for: Exercise.core[0], on: .legs)
        store.finish(at: date(1))
        store.start(.pull, at: date(2))
        let hisDraftID = store.active?.id

        store.selectMode(.hers)
        check(store.active == nil && store.nextDay == .glutes, "Hers starts its own rotation without taking over the His draft")
        check(store.progression(for: hersHipThrust, on: .glutes).action == .start, "shared lifts have separate progression")
        let startingCore = store.progression(for: hersCore, on: .upper)
        check(startingCore.action == .start && startingCore.sets.count == 2, "Hers core has its own history and programmed starting sets")
        store.start(.push)
        store.saveCardio(minutes: 0, on: .glutes)
        store.saveCardio(minutes: 15, on: .legs)
        check(store.active == nil, "invalid cardio and days from a different routine cannot start a workout")

        store.saveCardio(minutes: 12, on: .glutes)
        let reopened = WorkoutStore(defaults: defaults)
        check(reopened.mode == .hers && reopened.active?.cardioMinutes == 12, "routine selection and cardio survive relaunch")
        reopened.finish(at: date(3))
        check(reopened.nextDay == .upper && reopened.history(for: .glutes).first?.cardioMinutes == 12,
              "cardio alone is stored and advances the Hers rotation")

        reopened.start(.glutes)
        reopened.save(TrainingSet(reps: 8, weight: 37.5)!, for: hersHipThrust, on: .glutes)
        reopened.save(TrainingSet(reps: 9, weight: 0)!, for: hersCore, on: .glutes)
        reopened.finish(at: date(4))
        check(reopened.progression(for: hersCore, on: .lower).sets.first?.reps == 9, "core history is shared among Hers days")

        reopened.selectMode(.his)
        check(reopened.active?.id == hisDraftID && reopened.nextDay == .push, "switching back resumes the original draft and rotation")
        check(reopened.history(for: .legs).count == 1, "Hers workouts do not overwrite His history")
        check(reopened.progression(for: hisHipThrust, on: .legs).sets.first?.weight == 55, "Hers loads do not affect His suggestions")
    }

    @MainActor private static func record(_ store: WorkoutStore, _ exercise: Exercise, on day: TrainingDay, sets: [(Int, Double)], at date: Date) {
        store.start(day)
        for (reps, weight) in sets {
            store.save(TrainingSet(reps: reps, weight: weight)!, for: exercise, on: day)
        }
        store.finish(at: date)
    }

    private static func date(_ value: Int) -> Date { Date(timeIntervalSince1970: TimeInterval(value)) }

    private static func check(_ condition: @autoclosure () -> Bool, _ label: String) {
        precondition(condition(), label)
    }
}
