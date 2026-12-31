import SwiftUI

// MARK: - Add / Edit Routine Sheet

struct AddEditRoutineSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    let routine: RoutineItem?
    let defaultSlot: TimeSlot

    @State private var title: String
    @State private var emoji: String
    @State private var bgHex: String
    @State private var slot: TimeSlot
    @State private var hasSpecificTime: Bool
    @State private var timeDate: Date
    @State private var durationMinutes: Int
    @State private var repeatRule: RepeatRule
    @State private var reminder: ReminderOffset

    init(routine: RoutineItem?, defaultSlot: TimeSlot) {
        self.routine = routine
        self.defaultSlot = defaultSlot
        _title = State(initialValue: routine?.title ?? "")
        _emoji = State(initialValue: routine?.emoji ?? EmojiPreset.presets[0].emoji)
        _bgHex = State(initialValue: routine?.bgHex ?? EmojiPreset.presets[0].bgHex)
        _slot = State(initialValue: routine?.slot ?? defaultSlot)
        _durationMinutes = State(initialValue: routine?.durationMinutes ?? 15)
        _repeatRule = State(initialValue: routine?.repeatRule ?? .daily)
        _reminder = State(initialValue: routine?.reminder ?? .tenMinutes)

        if let ts = routine?.timeString, !ts.isEmpty,
           let parsed = Self.dateFromTimeString(ts) {
            _hasSpecificTime = State(initialValue: true)
            _timeDate = State(initialValue: parsed)
        } else {
            _hasSpecificTime = State(initialValue: routine != nil ? false : true)
            _timeDate = State(initialValue: Self.defaultTime(for: routine?.slot ?? defaultSlot))
        }
    }

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(routine == nil ? "새 일정 / 루틴 추가" : "일정 / 루틴 편집")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    // Title
                    VStack(alignment: .leading, spacing: 6) {
                        Text("제목")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        TextField("예: 아침 독서, 운동하기", text: $title)
                            .font(.system(size: 15))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(PurpleTheme.inputBg)
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(PurpleTheme.accentBright.opacity(0.22), lineWidth: 1))
                            )
                    }

                    // Emoji picker
                    VStack(alignment: .leading, spacing: 6) {
                        Text("아이콘")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(EmojiPreset.presets) { p in
                                    Button {
                                        emoji = p.emoji
                                        bgHex = p.bgHex
                                    } label: {
                                        Text(p.emoji)
                                            .font(.system(size: 20))
                                            .frame(width: 42, height: 42)
                                            .background(Circle().fill(Color(hex: p.bgHex)))
                                            .overlay(
                                                Circle()
                                                    .stroke(emoji == p.emoji ? PurpleTheme.accentBright : Color.clear, lineWidth: 2.5)
                                            )
                                            .scaleEffect(emoji == p.emoji ? 1.06 : 0.96)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    // Time Slot
                    VStack(alignment: .leading, spacing: 6) {
                        Text("시간대")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(TimeSlot.allCases) { s in
                                let selected = slot == s
                                Button {
                                    slot = s
                                } label: {
                                    Text(s.label)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(selected ? .white : PurpleTheme.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(selected ? s.pillColor : Color(hex: "#1E1633"))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(selected ? PurpleTheme.accentBright : Color.white.opacity(0.08), lineWidth: 1)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Time & Duration
                    VStack(spacing: 10) {
                        Toggle(isOn: $hasSpecificTime) {
                            Text("시작 시간 지정")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                        }
                        .tint(PurpleTheme.accent)

                        if hasSpecificTime {
                            DatePicker("시작 시간", selection: $timeDate, displayedComponents: .hourAndMinute)
                                .datePickerStyle(.compact)
                                .foregroundColor(.white)
                                .tint(PurpleTheme.accent)
                        }

                        Stepper(value: $durationMinutes, in: 1...180, step: 5) {
                            HStack {
                                Text("소요 시간")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                Spacer()
                                Text("\(durationMinutes)분")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(PurpleTheme.accentBright)
                            }
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(PurpleTheme.inputBg))

                    // Repeat & Apple Reminders
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("반복")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                            Picker("반복", selection: $repeatRule) {
                                ForEach(RepeatRule.allCases) { rule in
                                    Text(rule.label).tag(rule)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(PurpleTheme.accentBright)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PurpleTheme.inputBg))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Apple 미리 알림")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                            Picker("알림", selection: $reminder) {
                                ForEach(ReminderOffset.allCases) { opt in
                                    Text(opt.label).tag(opt)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(PurpleTheme.accentBright)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PurpleTheme.inputBg))
                        }
                    }

                    // Action Buttons
                    HStack(spacing: 8) {
                        if let existing = routine {
                            Button {
                                dismiss()
                                store.launchFocus(title: existing.title, emoji: existing.emoji, duration: existing.durationMinutes)
                            } label: {
                                Text("포커스")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(Color(hex: "#DDD0FF"))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: "#2C1F4D")))
                            }
                            .buttonStyle(.plain)

                            Button {
                                store.deleteRoutine(existing)
                                dismiss()
                            } label: {
                                Text("삭제")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(Color(hex: "#FDA4AF"))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.red.opacity(0.15)))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            saveRoutine()
                        } label: {
                            Text(routine == nil ? "일정 추가" : "저장하기")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color(hex: "#AE8CFA"), Color(hex: "#8C62EC")],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
            }
        }
    }

    private func saveRoutine() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let timeStr: String
        if hasSpecificTime {
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm"
            timeStr = fmt.string(from: timeDate)
        } else {
            timeStr = ""
        }

        if var existing = routine {
            existing.title = trimmed
            existing.emoji = emoji
            existing.bgHex = bgHex
            existing.slot = slot
            existing.durationMinutes = durationMinutes
            existing.repeatRule = repeatRule
            existing.timeString = timeStr
            existing.reminder = reminder
            store.updateRoutine(existing)
        } else {
            let created = RoutineItem(
                title: trimmed,
                emoji: emoji,
                bgHex: bgHex,
                slot: slot,
                durationMinutes: durationMinutes,
                repeatRule: repeatRule,
                dateKey: store.selectedDateKey,
                timeString: timeStr,
                reminder: reminder
            )
            store.addRoutine(created)
        }
        dismiss()
    }

    private static func dateFromTimeString(_ str: String) -> Date? {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.date(from: str)
    }

    private static func defaultTime(for slot: TimeSlot) -> Date {
        let hour: Int
        switch slot {
        case .morning: hour = 8
        case .afternoon: hour = 13
        case .evening: hour = 21
        case .anytime: hour = 10
        }
        return Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
    }
}

