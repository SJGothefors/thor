import Foundation

enum TrainingMode: String, CaseIterable, Codable, Identifiable {
    case his, hers

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var days: [TrainingDay] {
        switch self {
        case .his: [.push, .pull, .legs]
        case .hers: [.glutes, .upper, .lower]
        }
    }

    var coreExercises: [Exercise] { self == .his ? Exercise.core : Exercise.hersCore }
}

enum TrainingDay: String, CaseIterable, Codable, Identifiable {
    case push, pull, legs, glutes, upper, lower

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var mode: TrainingMode {
        switch self {
        case .push, .pull, .legs: .his
        case .glutes, .upper, .lower: .hers
        }
    }

    var next: TrainingDay {
        switch self {
        case .push: .pull
        case .pull: .legs
        case .legs: .push
        case .glutes: .upper
        case .upper: .lower
        case .lower: .glutes
        }
    }

    var focus: String {
        switch self {
        case .push: "Chest, shoulders, triceps"
        case .pull: "Back, rear delts, biceps"
        case .legs: "Quads, glutes, hamstrings, calves"
        case .glutes: "Glutes and hamstrings"
        case .upper: "Back, shoulders and arms"
        case .lower: "Glutes, quads and hamstrings"
        }
    }

    var exercises: [Exercise] {
        switch self {
        case .push: Self.pushExercises
        case .pull: Self.pullExercises
        case .legs: Self.legExercises
        case .glutes: Self.gluteExercises
        case .upper: Self.upperExercises
        case .lower: Self.lowerExercises
        }
    }

    var cardioGoal: Int? {
        switch self {
        case .glutes: 10
        case .upper: 20
        case .lower: 15
        case .push, .pull, .legs: nil
        }
    }

    private static let pushExercises: [Exercise] = [
        .init("bench-press", "Barbell Bench Press", .barbell, 6...10),
        .init("incline-dumbbell-press", "Incline Dumbbell Press", .dumbbell, 8...12),
        .init("overhead-press", "Barbell Overhead Press", .barbell, 6...10),
        .init("lateral-raise", "Dumbbell Lateral Raise", .dumbbell, 12...15),
        .init("rope-pushdown", "Rope Triceps Pushdown", .cable, 10...15),
        .init("machine-chest-press", "Machine Chest Press", .machine, 8...12),
        .init("cable-fly", "Cable Chest Fly", .cable, 10...15),
        .init("dumbbell-shoulder-press", "Dumbbell Shoulder Press", .dumbbell, 8...12),
        .init("overhead-triceps-extension", "Overhead Triceps Extension", .cable, 10...15),
        .init("dip", "Dip", .bodyweight, 6...10)
    ]

    private static let pullExercises: [Exercise] = [
        .init("pull-up", "Pull-up", .bodyweight, 5...10),
        .init("lat-pulldown", "Lat Pulldown", .cable, 8...12),
        .init("barbell-row", "Barbell Row", .barbell, 6...10),
        .init("seated-cable-row", "Seated Cable Row", .cable, 8...12),
        .init("dumbbell-row", "One-arm Dumbbell Row", .dumbbell, 8...12),
        .init("face-pull", "Face Pull", .cable, 12...15),
        .init("reverse-fly", "Reverse Pec Deck Fly", .machine, 12...15),
        .init("dumbbell-curl", "Dumbbell Curl", .dumbbell, 8...12),
        .init("hammer-curl", "Hammer Curl", .dumbbell, 10...15),
        .init("cable-curl", "Cable Curl", .cable, 10...15)
    ]

