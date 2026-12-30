import Combine
import Foundation
import SwiftUI

@MainActor
final class PlannerStore: ObservableObject {
    // Navigation & Dates
    @Published var activeTab: AppTab = .schedule
    @Published var selectedDate: Date = Date()

    // Profile & Settings
    @Published var profileName: String = "ehguq Calendar"
    @Published var soundEffectsEnabled: Bool = true
    @Published var appleReminders: AppleRemindersConfig = AppleRemindersConfig()
    @Published var availableAppleLists: [String] = ["ehguq Calendar", "미리 알림", "개인", "업무"]
    @Published var isSyncingReminders: Bool = false

    // Lists & Tasks (NO '홈' button!)
    @Published var lists: [TaskList] = [TaskList(id: "todo", name: "할 일")]
    @Published var activeListId: String = "todo"
    @Published var showCompletedTasks: Bool = true
    @Published var suggestionOffset: Int = 0
    @Published var tasks: [TodoTask] = []

    // Daily Routines & Schedules
    @Published var routines: [RoutineItem] = []

    // Focus Timer State
    @Published var focusMinutes: Int = 15
    @Published var focusRemainingSeconds: Int = 15 * 60
    @Published var isFocusRunning: Bool = false
    @Published var focusLinkedTitle: String = ""
    @Published var focusLinkedEmoji: String = ""
    @Published var isFocusModeOn: Bool = false
    @Published var ambientSound: AmbientSoundType = .off
    @Published var ambientVolume: Double = 0.45
    @Published var totalFocusedMinutes: Int = 0
    @Published var completedFocusSessions: Int = 0

    // Toast feedback
    @Published var toast: ToastMessage? = nil

    private var focusTimerCancellable: AnyCancellable?
    private var focusEndDate: Date?
    private var toastWorkItem: DispatchWorkItem?

    private let storageKey = "com.ehguq220.ehguqcalendar.state.v2"

    private struct PersistedPayload: Codable {
        var profileName: String
        var soundEffectsEnabled: Bool
        var appleReminders: AppleRemindersConfig
        var lists: [TaskList]
        var activeListId: String
        var showCompletedTasks: Bool
        var suggestionOffset: Int
        var tasks: [TodoTask]
        var routines: [RoutineItem]
        var focusMinutes: Int
        var totalFocusedMinutes: Int
        var completedFocusSessions: Int
    }

    init() {
        load()
        refreshAppleReminderLists()
        AppleRemindersService.shared.rescheduleLocalNotifications(
            for: routines,
            enabled: appleReminders.enabled
        )
    }

    var selectedDateKey: String {
        DateKeyHelper.key(from: selectedDate)
    }

    // MARK: - Queries & Counts

    func routines(for date: Date) -> [RoutineItem] {
        let key = DateKeyHelper.key(from: date)
        let dow = Calendar.current.component(.weekday, from: date) // 1=Sun .. 7=Sat
        return routines.filter { item in
            if item.skippedDateKeys.contains(key) { return false }
            switch item.repeatRule {
            case .daily: return true
            case .weekdays: return (2...6).contains(dow)
            case .weekends: return dow == 1 || dow == 7
            case .none: return item.dateKey == key
            }
        }
    }

    func routines(for date: Date, in slot: TimeSlot) -> [RoutineItem] {
        routines(for: date)
            .filter { $0.slot == slot }
            .sorted { lhs, rhs in
                let lt = lhs.timeString.isEmpty ? "99:99" : lhs.timeString
                let rt = rhs.timeString.isEmpty ? "99:99" : rhs.timeString
                return lt < rt
            }
    }

    func isRoutineCompleted(_ item: RoutineItem, on date: Date) -> Bool {
        item.completedDateKeys.contains(DateKeyHelper.key(from: date))
    }

    func tasks(in priority: TaskPriority) -> [TodoTask] {
        tasks.filter {
            $0.listId == activeListId &&
            $0.priority == priority &&
            (showCompletedTasks || !$0.isCompleted)
        }
    }

    func remainingEntries(prioritizeTasks: Bool) -> [RemainingEntry] {
        let remRoutines = routines(for: selectedDate)
            .filter { !isRoutineCompleted($0, on: selectedDate) }
            .map { RemainingEntry.routine($0) }
        let remTasks = tasks
            .filter { !$0.isCompleted }
            .map { RemainingEntry.task($0) }
        return prioritizeTasks ? (remTasks + remRoutines) : (remRoutines + remTasks)
    }

    var todayRoutineTotalCount: Int {
        routines(for: selectedDate).count
    }

    var todayRoutineCompletedCount: Int {
        routines(for: selectedDate).filter { isRoutineCompleted($0, on: selectedDate) }.count
    }

