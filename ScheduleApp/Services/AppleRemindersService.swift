import EventKit
import Foundation
import UserNotifications

enum AppleRemindersAuthState {
    case authorized
    case denied
    case notDetermined

    var label: String {
        switch self {
        case .authorized: return "Apple 미리 알림 연결됨"
        case .denied: return "설정에서 권한 허용 필요"
        case .notDetermined: return "권한 연결 필요"
        }
    }
}

final class AppleRemindersService {
    static let shared = AppleRemindersService()

    private let eventStore = EKEventStore()
    private init() {}

    var authorizationState: AppleRemindersAuthState {
        let status = EKEventStore.authorizationStatus(for: .reminder)
        if #available(iOS 17.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized:
                return .authorized
            case .denied, .restricted:
                return .denied
            case .notDetermined:
                return .notDetermined
            @unknown default:
                return .notDetermined
            }
        } else {
            switch status {
            case .authorized:
                return .authorized
            case .denied, .restricted:
                return .denied
            case .notDetermined:
                return .notDetermined
            @unknown default:
                return .notDetermined
            }
        }
    }

    func requestAccess() async -> Bool {
        if #available(iOS 17.0, *) {
            do {
                return try await eventStore.requestFullAccessToReminders()
            } catch {
                return false
            }
        } else {
            return await withCheckedContinuation { continuation in
                eventStore.requestAccess(to: .reminder) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    func availableListNames() -> [String] {
        guard authorizationState == .authorized else {
            return ["ehguq Calendar", "미리 알림", "개인", "업무"]
        }
        let titles = eventStore.calendars(for: .reminder).map { $0.title }
        var unique = ["ehguq Calendar"]
        for t in titles where !unique.contains(t) {
            unique.append(t)
        }
        return unique
    }

    func syncToAppleReminders(routines: [RoutineItem], tasks: [TodoTask], listName: String) async -> (syncedCount: Int, errorText: String?) {
        var granted = (authorizationState == .authorized)
        if !granted {
            granted = await requestAccess()
        }
        guard granted else {
            return (0, "iOS 설정 > 개인정보 보호 > 미리 알림에서 권한을 허용해 주세요.")
        }

        let targetCalendar = findOrCreateReminderList(named: listName)
        guard let calendar = targetCalendar else {
            return (0, "Apple 미리 알림 목록을 찾을 수 없습니다.")
        }

        let existingReminders = await fetchReminders(in: calendar)
        let existingTitles = Set(existingReminders.compactMap { $0.title })

        var synced = 0
        let cal = Calendar.current

        for routine in routines {
            let fullTitle = "\(routine.emoji) \(routine.title)"
            if existingTitles.contains(fullTitle) { continue }

            let reminder = EKReminder(eventStore: eventStore)
            reminder.calendar = calendar
            reminder.title = fullTitle
            reminder.notes = "ehguq Calendar · \(routine.slot.label) · \(routine.durationMinutes)분"

            let baseDate = DateKeyHelper.date(from: routine.dateKey)
            var dueComponents = cal.dateComponents([.year, .month, .day], from: baseDate)
            if let hm = parseTime(routine.timeString) {
                dueComponents.hour = hm.hour
                dueComponents.minute = hm.minute
                if let minutesBefore = routine.reminder.minutesBefore,
                   let exactDate = cal.date(from: dueComponents) {
                    let alarmDate = exactDate.addingTimeInterval(TimeInterval(-minutesBefore * 60))
                    reminder.addAlarm(EKAlarm(absoluteDate: alarmDate))
                }
            }
            reminder.dueDateComponents = dueComponents

            do {
                try eventStore.save(reminder, commit: false)
                synced += 1
            } catch {
                continue
            }
        }

        for task in tasks where !task.isCompleted {
            let fullTitle = "\(task.emoji) \(task.title)"
            if existingTitles.contains(fullTitle) { continue }

            let reminder = EKReminder(eventStore: eventStore)
            reminder.calendar = calendar
            reminder.title = fullTitle
            reminder.notes = "ehguq Calendar · \(task.priority.label) · \(task.durationMinutes)분"
            reminder.priority = task.priority == .high ? 1 : (task.priority == .medium ? 5 : 9)

            do {
                try eventStore.save(reminder, commit: false)
                synced += 1
            } catch {
                continue
            }
        }

        do {
            try eventStore.commit()
            return (synced, nil)
        } catch {
            return (0, "동기화 중 오류가 발생했습니다.")
        }
    }

    private func findOrCreateReminderList(named name: String) -> EKCalendar? {
        if let existing = eventStore.calendars(for: .reminder).first(where: { $0.title == name }) {
            return existing
        }
        let newCal = EKCalendar(for: .reminder, eventStore: eventStore)
        newCal.title = name
        if let defaultSource = eventStore.defaultCalendarForNewReminders()?.source {
            newCal.source = defaultSource
        } else if let fallback = eventStore.sources.first(where: { $0.sourceType == .calDAV || $0.sourceType == .local }) {
            newCal.source = fallback
        } else {
            return eventStore.defaultCalendarForNewReminders()
        }
        do {
            try eventStore.saveCalendar(newCal, commit: true)
            return newCal
        } catch {
            return eventStore.defaultCalendarForNewReminders()
        }
    }

    private func fetchReminders(in calendar: EKCalendar) async -> [EKReminder] {
        let predicate = eventStore.predicateForReminders(in: [calendar])
        return await withCheckedContinuation { continuation in
            eventStore.fetchReminders(matching: predicate) { items in
                continuation.resume(returning: items ?? [])
            }
        }
    }

    // MARK: - Local Notifications (UNUserNotificationCenter)

    func requestLocalNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func rescheduleLocalNotifications(for routines: [RoutineItem], enabled: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard enabled else { return }

        requestLocalNotificationPermission()
        let cal = Calendar.current

        for routine in routines {
            guard let minutesBefore = routine.reminder.minutesBefore,
                  let hm = parseTime(routine.timeString) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(routine.emoji) \(routine.title)"
            content.body = minutesBefore == 0
                ? "\(routine.slot.label) 루틴을 시작할 시간이에요 (\(routine.durationMinutes)분)"
                : "\(minutesBefore)분 후 '\(routine.title)' 일정이 시작돼요"
            content.sound = .default

            if routine.repeatRule == .daily {
                var totalMins = hm.hour * 60 + hm.minute - minutesBefore
                if totalMins < 0 { totalMins += 1440 }
                var dc = DateComponents()
                dc.hour = totalMins / 60
                dc.minute = totalMins % 60
                let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
                let req = UNNotificationRequest(identifier: "routine_\(routine.id.uuidString)", content: content, trigger: trigger)
                center.add(req)
            } else {
                let baseDate = DateKeyHelper.date(from: routine.dateKey)
                var dc = cal.dateComponents([.year, .month, .day], from: baseDate)
                dc.hour = hm.hour
                dc.minute = hm.minute
                if let exact = cal.date(from: dc) {
                    let triggerDate = exact.addingTimeInterval(TimeInterval(-minutesBefore * 60))
                    if triggerDate > Date() {
                        let triggerDC = cal.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
                        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDC, repeats: false)
                        let req = UNNotificationRequest(identifier: "routine_\(routine.id.uuidString)", content: content, trigger: trigger)
                        center.add(req)
                    }
                }
            }
        }
    }

    func scheduleFocusCompleteNotification(seconds: Int, linkedTitle: String) {
        guard seconds > 0 else { return }
        requestLocalNotificationPermission()
        let content = UNMutableNotificationContent()
        content.title = linkedTitle.isEmpty ? "포커스 세션 완료!" : "'\(linkedTitle)' 집중 완료!"
        content.body = "설정한 포커스 시간이 끝났어요. 수고하셨습니다!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        let req = UNNotificationRequest(identifier: "focus_timer_complete", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    func cancelFocusCompleteNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["focus_timer_complete"])
    }

    private func parseTime(_ str: String) -> (hour: Int, minute: Int)? {
        let parts = str.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        return (h, m)
    }
}
