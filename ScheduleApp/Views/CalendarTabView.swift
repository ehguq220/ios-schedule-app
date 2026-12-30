import SwiftUI

struct CalendarTabView: View {
    @EnvironmentObject private var store: ScheduleStore

    @State private var displayedMonth: Date = Date()
    @State private var selectedDate: Date = Date()
    @State private var showingAddSheet = false
    @State private var editingItem: ScheduleItem?

    private let calendar = Calendar.current
    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    private var selectedDayItems: [ScheduleItem] {
        store.items(on: selectedDate)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                calendarCard
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                Divider()

                dayScheduleHeader
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                if selectedDayItems.isEmpty {
                    emptyDayView
                } else {
                    List {
                        ForEach(selectedDayItems) { item in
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
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    store.toggleCompleted(item)
                                } label: {
                                    Label(
                                        item.isCompleted ? "미완료" : "완료",
                                        systemImage: item.isCompleted ? "arrow.uturn.backward" : "checkmark"
                                    )
                                }
                                .tint(.green)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("일정관리")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("오늘") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            let today = Date()
                            displayedMonth = today
                            selectedDate = today
                        }
                    }
                }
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
                AddEditScheduleView(initialDate: selectedDate, editingItem: nil)
            }
            .sheet(item: $editingItem) { item in
                AddEditScheduleView(initialDate: item.startDate, editingItem: item)
            }
        }
    }

    private var calendarCard: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    changeMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .padding(8)
                }

                Spacer()

                Text(monthTitle(for: displayedMonth))
                    .font(.headline)

                Spacer()

                Button {
                    changeMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.headline)
                        .padding(8)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(weekdayColor(for: index))
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(daysInMonth().enumerated()), id: \.offset) { _, date in
                    if let date = date {
                        dayCell(for: date)
                    } else {
                        Color.clear
                            .frame(height: 42)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }

    private func dayCell(for date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let weekday = calendar.component(.weekday, from: date) - 1
        let categories = store.categories(on: date)

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedDate = date
            }
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.subheadline.weight(isSelected || isToday ? .bold : .regular))
                    .foregroundColor(isSelected ? .white : (isToday ? .accentColor : weekdayColor(for: weekday)))
                    .frame(width: 30, height: 30)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.accentColor : Color.clear)
                    )
                    .overlay(
                        Circle()
                            .stroke(isToday && !isSelected ? Color.accentColor : Color.clear, lineWidth: 1.5)
                    )

                HStack(spacing: 3) {
                    ForEach(categories) { category in
                        Circle()
                            .fill(category.color)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 42)
        }
        .buttonStyle(.plain)
    }

    private var dayScheduleHeader: some View {
        HStack {
            Text(selectedDateTitle(for: selectedDate))
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.secondary)

            Spacer()

            Text("\(selectedDayItems.count)개의 일정")
                .font(.caption.weight(.medium))
                .foregroundColor(.secondary)
        }
    }

    private var emptyDayView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.6))
            Text("등록된 일정이 없습니다")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button {
                showingAddSheet = true
            } label: {
                Text("이 날짜에 일정 추가")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func changeMonth(by value: Int) {
        guard let newMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            displayedMonth = newMonth
        }
    }

    private func daysInMonth() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }

        let firstDayOfMonth = monthInterval.start
        let firstWeekday = calendar.component(.weekday, from: firstDayOfMonth) - 1

        var days: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in dayRange {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDayOfMonth) {
                days.append(date)
            }
        }
        return days
    }

    private func weekdayColor(for index: Int) -> Color {
        switch index {
        case 0: return .red
        case 6: return .blue
        default: return .primary
        }
    }

    private func monthTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월"
        return formatter.string(from: date)
    }

    private func selectedDateTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (E)"
        return formatter.string(from: date)
    }
}