    private static let legExercises: [Exercise] = [
        .init("back-squat", "Barbell Back Squat", .barbell, 6...10),
        .init("romanian-deadlift", "Barbell Romanian Deadlift", .barbell, 6...10),
        .init("leg-press", "Leg Press", .machine, 8...12),
        .init("split-squat", "Bulgarian Split Squat", .dumbbell, 8...12),
        .init("leg-curl", "Seated Leg Curl", .machine, 10...15),
        .init("leg-extension", "Leg Extension", .machine, 10...15),
        .init("hip-thrust", "Barbell Hip Thrust", .barbell, 8...12),
        .init("dumbbell-lunge", "Dumbbell Reverse Lunge", .dumbbell, 8...12),
        .init("standing-calf-raise", "Standing Calf Raise", .machine, 10...15),
        .init("seated-calf-raise", "Seated Calf Raise", .machine, 10...15)
    ]

    private static let gluteExercises: [Exercise] = [
        .init("hip-thrust", "Barbell Hip Thrust", .barbell, 8...12),
        .init("split-squat", "Bulgarian Split Squat (each side)", .dumbbell, 8...12, sets: 2),
        .init("leg-curl", "Seated Leg Curl", .machine, 10...15, sets: 2),
        .init("hip-abduction", "Machine Hip Abduction", .machine, 12...20, sets: 2)
    ]

    private static let upperExercises: [Exercise] = [
        .init("lat-pulldown", "Lat Pulldown", .cable, 8...12),
        .init("seated-cable-row", "Seated Cable Row", .cable, 8...12),
        .init("incline-dumbbell-press", "Incline Dumbbell Press", .dumbbell, 8...12, sets: 2),
        .init("lateral-raise", "Dumbbell Lateral Raise", .dumbbell, 12...15, sets: 2),
        .init("dumbbell-curl", "Dumbbell Curl", .dumbbell, 10...15, sets: 2),
        .init("rope-pushdown", "Rope Triceps Pushdown", .cable, 10...15, sets: 2)
    ]

    private static let lowerExercises: [Exercise] = [
        .init("romanian-deadlift", "Barbell Romanian Deadlift", .barbell, 8...12),
        .init("leg-press", "Leg Press", .machine, 10...15),
        .init("step-up", "Dumbbell Step-Up (each side)", .dumbbell, 8...12, sets: 2)
    ]
}

struct Exercise: Identifiable {
    enum Equipment {
        case barbell, dumbbell, cable, machine, bodyweight

        var weightStep: Double {
            switch self {
            case .dumbbell: 1
            case .barbell, .cable, .bodyweight: 2.5
            case .machine: 5
            }
        }

        var weightLabel: String {
            switch self {
            case .dumbbell: "kg per dumbbell"
            case .bodyweight: "Added kg"
            default: "Weight (kg)"
            }
        }
    }

    let id: String
    let name: String
    let equipment: Equipment
    let reps: ClosedRange<Int>
    let targetSets: Int

    init(_ id: String, _ name: String, _ equipment: Equipment, _ reps: ClosedRange<Int>, sets: Int = 3) {
        self.id = id
        self.name = name
        self.equipment = equipment
        self.reps = reps
        targetSets = sets
    }

    static let core: [Exercise] = [
        .init("dead-bug", "Dead Bug", .bodyweight, 8...12),
        .init("reverse-crunch", "Reverse Crunch", .bodyweight, 10...15),
        .init("hanging-knee-raise", "Hanging Knee Raise", .bodyweight, 8...12),
        .init("cable-crunch", "Cable Crunch", .cable, 10...15)
    ]

    static let hersCore: [Exercise] = [
        .init("dead-bug", "Dead Bug (each side)", .bodyweight, 8...12, sets: 2),
        .init("reverse-crunch", "Reverse Crunch", .bodyweight, 10...15, sets: 2),
        .init("pallof-press", "Cable Pallof Press (each side)", .cable, 8...12, sets: 2)
    ]

    func loadText(_ weight: Double) -> String {
        if equipment == .bodyweight && weight == 0 { return "Bodyweight" }
        let label: String
        switch equipment {
        case .bodyweight: label = "kg added"
        case .dumbbell: label = "kg per dumbbell"
        default: label = "kg"
        }
        return "\(Self.weightText(weight)) \(label)"
    }

