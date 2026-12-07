import SwiftUI

struct CardioLogView: View {
    let goal: Int
    let logged: Int?
    let canLog: Bool
    let save: (Int?) -> Void

    @State private var editingMinutes: Int?
    @Environment(\.trainingAccent) private var accent

    private var minutes: Binding<Int> {
        Binding(get: { editingMinutes ?? goal }, set: { editingMinutes = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Cardio")
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Button {
                        save(logged == nil ? goal : nil)
                        editingMinutes = nil
                    } label: {
                        Image(systemName: logged == nil ? "circle" : "checkmark.circle.fill")
                            .font(.body.weight(.medium))
                            .foregroundStyle(logged == nil ? TrainingStyle.muted : accent)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canLog)
                    .accessibilityLabel(logged == nil ? "Log \(goal) minutes of cardio" : "Clear logged cardio")

                    Button {
                        editingMinutes = editingMinutes == nil ? logged ?? goal : nil
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Brisk walk or bike").font(.subheadline.weight(.semibold))
                                Text(logged.map { "\($0) min logged" } ?? "\(goal) min · Conversational pace")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(TrainingStyle.muted)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: editingMinutes == nil ? "chevron.down" : "chevron.up")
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
                    .disabled(!canLog)
                }

                if let editingMinutes, canLog {
                    VStack(alignment: .leading, spacing: 4) {
                        Stepper("\(editingMinutes) min", value: minutes, in: Workout.cardioRange)
                            .font(.subheadline.monospacedDigit())
                        Slider(value: Binding(get: { Double(minutes.wrappedValue) }, set: { minutes.wrappedValue = Int($0) }),
                               in: Double(Workout.cardioRange.lowerBound)...Double(Workout.cardioRange.upperBound), step: 1)
                            .accessibilityLabel("Cardio minutes")
                        Button(logged == nil ? "Log cardio" : "Save cardio") {
                            save(editingMinutes)
                            self.editingMinutes = nil
                        }
                        .modifier(TrainingButton())
                    }
                    .padding(9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TrainingStyle.fill, in: RoundedRectangle(cornerRadius: 10))
                    .padding([.horizontal, .bottom], 8)
                }
            }
            .modifier(TrainingPanel())
        }
    }
}