// MARK: - Add / Edit Task Sheet

struct AddEditTaskSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    let task: TodoTask?
    let defaultPriority: TaskPriority

    @State private var title: String
    @State private var emoji: String
    @State private var bgHex: String
    @State private var priority: TaskPriority
    @State private var durationMinutes: Int
    @State private var reminder: ReminderOffset

    init(task: TodoTask?, defaultPriority: TaskPriority) {
        self.task = task
        self.defaultPriority = defaultPriority
        _title = State(initialValue: task?.title ?? "")
        _emoji = State(initialValue: task?.emoji ?? EmojiPreset.presets[4].emoji)
        _bgHex = State(initialValue: task?.bgHex ?? EmojiPreset.presets[4].bgHex)
        _priority = State(initialValue: task?.priority ?? defaultPriority)
        _durationMinutes = State(initialValue: task?.durationMinutes ?? 15)
        _reminder = State(initialValue: task?.reminder ?? .none)
    }

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(task == nil ? "새 할 일 추가" : "할 일 편집")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("할 일")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        TextField("무엇을 해볼까요?", text: $title)
                            .font(.system(size: 15))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(PurpleTheme.inputBg)
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(PurpleTheme.accentBright.opacity(0.22), lineWidth: 1))
                            )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("아이콘")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(EmojiPreset.presets) { p in
                                    Button {
                                        emoji = p.emoji
                                        bgHex = p.bgHex
                                    } label: {
                                        Text(p.emoji)
                                            .font(.system(size: 20))
                                            .frame(width: 42, height: 42)
                                            .background(Circle().fill(Color(hex: p.bgHex)))
                                            .overlay(
                                                Circle()
                                                    .stroke(emoji == p.emoji ? PurpleTheme.accentBright : Color.clear, lineWidth: 2.5)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("우선순위")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(TaskPriority.allCases) { p in
                                let selected = priority == p
                                Button {
                                    priority = p
                                } label: {
                                    Text(p.prefixSymbol.isEmpty ? p.label : "\(p.prefixSymbol) \(p.label)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(selected ? .white : PurpleTheme.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(selected ? p.pillColor : Color(hex: "#1E1633"))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                        .stroke(selected ? PurpleTheme.accentBright : Color.white.opacity(0.08), lineWidth: 1)
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        Stepper(value: $durationMinutes, in: 1...180, step: 5) {
                            HStack {
                                Text("예상 시간")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                Spacer()
                                Text("\(durationMinutes)분")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(PurpleTheme.accentBright)
                            }
                        }

                        HStack {
                            Text("Apple 미리 알림")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                            Spacer()
                            Picker("알림", selection: $reminder) {
                                ForEach(ReminderOffset.allCases) { opt in
                                    Text(opt.label).tag(opt)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(PurpleTheme.accentBright)
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(PurpleTheme.inputBg))

                    HStack(spacing: 8) {
                        if let existing = task {
                            Button {
                                store.moveEntry(.task(existing), from: store.selectedDate, to: store.selectedDate)
                                store.activeTab = .schedule
                                dismiss()
                                store.showToast(title: "오늘 일정에 추가되었어요", body: "\(existing.title) · 언제든지", emoji: existing.emoji)
                            } label: {
                                Text("오늘 일정에 넣기")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(Color(hex: "#DDD0FF"))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: "#2C1F4D")))
                            }
                            .buttonStyle(.plain)

                            Button {
                                store.deleteTask(existing)
                                dismiss()
                            } label: {
                                Text("삭제")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color(hex: "#FDA4AF"))
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 13)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.red.opacity(0.15)))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            saveTask()
                        } label: {
                            Text(task == nil ? "할 일 추가" : "저장하기")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color(hex: "#AE8CFA"), Color(hex: "#8C62EC")],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
            }
        }
    }

    private func saveTask() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if var existing = task {
            existing.title = trimmed
            existing.emoji = emoji
            existing.bgHex = bgHex
            existing.priority = priority
            existing.durationMinutes = durationMinutes
            existing.reminder = reminder
            store.updateTask(existing)
        } else {
            let created = TodoTask(
                listId: store.activeListId,
                title: trimmed,
                emoji: emoji,
                bgHex: bgHex,
                priority: priority,
                durationMinutes: durationMinutes,
                reminder: reminder
            )
            store.addTask(created)
        }
        dismiss()
    }
}