    static func weightText(_ weight: Double) -> String {
        weight.formatted(.number.grouping(.never).precision(.fractionLength(0...2)))
    }
}

struct Progression: Equatable {
    static let sessionLimit = 3

    struct SetGoal: Equatable {
        let reps: Int
        let weight: Double?

        func summary(for exercise: Exercise) -> String {
            let repsText = "\(reps) \(reps == 1 ? "rep" : "reps")"
            guard let weight else { return repsText }
            return "\(repsText) · \(exercise.loadText(weight))"
        }
    }

    enum Action: Equatable {
        case start, addReps, repeatTarget, addWeight

        var title: String {
            switch self {
            case .start: "Starting target"
            case .addReps: "Aim for one more rep"
            case .repeatTarget: "Repeat your working sets"
            case .addWeight: "Try a small weight increase"
            }
        }
    }

    let action: Action
    let sets: [SetGoal]

    init(exercise: Exercise, recentSets: [[TrainingSet]]) {
        let workingSessions = recentSets.prefix(Self.sessionLimit).map(Self.workingSets).filter { !$0.isEmpty }
        guard let latest = workingSessions.first, let workingWeight = latest.first?.weight else {
            action = .start
            sets = Array(repeating: SetGoal(reps: exercise.reps.lowerBound,
                                           weight: exercise.equipment == .bodyweight ? 0 : nil),
                         count: exercise.targetSets)
            return
        }

        let recentCounts = workingSessions.map(\.count).sorted()
        let setCount = min(4, max(2, recentCounts[(recentCounts.count - 1) / 2]))
        let ceiling = exercise.reps.upperBound
        let step = exercise.equipment.weightStep
        let nextWeight = workingWeight + step
        let canAddWeight = nextWeight <= TrainingSet.maxWeight
            && step <= workingWeight / 10
        let hitTarget = workingSessions.map { sets in
            sets.first?.weight == workingWeight
                && sets.count >= setCount
                && sets.prefix(setCount).allSatisfy { $0.reps >= ceiling }
        }

        if canAddWeight && hitTarget.first == true && hitTarget.filter({ $0 }).count >= 2 {
            action = .addWeight
            sets = Array(repeating: SetGoal(reps: exercise.reps.lowerBound, weight: nextWeight), count: setCount)
            return
        }

        let bodyweightOnly = exercise.equipment == .bodyweight && workingWeight == 0
        let repLimit = bodyweightOnly ? TrainingSet.maxReps : (canAddWeight ? ceiling : ceiling + 2)
        var goals = latest.prefix(setCount).map { min($0.reps, repLimit) }
        let lowest = goals.min() ?? exercise.reps.lowerBound
        if goals.count == setCount, lowest >= exercise.reps.lowerBound,
           lowest < repLimit, let weakest = goals.lastIndex(of: lowest) {
            goals[weakest] += 1
            action = .addReps
        } else {
            action = .repeatTarget
            goals += Array(repeating: min(lowest, exercise.reps.lowerBound), count: setCount - goals.count)
        }
        sets = goals.map { SetGoal(reps: $0, weight: workingWeight) }
    }

    func targetText(for exercise: Exercise) -> String {
        let reps = sets.map(\.reps)
        let target = if let first = reps.first, reps.allSatisfy({ $0 == first }) {
            "\(sets.count) × \(first) reps"
        } else {
            "\(reps.map(String.init).joined(separator: "/")) reps"
        }
        guard let weight = sets.first?.weight else { return target }
        return "\(target) · \(exercise.loadText(weight))"
    }

    private static func workingSets(_ sets: [TrainingSet]) -> [TrainingSet] {
        let counts = sets.reduce(into: [Double: Int]()) { $0[$1.weight, default: 0] += 1 }
        let weight = counts.keys.max { left, right in
            let leftCount = counts[left, default: 0]
            let rightCount = counts[right, default: 0]
            return leftCount == rightCount ? left < right : leftCount < rightCount
        }
        return sets.filter { $0.weight == weight }
    }
}
