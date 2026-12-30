import Foundation
import SwiftUI

enum AppTab: String, CaseIterable, Codable {
    case tasks
    case schedule
    case focus
    case insights
}

enum TaskPriority: String, CaseIterable, Codable, Identifiable {
    case high
    case medium
    case low
    case none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .high: return "높음"
        case .medium: return "보통"
        case .low: return "낮음"
        case .none: return "할 일"
        }
    }

    var prefixSymbol: String {
        switch self {
        case .high: return "▲"
        case .medium: return "●"
        case .low: return "▼"
        case .none: return ""
        }
    }

    var placeholder: String {
        switch self {
        case .high: return "집중이 필요해요"
        case .medium: return "급하지 않아요"
        case .low: return "서두르지 않아도 돼요"
        case .none: return "목록에 추가하세요"
        }
    }

    var pillColor: Color {
        switch self {
        case .high: return Color(hex: "#7C4166")
        case .medium: return Color(hex: "#64488A")
        case .low: return Color(hex: "#464572")
        case .none: return Color(hex: "#271E3E")
        }
    }

    var pillTextColor: Color {
        switch self {
        case .high: return Color(hex: "#FCEBF5")
        case .medium: return Color(hex: "#F2E8FF")
        case .low: return Color(hex: "#E7E7FF")
        case .none: return Color(hex: "#E8E0FF")
        }
    }
}

enum TimeSlot: String, CaseIterable, Codable, Identifiable {
    case anytime
    case morning
    case afternoon
    case evening

    var id: String { rawValue }

    var label: String {
        switch self {
        case .anytime: return "언제든지"
        case .morning: return "아침"
        case .afternoon: return "낮"
        case .evening: return "저녁"
        }
    }

    var emptyPlaceholder: String {
        switch self {
        case .anytime: return "오늘 중 언제든지 괜찮습니다"
        case .morning: return "아침 루틴을 추가해 보세요"
        case .afternoon: return "낮 시간 일정을 추가해 보세요"
        case .evening: return "저녁 루틴을 추가해 보세요"
        }
    }

    var systemIcon: String {
        switch self {
        case .anytime: return "clock"
        case .morning: return "sunrise"
        case .afternoon: return "sun.max"
        case .evening: return "moon.stars"
        }
    }

    var pillColor: Color {
        switch self {
        case .anytime: return Color(hex: "#2B2046")
        case .morning: return Color(hex: "#8A7B56")
        case .afternoon: return Color(hex: "#6A4485")
        case .evening: return Color(hex: "#3D326B")
        }
    }

    var dotColor: Color {
        switch self {
        case .anytime: return Color(hex: "#A78BFA")
        case .morning: return Color(hex: "#D5C58A")
        case .afternoon: return Color(hex: "#C59BFF")
        case .evening: return Color(hex: "#8C84F0")
        }
    }
}

enum RepeatRule: String, CaseIterable, Codable, Identifiable {
    case none
    case daily
    case weekdays
    case weekends

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "안 함"
        case .daily: return "매일 반복"
        case .weekdays: return "평일 (월~금)"
        case .weekends: return "주말 (토·일)"
        }
    }
}

enum ReminderOffset: String, CaseIterable, Codable, Identifiable {
    case none
    case atTime = "0"
    case tenMinutes = "10"
    case thirtyMinutes = "30"
    case oneHour = "60"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "알림 없음"
        case .atTime: return "정각"
        case .tenMinutes: return "10분 전"
        case .thirtyMinutes: return "30분 전"
        case .oneHour: return "1시간 전"
        }
    }

    var minutesBefore: Int? {
        switch self {
        case .none: return nil
        case .atTime: return 0
        case .tenMinutes: return 10
        case .thirtyMinutes: return 30
        case .oneHour: return 60
        }
    }
}

enum AmbientSoundType: String, CaseIterable, Codable, Identifiable {
    case off
    case rain
    case brown
    case pad

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "소리 끄기"
        case .rain: return "빗소리 (Rain)"
        case .brown: return "딥 브라운 노이즈"
        case .pad: return "명상 앰비언트 패드"
        }
    }

    var pillLabel: String {
        switch self {
        case .off: return "음악 감상"
        case .rain: return "빗소리 재생 중"
        case .brown: return "화이트 노이즈"
        case .pad: return "명상 사운드"
        }
    }

    var subtitle: String {
        switch self {
        case .off: return "조용한 환경에서 집중하기"
        case .rain: return "부드럽게 내리는 빗소리 노이즈"
        case .brown: return "주변 소음을 덮어주는 따뜻한 저음"
        case .pad: return "잔잔하게 숨 쉬는 신스 하모니"
        }
    }

    var emoji: String {
        switch self {
        case .off: return "🔇"
        case .rain: return "🌧️"
        case .brown: return "🌊"
        case .pad: return "✨"
        }
    }
}