    var todayRoutineRemainingCount: Int {
        max(0, todayRoutineTotalCount - todayRoutineCompletedCount)
    }

    var totalRemainingCount: Int {
        todayRoutineRemainingCount + tasks.filter { !$0.isCompleted }.count
    }

    var totalCompletedCount: Int {
        todayRoutineCompletedCount + tasks.filter { $0.isCompleted }.count
    }

    var todayCompletionPercent: Int {
        guard todayRoutineTotalCount > 0 else { return 0 }
        return Int(round(Double(todayRoutineCompletedCount) / Double(todayRoutineTotalCount) * 100.0))
    }

    var scheduledReminderRoutines: [RoutineItem] {
        routines
            .filter { $0.reminder != .none && !$0.timeString.isEmpty }
            .sorted { $0.timeString < $1.timeString }
    }

    // MARK: - Routine Mutations

    func addRoutine(_ item: RoutineItem) {
        routines.append(item)
        saveAndReschedule()
    }

    func updateRoutine(_ item: RoutineItem) {
        guard let idx = routines.firstIndex(where: { $0.id == item.id }) else { return }
        routines[idx] = item
        saveAndReschedule()
    }

    func deleteRoutine(_ item: RoutineItem) {
        routines.removeAll { $0.id == item.id }
        saveAndReschedule()
    }

    func toggleRoutineCompleted(_ item: RoutineItem, on date: Date) {
        guard let idx = routines.firstIndex(where: { $0.id == item.id }) else { return }
        let key = DateKeyHelper.key(from: date)
        if let existing = routines[idx].completedDateKeys.firstIndex(of: key) {
            routines[idx].completedDateKeys.remove(at: existing)
        } else {
            routines[idx].completedDateKeys.append(key)
            FocusAudioService.shared.playChime(enabled: soundEffectsEnabled)
        }
        save()
    }

    // MARK: - Task Mutations

    func addTask(_ task: TodoTask) {
        tasks.append(task)
        save()
    }

