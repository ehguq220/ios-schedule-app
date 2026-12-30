import SwiftUI

enum ScheduleCategory: String, CaseIterable, Codable, Identifiable {
    case work
    case personal
    case meeting
    case health
    case important

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .work: return "업무"
        case .personal: return "개인"
        case .meeting: return "약속"
        case .health: return "건강"
        case .important: return "중요"
        }
    }

    var iconName: String {
        switch self {
        case .work: return "briefcase.fill"
        case .personal: return "person.fill"
        case .meeting: return "calendar.badge.clock"
        case .health: return "heart.fill"
        case .important: return "star.fill"
        }
    }

    var color: Color {
        switch self {
        case .work: return .blue
        case .personal: return .green
        case .meeting: return .purple
        case .health: return .orange
        case .important: return .red
        }
    }
}

struct ScheduleItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool = false
    var isCompleted: Bool = false
    var category: ScheduleCategory = .personal
    var reminderMinutesBefore: Int? = nil
}
