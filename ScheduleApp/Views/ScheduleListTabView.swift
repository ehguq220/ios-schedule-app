import SwiftUI

private enum ScheduleFilter: String, CaseIterable, Identifiable {
    case upcoming = "예정"
    case all = "전체"
    case completed = "완료"

    var id: String { rawValue }
}

struct ScheduleListTabView: View {
    @EnvironmentObject private var store: ScheduleStore

    @State private var filter: ScheduleFilter = .upcoming
    @State private var searchText = ""
    @State private var showingAddSheet = false
    @State private var editingItem: ScheduleItem?

    private let calendar = Calendar.current

    private var filteredItems: [ScheduleItem] {
        let startOfToday = calendar.startOfDay(for: Date())
        return store.items.filter { item in
            let matchesFilter: Bool
            switch filter {
            case .upcoming:
                matchesFilter = !item.isCompleted && item.startDate >= startOfToday
            case .all:
                matchesFilter = true
            case .completed:
                matchesFilter = item.isCompleted
            }

            let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return matchesFilter
            }
            let matchesQuery = item.title.localizedCaseInsensitiveContains(trimmed)
                || item.notes.localizedCaseInsensitiveContains(trimmed)
                || item.category.displayName.localizedCaseInsensitiveContains(trimmed)
            return matchesFilter && matchesQuery
        }
    }

    private var groupedSections: [(date: Date, items: [ScheduleItem])] {
        let grouped = Dictionary(grouping: filteredItems) { item in
            calendar.startOfDay(for: item.startDate)
        }
        return grouped
            .map { (date: $0.key, items: $0.value) }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("필터", selection: $filter) {
                    ForEach(ScheduleFilter.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                if groupedSections.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "tray")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.6))
                        Text("표시할 일정이 없습니다")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(groupedSections, id: \.date) { section in
                            Section(header: Text(sectionTitle(for: section.date))) {
                                ForEach(section.items) { item in
                                    ScheduleRowView(
                                        item: item,
                                        onToggleComplete: { store.toggleCompleted(item) }
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        editingItem = item
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.delete(item)
                                        } label: {
                                            Label("삭제", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("전체 일정")
            .searchable(text: $searchText, prompt: "제목, 메모, 카테고리 검색")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddEditScheduleView(initialDate: Date(), editingItem: nil)
            }
            .sheet(item: $editingItem) { item in
                AddEditScheduleView(initialDate: item.startDate, editingItem: item)
            }
        }
    }

    private func sectionTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월 d일 (E)"
        if calendar.isDateInToday(date) {
            return "오늘 · \(formatter.string(from: date))"
        }
        if calendar.isDateInTomorrow(date) {
            return "내일 · \(formatter.string(from: date))"
        }
        return formatter.string(from: date)
    }
}