// MARK: - Focus Music Sheet

struct FocusMusicSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color(hex: "#17112A").ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("♪ 집중 배경음")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundColor(.white)
                            Text("오프라인으로 즉시 생성되는 포커스 사운드")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(spacing: 8) {
                        ForEach(AmbientSoundType.allCases) { track in
                            let active = store.ambientSound == track
                            Button {
                                store.setAmbientSound(track)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Text(track.emoji)
                                        .font(.system(size: 20))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundColor(.white)
                                        Text(track.subtitle)
                                            .font(.system(size: 12))
                                            .foregroundColor(PurpleTheme.textSecondary)
                                    }
                                    Spacer()
                                    if active {
                                        Text("재생 중")
                                            .font(.system(size: 11.5, weight: .bold))
                                            .foregroundColor(Color(hex: "#DFD0FF"))
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(active ? PurpleTheme.accentMuted.opacity(0.26) : Color.white.opacity(0.05))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(active ? PurpleTheme.accentBright : Color.white.opacity(0.08), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 12) {
                        Text("볼륨")
                            .font(.system(size: 12.5))
                            .foregroundColor(PurpleTheme.textSecondary)
                        Slider(
                            value: Binding(
                                get: { store.ambientVolume },
                                set: { store.setAmbientVolume($0) }
                            ),
                            in: 0.05...1.0
                        )
                        .tint(PurpleTheme.accent)
                        Text("\(Int(round(store.ambientVolume * 100)))%")
                            .font(.system(size: 12.5, weight: .semibold))
                            .monospacedDigit()
                            .foregroundColor(.white)
                            .frame(width: 40, alignment: .trailing)
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 26)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - Templates Sheet

struct TemplatesSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("루틴 템플릿 불러오기")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundColor(.white)
                            Text("탭 한 번으로 시간대별 루틴을 추가해요")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(spacing: 10) {
                        ForEach(RoutineTemplate.samples) { tpl in
                            Button {
                                store.applyTemplate(tpl)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(tpl.name)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.white)
                                        Spacer()
                                        Text("+ 적용")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(Color(hex: "#E2D4FF"))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(PurpleTheme.accentMuted.opacity(0.26)))
                                    }
                                    Text(tpl.desc)
                                        .font(.system(size: 12.5))
                                        .foregroundColor(PurpleTheme.textSecondary)
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color(hex: "#1F1736"))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(PurpleTheme.accentBright.opacity(0.16), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 26)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - Add List Sheet

struct AddListSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 14) {
                Text("새 목록 만들기")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)

                HStack(spacing: 8) {
                    TextField("예: 업무, 공부, 쇼핑", text: $name)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(PurpleTheme.inputBg)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(PurpleTheme.accentBright.opacity(0.22), lineWidth: 1))
                        )

                    Button("추가") {
                        store.addList(named: name)
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "#AE8CFA"), Color(hex: "#8C62EC")],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
                    .buttonStyle(.plain)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
        }
    }
}
