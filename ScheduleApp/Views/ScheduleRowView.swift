import SwiftUI

struct ScheduleRowView: View {
    let item: ScheduleItem
    let onToggleComplete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggleComplete) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(item.isCompleted ? .green : item.category.color)
            }
            .buttonStyle(.plain)

            RoundedRectangle(cornerRadius: 2)
                .fill(item.category.color)
                .frame(width: 4, height: 38)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.body.weight(.medium))
                    .strikethrough(item.isCompleted, color: .secondary)
                    .foregroundColor(item.isCompleted ? .secondary : .primary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(timeText)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("·")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Label(item.category.displayName, systemImage: item.category.iconName)
                        .font(.caption)
                        .foregroundColor(item.category.color)

                    if item.reminderMinutesBefore != nil && !item.isCompleted {
                        Image(systemName: "bell.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .opacity(item.isCompleted ? 0.65 : 1.0)
    }

    private var timeText: String {
        if item.isAllDay {
            return "하루 종일"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "a h:mm"
        return "\(formatter.string(from: item.startDate)) - \(formatter.string(from: item.endDate))"
    }
}
