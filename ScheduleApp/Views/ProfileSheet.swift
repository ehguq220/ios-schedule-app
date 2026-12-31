import SwiftUI

struct ProfileSheet: View {
    @EnvironmentObject private var store: PlannerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            PurpleTheme.sheetBg.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 18) {
                    // Header: ehguq Calendar + Attached Character Image + Todo Count Summary (NO streak, NO orbs!)
                    HStack(spacing: 14) {
                        Image("ProfileAvatar")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 62, height: 62)
                            .clipShape(Circle())
                            .padding(2)
                            .background(Circle().fill(Color.white))
                            .overlay(Circle().stroke(Color(hex: "#BC9CFF").opacity(0.8), lineWidth: 2))
                            .shadow(color: Color(hex: "#9A72FF").opacity(0.42), radius: 14, x: 0, y: 4)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.profileName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text("남은 할 일 \(store.totalRemainingCount)개 · 완료 \(store.totalCompletedCount)개")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(PurpleTheme.accentBright)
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

                    // 3 Todo Count Cards
                    HStack(spacing: 10) {
                        statBox(label: "남은 할 일", value: "\(store.totalRemainingCount)", accent: Color(hex: "#DFCEFF"))
                        statBox(label: "오늘 일정", value: "\(store.todayRoutineRemainingCount)/\(store.todayRoutineTotalCount)", accent: .white)
                        statBox(label: "완료됨", value: "\(store.totalCompletedCount)", accent: Color(hex: "#B99BFF"))
                    }

                    // Settings & Controls
                    VStack(spacing: 10) {
                        Button {
                            dismiss()
                            store.activeTab = .insights
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("프로필 이름 & Apple 미리 알림 설정")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text("인사이트 설정 화면으로 이동")
                                        .font(.system(size: 12))
                                        .foregroundColor(PurpleTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(PurpleTheme.accentBright)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: "#2D1F52"), Color(hex: "#231740")],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .stroke(PurpleTheme.accentBright.opacity(0.26), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.soundEffectsEnabled.toggle()
                            store.save()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("완료 및 타이머 효과음")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text("체크 완료 및 포커스 종료 차임벨")
                                        .font(.system(size: 12))
                                        .foregroundColor(PurpleTheme.textSecondary)
                                }
                                Spacer()
                                Text(store.soundEffectsEnabled ? "켜짐" : "꺼짐")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(store.soundEffectsEnabled ? Color(hex: "#150D29") : PurpleTheme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(
                                        Capsule()
                                            .fill(store.soundEffectsEnabled ? PurpleTheme.accent : Color.white.opacity(0.1))
                                    )
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color(hex: "#1D1533"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .stroke(Color.white.opacity(0.06), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.resetToDemoData()
                            dismiss()
                        } label: {
                            Text("초기 데모 데이터로 복원")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(Color(hex: "#FDA4AF"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.red.opacity(0.1))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(Color.red.opacity(0.22), lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 28)
            }
        }
    }

    private func statBox(label: String, value: String, accent: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(PurpleTheme.textSecondary)
            Text(value)
                .font(.system(size: 21, weight: .bold))
                .monospacedDigit()
                .foregroundColor(accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "#201639"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(PurpleTheme.accentBright.opacity(0.2), lineWidth: 1)
                )
        )
    }
}
