import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: PlannerStore
    @State private var showProfileSheet = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch store.activeTab {
                case .tasks:
                    TasksTabView()
                case .schedule:
                    ScheduleTabView()
                case .focus:
                    FocusTabView()
                case .insights:
                    InsightsTabView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.clear, PurpleTheme.bgBottom.opacity(0.92)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 28)
                .allowsHitTesting(false)

                floatingBottomBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
                    .background(PurpleTheme.bgBottom.opacity(0.82).ignoresSafeArea(edges: .bottom))
            }
        }
        .overlay(alignment: .top) {
            if let toast = store.toast {
                toastBanner(toast)
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showProfileSheet) {
            ProfileSheet()
                .environmentObject(store)
                .presentationDetents([.fraction(0.66), .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var floatingBottomBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                navButton(tab: .tasks) { isActive in
                    Image(systemName: isActive ? "checkmark.square.fill" : "checkmark.square")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isActive ? Color(hex: "#E9DDFF") : Color(hex: "#A79BC2"))
                }

                navButton(tab: .schedule) { isActive in
                    calendarTabIcon(day: Calendar.current.component(.day, from: store.selectedDate), isActive: isActive)
                }

                navButton(tab: .focus) { isActive in
                    focusTabRingIcon(isActive: isActive)
                }

                navButton(tab: .insights) { isActive in
                    Image(systemName: isActive ? "chart.bar.fill" : "chart.bar")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isActive ? Color(hex: "#E9DDFF") : Color(hex: "#A79BC2"))
                }
            }
            .padding(.horizontal, 6)
            .frame(height: 62)
            .frame(maxWidth: .infinity)
            .glassPill()

            Button {
                showProfileSheet = true
            } label: {
                Image("ProfileAvatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(Circle())
                    .padding(2)
                    .background(Circle().fill(Color(hex: "#1A132C")))
                    .overlay(
                        Circle()
                            .stroke(Color(hex: "#BC9CFF").opacity(0.75), lineWidth: 2)
                    )
                    .shadow(color: Color(hex: "#9A72FF").opacity(0.4), radius: 12, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("프로필")
        }
    }

    private func navButton<Icon: View>(tab: AppTab, @ViewBuilder icon: (Bool) -> Icon) -> some View {
        let isActive = store.activeTab == tab
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                store.activeTab = tab
            }
        } label: {
            icon(isActive)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    Group {
                        if isActive {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: "#845EE8").opacity(0.42), Color(hex: "#3E2A76").opacity(0.68)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(Color(hex: "#EBDEFF").opacity(0.22), lineWidth: 1)
                                )
                        }
                    }
                )
        }
        .buttonStyle(.plain)
    }

    private func calendarTabIcon(day: Int, isActive: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(isActive ? Color(hex: "#E9DDFF") : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .stroke(isActive ? Color(hex: "#E9DDFF") : Color(hex: "#A79BC2"), lineWidth: 1.7)
                )
                .frame(width: 22, height: 21)

            VStack(spacing: 0) {
                Rectangle()
                    .fill(isActive ? Color(hex: "#B79BFF") : Color(hex: "#A79BC2").opacity(0.45))
                    .frame(width: 20, height: 4.5)
                Spacer(minLength: 0)
                Text("\(day)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isActive ? Color(hex: "#1E1338") : Color(hex: "#A79BC2"))
                    .padding(.bottom, 1.5)
            }
            .frame(width: 22, height: 21)
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        }
    }

    private func focusTabRingIcon(isActive: Bool) -> some View {
        let progress: CGFloat = store.isFocusRunning
            ? CGFloat(store.focusRemainingSeconds) / CGFloat(max(1, store.focusMinutes * 60))
            : CGFloat(store.focusMinutes) / 60.0

        return ZStack {
            Circle()
                .stroke(
                    isActive ? Color(hex: "#D8C4FF").opacity(0.28) : Color(hex: "#A79BC2").opacity(0.32),
                    lineWidth: 2.6
                )
                .frame(width: 20, height: 20)

            Circle()
                .trim(from: 0, to: max(0.1, min(1.0, progress)))
                .stroke(
                    isActive ? Color(hex: "#C9B3FF") : Color(hex: "#A79BC2"),
                    style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 20, height: 20)
        }
    }

    private func toastBanner(_ toast: ToastMessage) -> some View {
        HStack(spacing: 12) {
            Text(toast.emoji)
                .font(.system(size: 20))
                .frame(width: 38, height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(PurpleTheme.accentMuted.opacity(0.25))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(PurpleTheme.accentBright.opacity(0.3), lineWidth: 1)
                        )
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(store.profileName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(PurpleTheme.accentBright)
                Text(toast.title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(toast.body)
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "#E6DCFF").opacity(0.8))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(hex: "#22183A").opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color(hex: "#C6B2FF").opacity(0.32), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 8)
        )
    }
}
