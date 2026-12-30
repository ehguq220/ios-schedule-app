import SwiftUI

struct RemainingTasksSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    let prioritizeTasks: Bool

    @State private var showBulkCalendarPicker = false
    @State private var singleEntryToMove: RemainingEntry? = nil
    @State private var showBrowseCalendar = false

    private var entries: [RemainingEntry] {
        store.remainingEntries(prioritizeTasks: prioritizeTasks)
    }

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    // Header
                    HStack {
                        HStack(spacing: 8) {
                            Text("남은 할 일")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundColor(.white)
                            Text("\(entries.count)개")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "#E5D8FF"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(PurpleTheme.accentMuted.opacity(0.28)))
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "#E6DCFF"))
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(Color.white.opacity(0.1)))
                        }
                        .buttonStyle(.plain)
                    }

                    // Remaining Items Box
                    VStack(spacing: 8) {
                        if entries.isEmpty {
                            VStack(spacing: 4) {
                                Text("남은 할 일이 모두 완료되었어요! 💜")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color(hex: "#DFD0FF"))
                                Text("여유로운 하루를 보내세요.")
                                    .font(.system(size: 12))
                                    .foregroundColor(PurpleTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        } else {
                            ForEach(entries) { entry in
                                HStack(spacing: 10) {
                                    Text(entry.emoji)
                                        .font(.system(size: 16))
                                        .frame(width: 34, height: 34)
                                        .background(Circle().fill(Color(hex: entry.bgHex)))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.title)
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        Text(entry.subtitle)
                                            .font(.system(size: 11))
                                            .foregroundColor(PurpleTheme.textSecondary)
                                    }

                                    Spacer(minLength: 4)

                                    Button("내일로") {
                                        let tomorrow = DateKeyHelper.addDays(1, to: store.selectedDate)
                                        store.moveEntry(entry, from: store.selectedDate, to: tomorrow)
                                        store.showToast(
                                            title: "'\(entry.title)' 내일로 미룸",
                                            body: "\(DateKeyHelper.shortKoreanDate(for: tomorrow)) 일정으로 옮겼어요.",
                                            emoji: entry.emoji
                                        )
                                    }
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(Color(hex: "#E8DCFF"))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PurpleTheme.accentMuted.opacity(0.24)))
                                    .buttonStyle(.plain)

                                    Button {
                                        singleEntryToMove = entry
                                    } label: {
                                        Image(systemName: "calendar")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(Color(hex: "#E5D8FF"))
                                            .frame(width: 32, height: 30)
                                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white.opacity(0.09)))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 9)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Color(hex: "#1A1330"))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(PurpleTheme.accentBright.opacity(0.14), lineWidth: 1)
                                        )
                                )
                            }
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color(hex: "#0E091B").opacity(0.9))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(PurpleTheme.accentBright.opacity(0.16), lineWidth: 1)
                            )
                    )

                    // Bulk Action Buttons: 내일로 미루기 & 다른 날로 옮기기 (캘린더)
                    HStack(spacing: 10) {
                        Button {
                            let currentEntries = entries
                            guard !currentEntries.isEmpty else { return }
                            let tomorrow = DateKeyHelper.addDays(1, to: store.selectedDate)
                            let moved = store.moveAllEntries(currentEntries, from: store.selectedDate, to: tomorrow)
                            dismiss()
                            store.showToast(
                                title: "남은 할 일 \(moved)개를 내일로 미뤘어요",
                                body: "\(DateKeyHelper.shortKoreanDate(for: tomorrow))에서 이어서 진행할 수 있어요.",
                                emoji: "⏭️"
                            )
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.uturn.right")
                                    .font(.system(size: 13, weight: .bold))
                                Text("내일로 미루기")
                                    .font(.system(size: 13.5, weight: .bold))
                            }
                            .foregroundColor(entries.isEmpty ? PurpleTheme.textTertiary : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(
                                        entries.isEmpty
                                            ? LinearGradient(colors: [Color.white.opacity(0.06), Color.white.opacity(0.06)], startPoint: .leading, endPoint: .trailing)
                                            : LinearGradient(colors: [Color(hex: "#A582F7"), Color(hex: "#875CEB")], startPoint: .leading, endPoint: .trailing)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(entries.isEmpty)

                        Button {
                            showBulkCalendarPicker = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 13, weight: .bold))
                                Text("다른 날로 옮기기")
                                    .font(.system(size: 13.5, weight: .bold))
                            }
                            .foregroundColor(entries.isEmpty ? PurpleTheme.textTertiary : Color(hex: "#EAE0FF"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(entries.isEmpty ? Color.white.opacity(0.05) : Color(hex: "#251A42"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(entries.isEmpty ? Color.white.opacity(0.05) : PurpleTheme.accentBright.opacity(0.32), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(entries.isEmpty)
                    }

                    Divider()
                        .background(PurpleTheme.accentBright.opacity(0.15))
                        .padding(.vertical, 4)

                    // Extra Utility Options
                    if prioritizeTasks {
                        Button {
                            store.showCompletedTasks.toggle()
                            store.save()
                            dismiss()
                        } label: {
                            HStack {
                                Text("완료된 할 일 표시")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                Spacer()
                                Text(store.showCompletedTasks ? "표시 중" : "숨김")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(PurpleTheme.accentBright)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: "#1E1633")))
                        }
                        .buttonStyle(.plain)
                    } else {
                        VStack(spacing: 8) {
                            Button {
                                store.selectedDate = Date()
                                dismiss()
                            } label: {
                                HStack {
                                    Text("오늘로 이동")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("바로가기")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(PurpleTheme.accentBright)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: "#1E1633")))
                            }
                            .buttonStyle(.plain)

                            Button {
                                showBrowseCalendar = true
                            } label: {
                                HStack {
                                    Text("월간 캘린더 열기")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("보기")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(PurpleTheme.accentBright)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: "#1E1633")))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showBulkCalendarPicker) {
            MonthlyCalendarSheet(
                mode: .move(
                    title: "남은 할 일 \(entries.count)개 다른 날로 옮기기",
                    subtitle: "캘린더에서 날짜를 선택하면 남은 항목이 모두 이동해요"
                ),
                initialDate: store.selectedDate,
                onSelectDate: { target in
                    let moved = store.moveAllEntries(entries, from: store.selectedDate, to: target)
                    store.selectedDate = target
                    store.activeTab = .schedule
                    dismiss()
                    store.showToast(
                        title: "남은 할 일 \(moved)개 이동 완료",
                        body: "\(DateKeyHelper.shortKoreanDate(for: target))로 모두 옮겼어요.",
                        emoji: "📅"
                    )
                }
            )
            .environmentObject(store)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $singleEntryToMove) { entry in
            MonthlyCalendarSheet(
                mode: .move(
                    title: "'\(entry.title)' 옮길 날짜 선택",
                    subtitle: "캘린더에서 원하는 날짜를 탭하면 바로 이동합니다"
                ),
                initialDate: store.selectedDate,
                onSelectDate: { target in
                    store.moveEntry(entry, from: store.selectedDate, to: target)
                    store.selectedDate = target
                    store.activeTab = .schedule
                    dismiss()
                    store.showToast(
                        title: "'\(entry.title)' 이동 완료",
                        body: "\(DateKeyHelper.shortKoreanDate(for: target))로 옮겼어요.",
                        emoji: "📅"
                    )
                }
            )
            .environmentObject(store)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showBrowseCalendar) {
            MonthlyCalendarSheet(
                mode: .browse,
                initialDate: store.selectedDate,
                onSelectDate: { picked in
                    store.selectedDate = picked
                    dismiss()
                }
            )
            .environmentObject(store)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}
