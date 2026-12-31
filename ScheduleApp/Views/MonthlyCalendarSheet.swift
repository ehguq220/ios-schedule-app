import SwiftUI

enum MonthlyCalendarMode {
    case browse
    case move(title: String, subtitle: String)
}

struct MonthlyCalendarSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    let mode: MonthlyCalendarMode
    let initialDate: Date
    let onSelectDate: (Date) -> Void

    @State private var displayedMonth: Date

    private let calendar = Calendar.current
    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    init(mode: MonthlyCalendarMode, initialDate: Date, onSelectDate: @escaping (Date) -> Void) {
        self.mode = mode
        self.initialDate = initialDate
        self.onSelectDate = onSelectDate
        let comps = Calendar.current.dateComponents([.year, .month], from: initialDate)
        let start = Calendar.current.date(from: comps) ?? initialDate
        _displayedMonth = State(initialValue: start)
    }

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 16) {
                    if case let .move(title, subtitle) = mode {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("📅 \(title)")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundColor(Color(hex: "#E6DAFF"))
                                    .lineLimit(1)
                                Text(subtitle)
                                    .font(.system(size: 11.5))
                                    .foregroundColor(PurpleTheme.textSecondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Button("취소") {
                                dismiss()
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(PurpleTheme.accentMuted.opacity(0.18))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(PurpleTheme.accentBright.opacity(0.28), lineWidth: 1)
                                )
                        )
                    }

                    // Month Header
                    HStack {
                        Text(DateKeyHelper.yearMonthTitle(for: displayedMonth))
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)

                        Spacer()

                        HStack(spacing: 8) {
                            Button("오늘") {
                                onSelectDate(Date())
                                dismiss()
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color(hex: "#E8DCFF"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(PurpleTheme.accentMuted.opacity(0.22)))
                            .buttonStyle(.plain)

                            Button {
                                shiftMonth(by: -1)
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.18)))
                            }
                            .buttonStyle(.plain)

                            Button {
                                shiftMonth(by: 1)
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.18)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Weekday headers
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(0..<7, id: \.self) { idx in
                            Text(weekdays[idx])
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(idx == 0 ? Color(hex: "#FDA4AF") : (idx == 6 ? Color(hex: "#C4B5FD") : PurpleTheme.textTertiary))
                        }
                    }

                    // Calendar cells
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(Array(monthGridDays().enumerated()), id: \.offset) { _, dateOpt in
                            if let day = dateOpt {
                                dayCell(day)
                            } else {
                                Color.clear.frame(height: 44)
                            }
                        }
                    }

                    Divider()
                        .background(PurpleTheme.accentBright.opacity(0.15))

                    HStack(spacing: 18) {
                        legendDot(color: TimeSlot.morning.dotColor, label: "아침")
                        legendDot(color: TimeSlot.afternoon.dotColor, label: "낮")
                        legendDot(color: TimeSlot.evening.dotColor, label: "저녁")
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.top, 26)
                .padding(.bottom, 24)
            }
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: store.selectedDate)
        let isToday = calendar.isDateInToday(day)
        let items = store.routines(for: day)
        let hasMorning = items.contains { $0.slot == .morning }
        let hasAfternoon = items.contains { $0.slot == .afternoon }
        let hasEvening = items.contains { $0.slot == .evening }

        return Button {
            onSelectDate(day)
            dismiss()
        } label: {
            VStack(spacing: 4) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.system(size: 14, weight: isSelected ? .bold : (isToday ? .semibold : .regular)))
                    .monospacedDigit()
                    .foregroundColor(isSelected ? Color(hex: "#150D29") : .white)

                HStack(spacing: 2.5) {
                    if hasMorning {
                        Circle().fill(isSelected ? Color(hex: "#150D29") : TimeSlot.morning.dotColor).frame(width: 4.5, height: 4.5)
                    }
                    if hasAfternoon {
                        Circle().fill(isSelected ? Color(hex: "#150D29") : TimeSlot.afternoon.dotColor).frame(width: 4.5, height: 4.5)
                    }
                    if hasEvening {
                        Circle().fill(isSelected ? Color(hex: "#150D29") : TimeSlot.evening.dotColor).frame(width: 4.5, height: 4.5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? PurpleTheme.accent : (isToday ? PurpleTheme.accentMuted.opacity(0.22) : Color.clear))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isToday && !isSelected ? PurpleTheme.accentBright.opacity(0.35) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 11.5))
                .foregroundColor(PurpleTheme.textSecondary)
        }
    }

    private func shiftMonth(by delta: Int) {
        if let next = calendar.date(byAdding: .month, value: delta, to: displayedMonth) {
            displayedMonth = next
        }
    }

    private func monthGridDays() -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: displayedMonth),
              let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth)) else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: firstOfMonth) - 1 // 0..6
        var result: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in range {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                result.append(d)
            }
        }
        return result
    }
}
