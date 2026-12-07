import SwiftUI

@main
struct ThorApp: App {
    @StateObject private var store = WorkoutStore()

    var body: some Scene {
        WindowGroup {
            let accent = TrainingStyle.accent(for: store.mode)
            ContentView(store: store)
                .environment(\.trainingAccent, accent)
                .tint(accent)
        }
    }
}

enum TrainingStyle {
    static let background = Color(uiColor: .systemGroupedBackground)
    static let panel = Color(uiColor: .secondarySystemGroupedBackground)
    static let muted = Color.secondary
    static let fill = Color(uiColor: .quaternarySystemFill)
    static func accent(for mode: TrainingMode) -> Color {
        guard mode == .hers else { return Color(uiColor: .systemBlue) }
        return Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 1, green: 0.41, blue: 0.63, alpha: 1)
                : UIColor(red: 0.74, green: 0.12, blue: 0.35, alpha: 1)
        })
    }
}

extension EnvironmentValues {
    @Entry var trainingAccent = Color(uiColor: .systemBlue)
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
    @Environment(\.trainingAccent) private var accent

    var body: some View {
        HStack(spacing: 0) {
            ForEach(selected.mode.days) { day in
                let isSelected = selected == day
                Button { select(day) } label: {
                    Text(day.title)
                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? accent : .secondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Capsule().fill(accent)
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
