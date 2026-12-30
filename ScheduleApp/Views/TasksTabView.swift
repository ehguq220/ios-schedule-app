import SwiftUI

struct TasksTabView: View {
    @EnvironmentObject private var store: PlannerStore

    @State private var collapsedPriorities: Set<TaskPriority> = []
    @State private var addingPriority: TaskPriority? = nil
    @State private var editingTask: TodoTask? = nil
    @State private var showTemplatesSheet = false
    @State private var showRemainingMenu = false
    @State private var showAddListSheet = false

    private var visibleSuggestions: [SuggestedTask] {
        let pool = SuggestedTask.pool
        return (0..<3).map { i in
            pool[(store.suggestionOffset + i) % pool.count]
        }
    }

    var body: some View {
        ZStack {
            PurpleTheme.screenBackground

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    topHeaderBar
                        .padding(.bottom, 22)

                    ForEach(TaskPriority.allCases) { priority in
                        prioritySection(priority)
                            .padding(.bottom, 20)
                    }

                    suggestedTasksSection
                        .padding(.top, 10)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 104)
            }
        }
        .sheet(item: $addingPriority) { prio in
            AddEditTaskSheet(task: nil, defaultPriority: prio)
                .environmentObject(store)
        }
        .sheet(item: $editingTask) { task in
            AddEditTaskSheet(task: task, defaultPriority: task.priority)
                .environmentObject(store)
        }
        .sheet(isPresented: $showTemplatesSheet) {
            TemplatesSheet()
                .environmentObject(store)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showRemainingMenu) {
            RemainingTasksSheet(prioritizeTasks: true)
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAddListSheet) {
            AddListSheet()
                .environmentObject(store)
                .presentationDetents([.height(220)])
                .presentationDragIndicator(.visible)
        }
    }

    // List switcher (no '홈' button!) + top-right templates & [••• | +] pill
    private var topHeaderBar: some View {
        HStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(store.lists) { list in
                        let active = list.id == store.activeListId
                        Button {
                            store.activeListId = list.id
                            store.save()
                        } label: {
                            Text(list.name)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(active ? .white : PurpleTheme.textTertiary)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        showAddListSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color(hex: "#E5DAFF"))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.22)))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                Button {
                    showTemplatesSheet = true
                } label: {
                    Image(systemName: "rectangle.stack.badge.plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Color(hex: "#E4D7FF"))
                        .frame(width: 40, height: 40)
                        .glassPill()
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Button {
                        showRemainingMenu = true
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color(hex: "#E4D7FF"))
                            .frame(width: 34, height: 32)
                    }
                    .buttonStyle(.plain)

                    Button {
                        addingPriority = .high
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 32)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 4)
                .frame(height: 40)
                .glassPill()
            }
        }
    }

    private func prioritySection(_ priority: TaskPriority) -> some View {
        let items = store.tasks(in: priority)
        let isCollapsed = collapsedPriorities.contains(priority)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if isCollapsed {
                            collapsedPriorities.remove(priority)
                        } else {
                            collapsedPriorities.insert(priority)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if !priority.prefixSymbol.isEmpty {
                            Text(priority.prefixSymbol)
                                .font(.system(size: 10))
                        }
                        Text(items.isEmpty ? priority.label : "\(priority.label) (\(items.count))")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .rotationEffect(.degrees(isCollapsed ? -90 : 0))
                    }
                    .foregroundColor(priority.pillTextColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(priority.pillColor))
                }
                .buttonStyle(.plain)

                Spacer()

                if !items.isEmpty {
                    Button {
                        addingPriority = priority
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Color(hex: "#DFD2FF"))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !isCollapsed {
                if items.isEmpty {
                    Button {
                        addingPriority = priority
                    } label: {
                        HStack {
                            Text(priority.placeholder)
                                .font(.system(size: 14))
                                .foregroundColor(PurpleTheme.textTertiary)
                            Spacer()
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color(hex: "#DFD2FF"))
                                .frame(width: 24, height: 24)
                                .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.22)))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color(hex: "#9270F5").opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(PurpleTheme.dashedBorder, style: StrokeStyle(lineWidth: 1.4, dash: [6, 5]))
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(spacing: 10) {
                        ForEach(items) { task in
                            taskCard(task)
                        }
                    }
                }
            }
        }
    }

    private func taskCard(_ task: TodoTask) -> some View {
        HStack(spacing: 12) {
            Text(task.emoji)
                .font(.system(size: 19))
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color(hex: task.bgHex)))

            Button {
                editingTask = task
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(.system(size: 15, weight: .semibold))
                        .strikethrough(task.isCompleted, color: PurpleTheme.textTertiary)
                        .foregroundColor(task.isCompleted ? PurpleTheme.textTertiary : .white)
                        .lineLimit(1)

                    HStack(spacing: 5) {
                        Text("\(task.durationMinutes)분")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        if task.reminder != .none {
                            Text("· 🍎 \(task.reminder.label)")
                                .font(.system(size: 11.5))
                                .foregroundColor(PurpleTheme.accentBright)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button {
                store.launchFocus(title: task.title, emoji: task.emoji, duration: task.durationMinutes)
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Color(hex: "#D8C7FF"))
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.18)))
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                    store.toggleTaskCompleted(task)
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(task.isCompleted ? PurpleTheme.accent : Color.clear)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Circle()
                                .stroke(task.isCompleted ? PurpleTheme.accent : Color(hex: "#D8C7FF").opacity(0.55), lineWidth: 1.8)
                        )
                    if task.isCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Color(hex: "#150D29"))
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .purpleCard(cornerRadius: 20)
    }

    private var suggestedTasksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text("제안된 작업")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                        Text("✦")
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "#B798FF"))
                    }
                    Text("당신의 목록을 기준으로")
                        .font(.system(size: 12.5))
                        .foregroundColor(PurpleTheme.textSecondary)
                }
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        store.rotateSuggestions()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(hex: "#DDD0FF"))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(PurpleTheme.accentMuted.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 10) {
                ForEach(visibleSuggestions) { s in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            store.acceptSuggestion(s)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text(s.emoji)
                                .font(.system(size: 17))
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color(hex: s.bgHex)))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Text("\(s.priority.label) · \(s.durationMinutes)분")
                                    .font(.system(size: 12))
                                    .foregroundColor(PurpleTheme.textTertiary)
                            }

                            Spacer()

                            Text("+ 추가")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color(hex: "#D4C2FF"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(PurpleTheme.accentMuted.opacity(0.2))
                                        .overlay(
                                            Capsule().stroke(PurpleTheme.accentBright.opacity(0.2), lineWidth: 1)
                                        )
                                )
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .purpleCard(cornerRadius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
