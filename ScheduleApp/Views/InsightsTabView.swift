import SwiftUI

struct InsightsTabView: View {
    @EnvironmentObject private var store: PlannerStore
    @State private var draftProfileName: String = ""

    var body: some View {
        ZStack {
            PurpleTheme.screenBackground

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Header (NO 미리 알림 테스트 button, NO left streak/orb badges!)
                    HStack {
                        HStack(spacing: 6) {
                            Text("인사이트")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.white)
                            Text("✦")
                                .font(.system(size: 14))
                                .foregroundColor(Color(hex: "#B798FF"))
                        }

                        Spacer()

                        Text(store.profileName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Color(hex: "#E2D4FF"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(PurpleTheme.accentMuted.opacity(0.16))
                                    .overlay(Capsule().stroke(PurpleTheme.accentBright.opacity(0.25), lineWidth: 1))
                            )
                    }

                    // KPI Cards
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("오늘 루틴 달성률")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                            Text("\(store.todayCompletionPercent)%")
                                .font(.system(size: 28, weight: .bold))
                                .monospacedDigit()
                                .foregroundColor(.white)
                            Text("\(store.todayRoutineCompletedCount) / \(store.todayRoutineTotalCount) 완료")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textTertiary)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(PurpleTheme.accentBright.opacity(0.16))
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [Color(hex: "#9F7AEA"), Color(hex: "#D6BCFA")],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * CGFloat(store.todayCompletionPercent) / 100.0)
                                }
                            }
                            .frame(height: 6)
                            .padding(.top, 4)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .purpleCard(cornerRadius: 24)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("전체 남은 할 일")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textSecondary)
                            HStack(alignment: .lastTextBaseline, spacing: 3) {
                                Text("\(store.totalRemainingCount)")
                                    .font(.system(size: 28, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundColor(Color(hex: "#DFD0FF"))
                                Text("개")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(PurpleTheme.textSecondary)
                            }
                            Text("완료 \(store.totalCompletedCount)개")
                                .font(.system(size: 12))
                                .foregroundColor(PurpleTheme.textTertiary)
                            Text("누적 포커스 \(store.totalFocusedMinutes)분")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color(hex: "#C4A8FF"))
                                .padding(.top, 2)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .purpleCard(cornerRadius: 24)
                    }

                    // SETTINGS HEADER
                    HStack {
                        Text("설정")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Text("프로필 · Apple 미리 알림")
                            .font(.system(size: 12))
                            .foregroundColor(PurpleTheme.textTertiary)
                    }
                    .padding(.top, 4)

                    // 1) Profile Name Edit Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image("ProfileAvatar")
                                .resizable()
                                .scaledToFill()
                                .frame(width: 44, height: 44)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color(hex: "#C0A0FF").opacity(0.7), lineWidth: 2))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("프로필 이름 수정")
                                    .font(.system(size: 14.5, weight: .bold))
                                    .foregroundColor(.white)
                                Text("캘린더 상단과 프로필 시트에 표시됩니다")
                                    .font(.system(size: 12))
                                    .foregroundColor(PurpleTheme.textSecondary)
                            }
                        }

                        HStack(spacing: 8) {
                            TextField("프로필 이름 입력", text: $draftProfileName)
                                .font(.system(size: 14))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color(hex: "#0E091B"))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(PurpleTheme.accentBright.opacity(0.24), lineWidth: 1)
                                        )
                                )

                            Button {
                                store.updateProfileName(draftProfileName)
                            } label: {
                                Text("저장")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 11)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Color(hex: "#A582F7"), Color(hex: "#8C63EB")],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .purpleCard(cornerRadius: 24)

                    // 2) Apple Reminders Integration Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "#B594FF"), Color(hex: "#6F48D8")],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 42, height: 42)
                                Image(systemName: "list.bullet.rectangle.portrait")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.white)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Apple 미리 알림")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                Text(AppleRemindersService.shared.authorizationState.label)
                                    .font(.system(size: 12))
                                    .foregroundColor(PurpleTheme.textSecondary)
                            }

                            Spacer()

                            Button {
                                store.toggleAppleRemindersEnabled()
                            } label: {
                                Text(store.appleReminders.enabled ? "연동 중" : "꺼짐")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(store.appleReminders.enabled ? Color(hex: "#150D29") : PurpleTheme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(store.appleReminders.enabled ? PurpleTheme.accent : Color.white.opacity(0.1))
                                    )
                            }
                            .buttonStyle(.plain)
                        }

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("연동할 목록")
                                    .font(.system(size: 11))
                                    .foregroundColor(PurpleTheme.textSecondary)
                                Menu {
                                    ForEach(store.availableAppleLists, id: \.self) { name in
                                        Button(name) {
                                            store.appleReminders.listName = name
                                            store.save()
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(store.appleReminders.listName)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.system(size: 10))
                                            .foregroundColor(PurpleTheme.accentBright)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color(hex: "#0E091B"))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(PurpleTheme.accentBright.opacity(0.2), lineWidth: 1)
                                            )
                                    )
                                }
                            }

                            VStack(alignment: .leading, spacing: 5) {
                                Text("기본 알림 시간")
                                    .font(.system(size: 11))
                                    .foregroundColor(PurpleTheme.textSecondary)
                                Menu {
                                    ForEach(ReminderOffset.allCases) { opt in
                                        Button(opt.label) {
                                            store.appleReminders.defaultAlert = opt
                                            store.save()
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(store.appleReminders.defaultAlert.label)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.system(size: 10))
                                            .foregroundColor(PurpleTheme.accentBright)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color(hex: "#0E091B"))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(PurpleTheme.accentBright.opacity(0.2), lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("양방향 자동 동기화")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color(hex: "#F2EBFF"))
                                Text("최근 동기화: \(store.appleReminders.lastSyncedLabel)")
                                    .font(.system(size: 11))
                                    .foregroundColor(PurpleTheme.textTertiary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { store.appleReminders.twoWaySync },
                                set: {
                                    store.appleReminders.twoWaySync = $0
                                    store.save()
                                }
                            ))
                            .labelsHidden()
                            .tint(PurpleTheme.accent)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(hex: "#0E091B").opacity(0.75))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(PurpleTheme.accentBright.opacity(0.14), lineWidth: 1)
                                )
                        )

                        Button {
                            Task {
                                await store.syncWithAppleReminders()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if store.isSyncingReminders {
                                    ProgressView()
                                        .tint(.white)
                                        .scaleEffect(0.85)
                                } else {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                Text(store.isSyncingReminders ? "Apple 미리 알림 동기화 중..." : "Apple 미리 알림 지금 동기화")
                                    .font(.system(size: 13.5, weight: .bold))
                            }
                            .foregroundColor(Color(hex: "#EFE8FF"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(PurpleTheme.accentMuted.opacity(0.24))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(PurpleTheme.accentBright.opacity(0.3), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isSyncingReminders)
                    }
                    .padding(16)
                    .purpleCard(cornerRadius: 24)

                    // Scheduled Apple Reminders Preview List
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Apple 미리 알림 예정 (\(store.scheduledReminderRoutines.count))")
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Text(store.appleReminders.listName)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(PurpleTheme.accentBright)
                        }

                        if store.scheduledReminderRoutines.isEmpty {
                            Text("알림이 설정된 일정이 없습니다.")
                                .font(.system(size: 12.5))
                                .foregroundColor(PurpleTheme.textTertiary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(store.scheduledReminderRoutines) { r in
                                    HStack(spacing: 11) {
                                        Text(r.emoji)
                                            .font(.system(size: 16))
                                            .frame(width: 34, height: 34)
                                            .background(Circle().fill(Color(hex: r.bgHex)))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(r.title)
                                                .font(.system(size: 13.5, weight: .semibold))
                                                .foregroundColor(.white)
                                                .lineLimit(1)
                                            Text("\(r.timeString) · \(r.reminder.label)")
                                                .font(.system(size: 11.5))
                                                .foregroundColor(PurpleTheme.textSecondary)
                                        }

                                        Spacer()

                                        Text("연동됨")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundColor(Color(hex: "#D8C7FF"))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Capsule().fill(PurpleTheme.accentMuted.opacity(0.22)))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(Color(hex: "#0C0817").opacity(0.85))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .stroke(PurpleTheme.accentBright.opacity(0.12), lineWidth: 1)
                                            )
                                    )
                                }
                            }
                        }
                    }
                    .padding(16)
                    .purpleCard(cornerRadius: 24)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 108)
            }
        }
        .onAppear {
            draftProfileName = store.profileName
            store.refreshAppleReminderLists()
        }
    }
}
