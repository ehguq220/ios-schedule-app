import Foundation
import UserNotifications

@MainActor
final class ScheduleStore: ObservableObject {
    @Published var items: [ScheduleItem] = []

    private let storageKey = "com.ehguq220.scheduleapp.items.v1"
    private let initializedKey = "com.ehguq220.scheduleapp.initialized.v1"
    private let calendar = Calendar.current

    init() {
        load()
        if !UserDefaults.standard.bool(forKey: initializedKey) {
            seedInitialItems()
            UserDefaults.standard.set(true, forKey: initializedKey)
            save()
        }
    }

    func add(_ item: ScheduleItem) {
        items.append(item)
        sortItems()
        save()
        scheduleNotification(for: item)
    }

    func update(_ item: ScheduleItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
        sortItems()
        save()
        cancelNotification(for: item.id)
        scheduleNotification(for: item)
    }

    func delete(_ item: ScheduleItem) {
        items.removeAll { $0.id == item.id }
        save()
        cancelNotification(for: item.id)
    }

    func toggleCompleted(_ item: ScheduleItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isCompleted.toggle()
        save()
        if items[index].isCompleted {
            cancelNotification(for: item.id)
        } else {
            scheduleNotification(for: items[index])
        }
    }

    func items(on date: Date) -> [ScheduleItem] {
        items
            .filter { calendar.isDate($0.startDate, inSameDayAs: date) }
            .sorted { lhs, rhs in
                if lhs.isAllDay != rhs.isAllDay {
                    return lhs.isAllDay && !rhs.isAllDay
                }
                return lhs.startDate < rhs.startDate
            }
    }

    func categories(on date: Date) -> [ScheduleCategory] {
        var seen = Set<ScheduleCategory>()
        var result: [ScheduleCategory] = []
        for item in items(on: date) {
            if !seen.contains(item.category) {
                seen.insert(item.category)
                result.append(item.category)
            }
            if result.count == 3 { break }
        }
        return result
    }

    func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private func scheduleNotification(for item: ScheduleItem) {
        guard let minutesBefore = item.reminderMinutesBefore, !item.isCompleted else { return }
        let triggerDate = item.startDate.addingTimeInterval(TimeInterval(-minutesBefore * 60))
        guard triggerDate > Date() else { return }

        requestNotificationPermissionIfNeeded()

        let content = UNMutableNotificationContent()
        content.title = item.title
        content.body = minutesBefore == 0 ? "일정 시작 시간입니다." : "\(minutesBefore)분 후 일정이 시작됩니다."
        content.sound = .default

        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: item.id.uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }

    private func cancelNotification(for id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    private func sortItems() {
        items.sort { $0.startDate < $1.startDate }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ScheduleItem].self, from: data) else {
            return
        }
        items = decoded
        sortItems()
    }

    private func seedInitialItems() {
        let now = Date()
        let startOfHour = calendar.date(
            bySettingHour: min(calendar.component(.hour, from: now) + 1, 22),
            minute: 0,
            second: 0,
            of: now
        ) ?? now

        items = [
            ScheduleItem(
                title: "일정관리 앱 설치 완료!",
                notes: "오른쪽 상단 + 버튼으로 새 일정을 추가해보세요.",
                startDate: startOfHour,
                endDate: startOfHour.addingTimeInterval(3600),
                isAllDay: false,
                isCompleted: false,
                category: .important,
                reminderMinutesBefore: nil
            ),
            ScheduleItem(
                title: "오늘 할 일 정리하기",
                notes: "완료된 일정은 왼쪽 동그라미를 눌러 체크할 수 있습니다.",
                startDate: calendar.startOfDay(for: now),
                endDate: calendar.startOfDay(for: now),
                isAllDay: true,
                isCompleted: false,
                category: .personal,
                reminderMinutesBefore: nil
            )
        ]
    }
}
