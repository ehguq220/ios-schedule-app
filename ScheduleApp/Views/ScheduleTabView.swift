import SwiftUI

struct ScheduleTabView: View {
    @EnvironmentObject private var store: PlannerStore

    @State private var collapsedSlots: Set<TimeSlot> = []
    @State private var showMonthCalendar = false
    @State private var showRemainingMenu = false
    @State private var editingRoutine: RoutineItem? = nil
    @State private var addingSlot: TimeSlot? = nil

    var body: some View {
        ZStack {
            PurpleTheme.screenBackground

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    topActionBar
                        .padding(.bottom, 12)

                    dateHeader
                        .padding(.bottom, 16)

                    weekStrip
                        .padding(.bottom, 24)

                    ForEach(TimeSlot.allCases) { slot in
                        slotSection(slot)
                            .padding(.bottom, 20)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 104)
            }
        }
        .sheet(isPresented: $showMonthCalendar) {
            MonthlyCalendarSheet(
                mode: .browse,
                initialDate: store.selectedDate,
                onSelectDate: { picked in
                    store.selectedDate = picked
                }
            )
            .environmentObject(store)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showRemainingMenu) {
            RemainingTasksSheet(prioritizeTasks: false)
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $addingSlot) { slot in
            AddEditRoutineSheet(routine: nil, defaultSlot: slot)
                .environmentObject(store)
        }
        .sheet(item: $editingRoutine) { routine in
            AddEditRoutineSheet(routine: routine, defaultSlot: routine.slot)
                .environmentObject(store)
        }
    }

    // Top-right action pill only (no left streak/orb badges!)
    private var topActionBar: some View {
        HStack {
            Spacer()
            HStack(spacing: 4) {
                Button {
                    showRemainingMenu = true
                } label: {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color(hex: "#E4D7FF"))
                            .frame(width: 36, height: 32)
                        if store.totalRemainingCount > 0 {
                            Circle()
                                .fill(Color(hex: "#C0A0FF"))
                                .frame(width: 7, height: 7)
                                .offset(x: -5, y: 4)
                        }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    addingSlot = .morning
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 32)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)
            .frame(height: 40)
            .glassPill()
        }
    }

    // Compact '30일 수요일' headline + '2026년 12월 ›' calendar button
    private var dateHeader: some View {
        HStack(alignment: .center) {
            HStack(spacing: 6) {
                Text(DateKeyHelper.dayAndWeekdayHeadline(for: store.selectedDate))
                    .font(.system(size: 23, weight: .bold))
                    .foregroundColor(.white)
                Text("✦")
                    .font(.system(size: 13))
                    .foregroundColor(Color(hex: "#B798FF"))
            }

            Spacer()

            Button {
                showMonthCalendar = true
            } label: {
                HStack(spacing: 4) {
                    Text(DateKeyHelper.yearMonthTitle(for: store.selectedDate))
                        .font(.system(size: 14, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(PurpleTheme.accentBright)
                }
                .foregroundColor(Color(hex: "#DDD0FF"))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(PurpleTheme.accentMuted.opacity(0.14))
                        .overlay(
                            Capsule()
                                .stroke(PurpleTheme.accentBright.opacity(0.18), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var weekStrip: some View {
        let week = DateKeyHelper.weekDates(around: store.selectedDate)
        return HStack(spacing: 5) {
            ForEach(week, id: \.self) { day in
                let isSelected = Calendar.current.isDate(day, inSameDayAs: store.selectedDate)
                let dayItems = store.routines(for: day)
                let doneCount = dayItems.filter { store.isRoutineCompleted($0, on: day) }.count
                let progress = dayItems.isEmpty ? 0.16 : max(0.18, CGFloat(doneCount) / CGFloat(dayItems.count))

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        store.selectedDate = day
                    }
                } label: {
                    VStack(spacing: 5) {
                        Text(DateKeyHelper.shortWeekday(for: day))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(isSelected ? Color(hex: "#E5D8FF") : PurpleTheme.textTertiary)

                        Text("\(Calendar.current.component(.day, from: day))")
                            .font(.system(size: 18, weight: isSelected ? .bold : .medium))
                            .monospacedDigit()
                            .foregroundColor(isSelected ? .white : PurpleTheme.textSecondary)

                        if isSelected {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(PurpleTheme.accentBright.opacity(0.25))
                                    Capsule()
                                        .fill(PurpleTheme.accentBright)
                                        .frame(width: geo.size.width * progress)
                                }
                            }
                            .frame(width: 24, height: 3)
                            .padding(.top, 2)
                        } else {
                            Circle()
                                .fill(dayItems.isEmpty ? Color.clear : PurpleTheme.accentMuted.opacity(0.7))
                                .frame(width: 4, height: 4)
                                .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        Group {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "#7E58E0").opacity(0.52), Color(hex: "#362466").opacity(0.78)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .stroke(Color(hex: "#C3A8FF").opacity(0.38), lineWidth: 1)
                                    )
                                    .shadow(color: Color(hex: "#663ED2").opacity(0.28), radius: 10, x: 0, y: 4)
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func slotSection(_ slot: TimeSlot) -> some View {
        let items = store.routines(for: store.selectedDate, in: slot)
        let isCollapsed = collapsedSlots.contains(slot)

        return VStack(alignment: .leading, spacing: 11) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if isCollapsed {
                            collapsedSlots.remove(slot)
                        } else {
                            collapsedSlots.insert(slot)
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: slot.systemIcon)
                            .font(.system(size: 13, weight: .semibold))
                        Text("\(slot.label) (\(items.count))")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .rotationEffect(.degrees(isCollapsed ? -90 : 0))
                    }
                    .foregroundColor(.white.opacity(0.95))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(slot.pillColor))
                }
                .buttonStyle(.plain)

                Spacer()

                if !items.isEmpty {
                    Button {
                        addingSlot = slot
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color(hex: "#E2D6FF"))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !isCollapsed {
                if items.isEmpty {
                    Button {
                        addingSlot = slot
                    } label: {
                        HStack {
                            Text(slot.emptyPlaceholder)
                                .font(.system(size: 14))
                                .foregroundColor(PurpleTheme.textTertiary)
                            Spacer()
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color(hex: "#E2D6FF"))
                                .frame(width: 24, height: 24)
                                .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.22)))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color(hex: "#9270F5").opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(PurpleTheme.dashedBorder, style: StrokeStyle(lineWidth: 1.4, dash: [6, 5]))
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(spacing: 10) {
                        ForEach(items) { item in
                            routineCard(item)
                        }
                    }
                }
            }
        }
    }

    private func routineCard(_ item: RoutineItem) -> some View {
        let isDone = store.isRoutineCompleted(item, on: store.selectedDate)

        return HStack(spacing: 13) {
            Button {
                editingRoutine = item
            } label: {
                Text(item.emoji)
                    .font(.system(size: 22))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color(hex: item.bgHex)))
                    .overlay(Circle().stroke(Color.white.opacity(0.14), lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                editingRoutine = item
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(item.title)
                            .font(.system(size: 15.5, weight: .semibold))
                            .strikethrough(isDone, color: PurpleTheme.textTertiary)
                            .foregroundColor(isDone ? PurpleTheme.textTertiary : .white)
                            .lineLimit(1)

                        if let tag = item.movedTag, !tag.isEmpty {
                            Text(tag)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(Color(hex: "#D8C7FF"))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(PurpleTheme.accentMuted.opacity(0.22)))
                        }
                    }

                    HStack(spacing: 5) {
                        if !item.timeString.isEmpty {
                            Text(item.timeString)
                                .font(.system(size: 12.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundColor(Color(hex: "#EAE2FF").opacity(0.9))
                            Text("·").foregroundColor(PurpleTheme.textTertiary)
                        }
                        Text("\(item.durationMinutes)분")
                            .font(.system(size: 12.5))
                            .foregroundColor(PurpleTheme.textSecondary)
                        if item.repeatRule != .none {
                            Text("·").foregroundColor(PurpleTheme.textTertiary)
                            Image(systemName: "arrow.2.squarepath")
                                .font(.system(size: 11))
                                .foregroundColor(PurpleTheme.textSecondary)
                        }
                        if item.reminder != .none {
                            Text("·").foregroundColor(PurpleTheme.textTertiary)
                            Text("🍎 \(item.reminder.label)")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(PurpleTheme.accentBright)
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                    store.toggleRoutineCompleted(item, on: store.selectedDate)
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(isDone ? PurpleTheme.accent : Color.clear)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle()
                                .stroke(isDone ? PurpleTheme.accent : Color(hex: "#E4D7FF").opacity(0.75), lineWidth: 1.8)
                        )
                    if isDone {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Color(hex: "#150D29"))
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 13)
        .purpleCard(cornerRadius: 24)
    }
}