struct TaskList: Identifiable, Codable, Equatable {
    var id: String
    var name: String
}

struct TodoTask: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var listId: String
    var title: String
    var emoji: String
    var bgHex: String
    var priority: TaskPriority
    var durationMinutes: Int
    var reminder: ReminderOffset
    var isCompleted: Bool = false
}

struct RoutineItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var emoji: String
    var bgHex: String
    var slot: TimeSlot
    var durationMinutes: Int
    var repeatRule: RepeatRule
    var dateKey: String
    var timeString: String // "HH:mm" or ""
    var reminder: ReminderOffset
    var movedTag: String? = nil
    var completedDateKeys: [String] = []
    var skippedDateKeys: [String] = []
}

struct AppleRemindersConfig: Codable, Equatable {
    var enabled: Bool = true
    var listName: String = "ehguq Calendar"
    var defaultAlert: ReminderOffset = .tenMinutes
    var twoWaySync: Bool = true
    var lastSyncedLabel: String = "동기화 전"
}

struct EmojiPreset: Identifiable, Hashable {
    var id: String { emoji }
    let emoji: String
    let bgHex: String

    static let presets: [EmojiPreset] = [
        EmojiPreset(emoji: "💊", bgHex: "#F4F2D3"),
        EmojiPreset(emoji: "👨‍💻", bgHex: "#9CD1E7"),
        EmojiPreset(emoji: "🪥", bgHex: "#E6F59C"),
        EmojiPreset(emoji: "☕", bgHex: "#F2DEC3"),
        EmojiPreset(emoji: "📚", bgHex: "#DDD0FF"),
        EmojiPreset(emoji: "🏃", bgHex: "#C6F0D8"),
        EmojiPreset(emoji: "🧘", bgHex: "#F7D2E0"),
        EmojiPreset(emoji: "🥗", bgHex: "#D5F0B5"),
        EmojiPreset(emoji: "💧", bgHex: "#C5E9FA"),
        EmojiPreset(emoji: "📝", bgHex: "#FFE6B8"),
        EmojiPreset(emoji: "🎵", bgHex: "#E4C9FF"),
        EmojiPreset(emoji: "🌙", bgHex: "#C7CCF8")
    ]
}

struct SuggestedTask: Identifiable {
    let id = UUID()
    let title: String
    let emoji: String
    let bgHex: String
    let priority: TaskPriority
    let durationMinutes: Int

    static let pool: [SuggestedTask] = [
        SuggestedTask(title: "물 한 잔 마시기", emoji: "💧", bgHex: "#C5E9FA", priority: .low, durationMinutes: 5),
        SuggestedTask(title: "책상 5분 정리하기", emoji: "📝", bgHex: "#FFE6B8", priority: .medium, durationMinutes: 5),
        SuggestedTask(title: "오늘 핵심 목표 3가지 적기", emoji: "🎯", bgHex: "#F7D2E0", priority: .high, durationMinutes: 10),
        SuggestedTask(title: "목·어깨 스트레칭", emoji: "🧘", bgHex: "#C6F0D8", priority: .low, durationMinutes: 5),
        SuggestedTask(title: "미뤄둔 메시지 답장하기", emoji: "💬", bgHex: "#DDD0FF", priority: .medium, durationMinutes: 10),
        SuggestedTask(title: "독서 15분 집중하기", emoji: "📚", bgHex: "#DDD0FF", priority: .medium, durationMinutes: 15),
        SuggestedTask(title: "내일 일정 미리 점검하기", emoji: "🌙", bgHex: "#C7CCF8", priority: .low, durationMinutes: 5),
        SuggestedTask(title: "가벼운 산책 20분", emoji: "🏃", bgHex: "#C6F0D8", priority: .medium, durationMinutes: 20)
    ]
}

