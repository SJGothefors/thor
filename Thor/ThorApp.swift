import SwiftUI

@main
struct ThorApp: App {
    @StateObject private var store = WorkoutStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .tint(TrainingStyle.accent)
        }
    }
}

enum TrainingStyle {
    static let background = Color(uiColor: .systemGroupedBackground)
    static let panel = Color(uiColor: .secondarySystemGroupedBackground)
    static let muted = Color.secondary
    static let fill = Color(uiColor: .quaternarySystemFill)
    static let accent = Color(uiColor: .systemBlue)
}

struct TrainingPanel: ViewModifier {
    func body(content: Content) -> some View {
        content.background(TrainingStyle.panel, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct TrainingButton: ViewModifier {
    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 10))
            .controlSize(.regular)
    }
}

struct DayTabs: View {
    let selected: TrainingDay
    let select: (TrainingDay) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(TrainingDay.allCases) { day in
                let isSelected = selected == day
                Button { select(day) } label: {
                    Text(day.title)
                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? TrainingStyle.accent : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Capsule().fill(TrainingStyle.accent)
                                    .frame(width: 24, height: 2)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityHint(day.focus)
                .accessibilityIdentifier("tab-\(day.id)")
            }
        }
        .background(TrainingStyle.panel)
        .overlay(alignment: .bottom) { Divider().allowsHitTesting(false) }
    }
}
