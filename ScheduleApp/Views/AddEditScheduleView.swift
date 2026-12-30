import SwiftUI

struct AddEditScheduleView: View {
    @EnvironmentObject private var store: ScheduleStore
    @Environment(\.dismiss) private var dismiss

    let initialDate: Date
    let editingItem: ScheduleItem?

    @State private var title: String
    @State private var notes: String
    @State private var category: ScheduleCategory
    @State private var isAllDay: Bool
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var reminderSelection: Int

    private let reminderOptions: [(label: String, minutes: Int)] = [
        ("알림 없음", -1),
        ("정각", 0),
        ("10분 전", 10),
        ("30분 전", 30),
        ("1시간 전", 60)
    ]

    init(initialDate: Date, editingItem: ScheduleItem?) {
        self.initialDate = initialDate
        self.editingItem = editingItem

        if let item = editingItem {
            _title = State(initialValue: item.title)
            _notes = State(initialValue: item.notes)
            _category = State(initialValue: item.category)
            _isAllDay = State(initialValue: item.isAllDay)
            _startDate = State(initialValue: item.startDate)
            _endDate = State(initialValue: item.endDate)
            _reminderSelection = State(initialValue: item.reminderMinutesBefore ?? -1)
        } else {
            let calendar = Calendar.current
            let now = Date()
            let defaultStart = calendar.date(
                bySettingHour: calendar.component(.hour, from: now),
                minute: 0,
                second: 0,
                of: initialDate
            ) ?? initialDate
            let nextHour = defaultStart.addingTimeInterval(3600)

            _title = State(initialValue: "")
            _notes = State(initialValue: "")
            _category = State(initialValue: .personal)
            _isAllDay = State(initialValue: false)
            _startDate = State(initialValue: defaultStart)
            _endDate = State(initialValue: nextHour)
            _reminderSelection = State(initialValue: -1)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("일정 정보") {
                    TextField("일정 제목", text: $title)

                    TextField("메모 (선택)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("카테고리") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ScheduleCategory.allCases) { item in
                                let isSelected = category == item
                                Button {
                                    category = item
                                } label: {
                                    Label(item.displayName, systemImage: item.iconName)
                                        .font(.subheadline.weight(.medium))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? item.color : item.color.opacity(0.14))
                                        .foregroundColor(isSelected ? .white : item.color)
                                        .cornerRadius(20)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("시간") {
                    Toggle("하루 종일", isOn: $isAllDay)

                    DatePicker(
                        "시작",
                        selection: $startDate,
                        displayedComponents: isAllDay ? [.date] : [.date, .hourAndMinute]
                    )
                    .onChange(of: startDate) { newValue in
                        if endDate < newValue {
                            endDate = newValue.addingTimeInterval(3600)
                        }
                    }

                    if !isAllDay {
                        DatePicker(
                            "종료",
                            selection: $endDate,
                            in: startDate...,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                }

                Section("알림") {
                    Picker("미리 알림", selection: $reminderSelection) {
                        ForEach(reminderOptions, id: \.minutes) { option in
                            Text(option.label).tag(option.minutes)
                        }
                    }
                }

                if let editingItem = editingItem {
                    Section {
                        Button(role: .destructive) {
                            store.delete(editingItem)
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Text("일정 삭제")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(editingItem == nil ? "새 일정" : "일정 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        let reminderMinutes = reminderSelection >= 0 ? reminderSelection : nil
        let finalEnd = isAllDay ? startDate : max(endDate, startDate)

        if var existing = editingItem {
            existing.title = trimmedTitle
            existing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.category = category
            existing.isAllDay = isAllDay
            existing.startDate = startDate
            existing.endDate = finalEnd
            existing.reminderMinutesBefore = reminderMinutes
            store.update(existing)
        } else {
            let newItem = ScheduleItem(
                title: trimmedTitle,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                startDate: startDate,
                endDate: finalEnd,
                isAllDay: isAllDay,
                isCompleted: false,
                category: category,
                reminderMinutesBefore: reminderMinutes
            )
            store.add(newItem)
        }
        dismiss()
    }
}