struct RoutineTemplate: Identifiable {
    let id = UUID()
    let name: String
    let desc: String
    let items: [(title: String, emoji: String, bgHex: String, slot: TimeSlot, duration: Int, repeatRule: RepeatRule, time: String, reminder: ReminderOffset)]

    static let samples: [RoutineTemplate] = [
        RoutineTemplate(
            name: "아침 기상 루틴 세트",
            desc: "물 마시기 + 스트레칭",
            items: [
                ("물 한 잔 마시기", "💧", "#C5E9FA", .morning, 5, .daily, "07:30", .atTime),
                ("아침 스트레칭", "🧘", "#C6F0D8", .morning, 10, .daily, "07:40", .tenMinutes)
            ]
        ),
        RoutineTemplate(
            name: "딥워크 집중 세트",
            desc: "목표 정리 + 25분 집중 세션",
            items: [
                ("핵심 작업 1가지 정하기", "🎯", "#F7D2E0", .afternoon, 5, .none, "14:00", .tenMinutes),
                ("딥워크 세션", "👨‍💻", "#9CD1E7", .afternoon, 25, .none, "14:10", .atTime)
            ]
        ),
        RoutineTemplate(
            name: "취침 전 릴랙스",
            desc: "내일 준비 + 독서 15분",
            items: [
                ("내일 할 일 체크", "📝", "#FFE6B8", .evening, 5, .daily, "22:00", .tenMinutes),
                ("취침 전 독서", "📚", "#DDD0FF", .evening, 15, .daily, "22:15", .none)
            ]
        )
    ]
}

enum RemainingEntry: Identifiable {
    case routine(RoutineItem)
    case task(TodoTask)

    var id: String {
        switch self {
        case .routine(let r): return "r_\(r.id.uuidString)"
        case .task(let t): return "t_\(t.id.uuidString)"
        }
    }

    var title: String {
        switch self {
        case .routine(let r): return r.title
        case .task(let t): return t.title
        }
    }

    var emoji: String {
        switch self {
        case .routine(let r): return r.emoji
        case .task(let t): return t.emoji
        }
    }

    var bgHex: String {
        switch self {
        case .routine(let r): return r.bgHex
        case .task(let t): return t.bgHex
        }
    }

    var subtitle: String {
        switch self {
        case .routine(let r): return "\(r.slot.label) · \(r.durationMinutes)분"
        case .task(let t): return "할 일 목록 · \(t.durationMinutes)분"
        }
    }
}

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let body: String
    let emoji: String
}

enum DateKeyHelper {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(from date: Date) -> String {
        formatter.string(from: date)
    }

    static func date(from key: String) -> Date {
        formatter.date(from: key) ?? Date()
    }

    static func addDays(_ days: Int, to date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func dayAndWeekdayHeadline(for date: Date) -> String {
        let cal = Calendar.current
        let day = cal.component(.day, from: date)
        let weekdays = ["일요일", "월요일", "화요일", "수요일", "목요일", "금요일", "토요일"]
        let dow = cal.component(.weekday, from: date) - 1
        let weekday = (0..<7).contains(dow) ? weekdays[dow] : ""
        return "\(day)일 \(weekday)"
    }

    static func yearMonthTitle(for date: Date) -> String {
        let cal = Calendar.current
        let y = cal.component(.year, from: date)
        let m = cal.component(.month, from: date)
        return "\(y)년 \(m)월"
    }

    static func shortKoreanDate(for date: Date) -> String {
        let cal = Calendar.current
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        let shorts = ["일", "월", "화", "수", "목", "금", "토"]
        let dow = cal.component(.weekday, from: date) - 1
        let w = (0..<7).contains(dow) ? shorts[dow] : ""
        return "\(m)월 \(d)일 (\(w))"
    }

    static func shortWeekday(for date: Date) -> String {
        let shorts = ["일", "월", "화", "수", "목", "금", "토"]
        let dow = Calendar.current.component(.weekday, from: date) - 1
        return (0..<7).contains(dow) ? shorts[dow] : ""
    }

    static func weekDates(around date: Date) -> [Date] {
        let cal = Calendar.current
        let dow = cal.component(.weekday, from: date) - 1 // 0 = Sun
        guard let sunday = cal.date(byAdding: .day, value: -dow, to: cal.startOfDay(for: date)) else {
            return [date]
        }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: sunday) }
    }
}