    func updateTask(_ task: TodoTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx] = task
        save()
    }

    func deleteTask(_ task: TodoTask) {
        tasks.removeAll { $0.id == task.id }
        save()
    }

    func toggleTaskCompleted(_ task: TodoTask) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isCompleted.toggle()
        if tasks[idx].isCompleted {
            FocusAudioService.shared.playChime(enabled: soundEffectsEnabled)
        }
        save()
    }

    func addList(named rawName: String) {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let newList = TaskList(id: UUID().uuidString, name: name)
        lists.append(newList)
        activeListId = newList.id
        save()
    }

    func acceptSuggestion(_ suggestion: SuggestedTask) {
        let task = TodoTask(
            listId: activeListId,
            title: suggestion.title,
            emoji: suggestion.emoji,
            bgHex: suggestion.bgHex,
            priority: suggestion.priority,
            durationMinutes: suggestion.durationMinutes,
            reminder: .none
        )
        tasks.append(task)
        suggestionOffset = (suggestionOffset + 1) % SuggestedTask.pool.count
        save()
    }

    func rotateSuggestions() {
        suggestionOffset = (suggestionOffset + 3) % SuggestedTask.pool.count
        save()
    }

    func applyTemplate(_ template: RoutineTemplate) {
        for item in template.items {
            routines.append(
                RoutineItem(
                    title: item.title,
                    emoji: item.emoji,
                    bgHex: item.bgHex,
                    slot: item.slot,
                    durationMinutes: item.duration,
                    repeatRule: item.repeatRule,
                    dateKey: selectedDateKey,
                    timeString: item.time,
                    reminder: item.reminder
                )
            )
        }
        saveAndReschedule()
        activeTab = .schedule
        showToast(title: "'\(template.name)' 적용 완료", body: "\(template.items.count)개 루틴이 일정에 추가되었어요.", emoji: "✨")
    }

    // MARK: - Move Remaining Items (내일로 미루기 / 다른 날로 옮기기)

    @discardableResult
    func moveEntry(_ entry: RemainingEntry, from sourceDate: Date, to targetDate: Date) -> Bool {
        let fromKey = DateKeyHelper.key(from: sourceDate)
        let targetKey = DateKeyHelper.key(from: targetDate)
        let fromDay = Calendar.current.component(.day, from: sourceDate)

        switch entry {
        case .routine(let routine):
            if fromKey == targetKey { return false }
            guard let idx = routines.firstIndex(where: { $0.id == routine.id }) else { return false }

            if routines[idx].repeatRule == .none {
                routines[idx].dateKey = targetKey
                routines[idx].movedTag = "\(fromDay)일에서 이동"
            } else {
                if !routines[idx].skippedDateKeys.contains(fromKey) {
                    routines[idx].skippedDateKeys.append(fromKey)
                }
                let copy = RoutineItem(
                    title: routine.title,
                    emoji: routine.emoji,
                    bgHex: routine.bgHex,
                    slot: routine.slot,
                    durationMinutes: routine.durationMinutes,
                    repeatRule: .none,
                    dateKey: targetKey,
                    timeString: routine.timeString,
                    reminder: routine.reminder,
                    movedTag: "\(fromDay)일에서 미룸"
                )
                routines.append(copy)
            }
            saveAndReschedule()
            return true

        case .task(let task):
            let newRoutine = RoutineItem(
                title: task.title,
                emoji: task.emoji,
                bgHex: task.bgHex,
                slot: .anytime,
                durationMinutes: task.durationMinutes,
                repeatRule: .none,
                dateKey: targetKey,
                timeString: "",
                reminder: task.reminder,
                movedTag: "할 일에서 옮김"
            )
            routines.append(newRoutine)
            tasks.removeAll { $0.id == task.id }
            saveAndReschedule()
            return true
        }
    }

    func moveAllEntries(_ entries: [RemainingEntry], from sourceDate: Date, to targetDate: Date) -> Int {
        var moved = 0
        for entry in entries {
            if moveEntry(entry, from: sourceDate, to: targetDate) {
                moved += 1
            }
        }
        return moved
    }

    // MARK: - Focus Timer

    func setFocusMinutes(_ minutes: Int) {
        guard !isFocusRunning else { return }
        let clamped = max(1, min(60, minutes))
        focusMinutes = clamped
        focusRemainingSeconds = clamped * 60
        save()
    }

    func launchFocus(title: String, emoji: String, duration: Int) {
        pauseFocus()
        let clamped = max(1, min(60, duration))
        focusMinutes = clamped
        focusRemainingSeconds = clamped * 60
        focusLinkedTitle = title
        focusLinkedEmoji = emoji
        activeTab = .focus
        save()
    }

    func startFocus() {
        if focusRemainingSeconds <= 0 {
            focusRemainingSeconds = focusMinutes * 60
        }
        isFocusRunning = true
        focusEndDate = Date().addingTimeInterval(TimeInterval(focusRemainingSeconds))
        AppleRemindersService.shared.scheduleFocusCompleteNotification(
            seconds: focusRemainingSeconds,
            linkedTitle: focusLinkedTitle
        )

        focusTimerCancellable?.cancel()
        focusTimerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tickFocus()
            }
    }

    func pauseFocus() {
        isFocusRunning = false
        focusTimerCancellable?.cancel()
        focusTimerCancellable = nil
        focusEndDate = nil
        AppleRemindersService.shared.cancelFocusCompleteNotification()
    }

    func resetFocus() {
        pauseFocus()
        focusRemainingSeconds = focusMinutes * 60
    }

    func completeFocusSession() {
        pauseFocus()
        totalFocusedMinutes += focusMinutes
        completedFocusSessions += 1
        focusRemainingSeconds = focusMinutes * 60
        save()

        FocusAudioService.shared.playChime(enabled: soundEffectsEnabled, isAlarm: true)
        let title = focusLinkedTitle.isEmpty ? "포커스 세션 완료!" : "'\(focusLinkedTitle)' 집중 완료!"
        showToast(title: title, body: "\(focusMinutes)분 집중을 멋지게 마쳤어요 💜", emoji: focusLinkedEmoji.isEmpty ? "🎉" : focusLinkedEmoji)
    }

    private func tickFocus() {
        guard isFocusRunning else { return }
        if let end = focusEndDate {
            let remaining = Int(ceil(end.timeIntervalSinceNow))
            if remaining <= 0 {
                focusRemainingSeconds = 0
                completeFocusSession()
            } else {
                focusRemainingSeconds = remaining
            }
        }
    }

    func setAmbientSound(_ type: AmbientSoundType) {
        ambientSound = type
        FocusAudioService.shared.setAmbient(type, volume: Float(ambientVolume))
    }

    func setAmbientVolume(_ vol: Double) {
        ambientVolume = vol
        FocusAudioService.shared.updateVolume(Float(vol))
    }

    // MARK: - Profile & Apple Reminders

    func updateProfileName(_ rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        profileName = trimmed
        save()
        showToast(title: "프로필 이름이 변경되었어요", body: "이제 '\(profileName)'으로 표시됩니다.", emoji: "💜")
    }

    func refreshAppleReminderLists() {
        availableAppleLists = AppleRemindersService.shared.availableListNames()
        if !availableAppleLists.contains(appleReminders.listName) {
            availableAppleLists.insert(appleReminders.listName, at: 0)
        }
    }

    func syncWithAppleReminders() async {
        isSyncingReminders = true
        let result = await AppleRemindersService.shared.syncToAppleReminders(
            routines: routines,
            tasks: tasks,
            listName: appleReminders.listName
        )
        isSyncingReminders = false
        refreshAppleReminderLists()

        if let err = result.errorText {
            showToast(title: "Apple 미리 알림 권한 필요", body: err, emoji: "🍎")
        } else {
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            appleReminders.lastSyncedLabel = "오늘 \(fmt.string(from: Date()))"
            appleReminders.enabled = true
            saveAndReschedule()
            let detail = result.syncedCount > 0
                ? "'\(appleReminders.listName)' 목록에 \(result.syncedCount)개 항목을 동기화했어요."
                : "'\(appleReminders.listName)' 목록이 이미 최신 상태예요."
            showToast(title: "Apple 미리 알림 동기화 완료", body: detail, emoji: "🍎")
        }
    }

    func toggleAppleRemindersEnabled() {
        appleReminders.enabled.toggle()
        saveAndReschedule()
    }

    func resetToDemoData() {
        pauseFocus()
        setAmbientSound(.off)
        UserDefaults.standard.removeObject(forKey: storageKey)
        profileName = "ehguq Calendar"
        soundEffectsEnabled = true
        appleReminders = AppleRemindersConfig()
        lists = [TaskList(id: "todo", name: "할 일")]
        activeListId = "todo"
        showCompletedTasks = true
        suggestionOffset = 0
        tasks = []
        focusMinutes = 15
        focusRemainingSeconds = 15 * 60
        focusLinkedTitle = ""
        focusLinkedEmoji = ""
        totalFocusedMinutes = 0
        completedFocusSessions = 0
        seedDefaultRoutines()
        saveAndReschedule()
        showToast(title: "초기 데이터로 복원했어요", body: "ehguq Calendar 기본 구성이 적용되었습니다.", emoji: "💜")
    }

    func showToast(title: String, body: String, emoji: String = "✨") {
        toastWorkItem?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            toast = ToastMessage(title: title, body: body, emoji: emoji)
        }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeOut(duration: 0.25)) {
                self?.toast = nil
            }
        }
        toastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.6, execute: work)
    }

    // MARK: - Persistence

    func save() {
        let payload = PersistedPayload(
            profileName: profileName,
            soundEffectsEnabled: soundEffectsEnabled,
            appleReminders: appleReminders,
            lists: lists,
            activeListId: activeListId,
            showCompletedTasks: showCompletedTasks,
            suggestionOffset: suggestionOffset,
            tasks: tasks,
            routines: routines,
            focusMinutes: focusMinutes,
            totalFocusedMinutes: totalFocusedMinutes,
            completedFocusSessions: completedFocusSessions
        )
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func saveAndReschedule() {
        save()
        AppleRemindersService.shared.rescheduleLocalNotifications(
            for: routines,
            enabled: appleReminders.enabled
        )
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(PersistedPayload.self, from: data) {
            profileName = decoded.profileName
            soundEffectsEnabled = decoded.soundEffectsEnabled
            appleReminders = decoded.appleReminders
            lists = decoded.lists.isEmpty ? [TaskList(id: "todo", name: "할 일")] : decoded.lists
            activeListId = lists.contains(where: { $0.id == decoded.activeListId }) ? decoded.activeListId : lists[0].id
            showCompletedTasks = decoded.showCompletedTasks
            suggestionOffset = decoded.suggestionOffset
            tasks = decoded.tasks
            routines = decoded.routines
            focusMinutes = max(1, min(60, decoded.focusMinutes))
            focusRemainingSeconds = focusMinutes * 60
            totalFocusedMinutes = decoded.totalFocusedMinutes
            completedFocusSessions = decoded.completedFocusSessions
        } else {
            seedDefaultRoutines()
            save()
        }
    }

    private func seedDefaultRoutines() {
        let todayKey = DateKeyHelper.key(from: Date())
        routines = [
            RoutineItem(
                title: "약 복용하기",
                emoji: "💊",
                bgHex: "#F4F2D3",
                slot: .morning,
                durationMinutes: 5,
                repeatRule: .daily,
                dateKey: todayKey,
                timeString: "08:30",
                reminder: .tenMinutes
            ),
            RoutineItem(
                title: "업무 시작",
                emoji: "👨‍💻",
                bgHex: "#9CD1E7",
                slot: .afternoon,
                durationMinutes: 5,
                repeatRule: .daily,
                dateKey: todayKey,
                timeString: "13:00",
                reminder: .tenMinutes
            ),
            RoutineItem(
                title: "양치하기",
                emoji: "🪥",
                bgHex: "#E6F59C",
                slot: .evening,
                durationMinutes: 5,
                repeatRule: .daily,
                dateKey: todayKey,
                timeString: "22:30",
                reminder: .atTime
            )
        ]
    }
}
