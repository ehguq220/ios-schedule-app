import SwiftUI
import UIKit

struct FocusTabView: View {
    @EnvironmentObject private var store: PlannerStore
    @State private var showMusicSheet = false

    private let feedbackGenerator = UISelectionFeedbackGenerator()
    private let dialSize: CGFloat = 292
    private let ringLineWidth: CGFloat = 38

    private var activeFraction: Double {
        let raw = store.isFocusRunning
            ? Double(store.focusRemainingSeconds) / 3600.0
            : Double(store.focusMinutes) / 60.0
        return max(0.016, min(1.0, raw))
    }

    private var isPausedMidway: Bool {
        !store.isFocusRunning && store.focusRemainingSeconds != store.focusMinutes * 60
    }

    var body: some View {
        ZStack {
            PurpleTheme.focusBackground

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    topPills
                        .padding(.bottom, 34)

                    titleArea
                        .padding(.bottom, 22)

                    circularDial
                        .padding(.vertical, 6)

                    controlsArea
                        .padding(.top, 26)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
        }
        .sheet(isPresented: $showMusicSheet) {
            FocusMusicSheet()
                .environmentObject(store)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var topPills: some View {
        HStack {
            Button {
                showMusicSheet = true
            } label: {
                HStack(spacing: 6) {
                    Text("♪")
                        .font(.system(size: 15, weight: .semibold))
                    Text(store.ambientSound.pillLabel)
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(Color(hex: "#8666D6").opacity(0.34))
                        .overlay(
                            Capsule()
                                .stroke(
                                    store.ambientSound != .off ? Color(hex: "#D4C2FF") : Color(hex: "#D4C2FF").opacity(0.28),
                                    lineWidth: store.ambientSound != .off ? 1.4 : 1
                                )
                        )
                )
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                store.isFocusModeOn.toggle()
                if store.isFocusModeOn {
                    store.showToast(title: "집중 모드가 켜졌어요", body: "방해 없이 타이머에 몰입해 보세요.", emoji: "🛡️")
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .font(.system(size: 14, weight: .medium))
                    Text(store.isFocusModeOn ? "집중 모드 켜짐" : "집중 모드 시작")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(store.isFocusModeOn ? Color(hex: "#9E78FF").opacity(0.48) : Color(hex: "#8666D6").opacity(0.34))
                        .overlay(
                            Capsule()
                                .stroke(
                                    store.isFocusModeOn ? Color(hex: "#D8C7FF") : Color(hex: "#D4C2FF").opacity(0.28),
                                    lineWidth: store.isFocusModeOn ? 1.4 : 1
                                )
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var titleArea: some View {
        VStack(spacing: 8) {
            Text("포커스")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            if !store.focusLinkedTitle.isEmpty {
                HStack(spacing: 6) {
                    Text(store.focusLinkedEmoji)
                    Text(store.focusLinkedTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(Color(hex: "#EFE8FF"))
                        .lineLimit(1)
                    Button {
                        store.focusLinkedTitle = ""
                        store.focusLinkedEmoji = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(PurpleTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(PurpleTheme.accentMuted.opacity(0.22))
                        .overlay(Capsule().stroke(PurpleTheme.accentBright.opacity(0.25), lineWidth: 1))
                )
            } else {
                Text("보라색 링을 드래그해 집중 시간을 조절하세요")
                    .font(.system(size: 12.5))
                    .foregroundColor(PurpleTheme.textSecondary)
            }
        }
    }

    // Native SwiftUI Circular Dial: zero SVG filter bounding-box clipping at 1..13 minutes!
    private var circularDial: some View {
        let radius = (dialSize - ringLineWidth) / 2.0
        let sweepDeg = activeFraction * 360.0
        let endAngleRad = (-Double.pi / 2.0) + (sweepDeg * Double.pi / 180.0)
        let arrowX = (dialSize / 2.0) + radius * CGFloat(cos(endAngleRad))
        let arrowY = (dialSize / 2.0) + radius * CGFloat(sin(endAngleRad))

        return ZStack {
            // Outer track
            Circle()
                .stroke(Color(hex: "#312450"), lineWidth: ringLineWidth)
                .frame(width: radius * 2, height: radius * 2)

            // Inner deep dark circle
            Circle()
                .fill(Color(hex: "#0A0614").opacity(0.8))
                .frame(width: (radius - ringLineWidth / 2) * 2, height: (radius - ringLineWidth / 2) * 2)

            // Active lavender arc with smooth glow (no clipping at any angle!)
            Circle()
                .trim(from: 0, to: activeFraction >= 0.995 ? 1.0 : activeFraction)
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: "#C1A8FF"), Color(hex: "#A68AFF"), Color(hex: "#8B68F7")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: ringLineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: radius * 2, height: radius * 2)
                .shadow(color: Color(hex: "#9E78FF").opacity(0.5), radius: 10, x: 0, y: 0)

            // Radial tick marks safely inside the arc caps
            Canvas { context, size in
                guard sweepDeg >= 16 else { return }
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let innerR = radius - 8.5
                let outerR = radius + 8.5
                var deg = 5.0
                while deg <= sweepDeg - 9.0 {
                    let rad = (-Double.pi / 2.0) + (deg * Double.pi / 180.0)
                    var path = Path()
                    path.move(to: CGPoint(
                        x: center.x + innerR * CGFloat(cos(rad)),
                        y: center.y + innerR * CGFloat(sin(rad))
                    ))
                    path.addLine(to: CGPoint(
                        x: center.x + outerR * CGFloat(cos(rad)),
                        y: center.y + outerR * CGFloat(sin(rad))
                    ))
                    context.stroke(
                        path,
                        with: .color(Color(hex: "#5E43C8").opacity(0.65)),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round)
                    )
                    deg += 3.8
                }
            }
            .frame(width: dialSize, height: dialSize)
            .allowsHitTesting(false)

            // Leading cap directional arrow
            Image(systemName: "arrow.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(hex: "#452EA8"))
                .rotationEffect(.degrees(sweepDeg))
                .position(x: arrowX, y: arrowY)
                .allowsHitTesting(false)

            // Inner dial numerals (60, 15, 30, 45)
            ZStack {
                Text("60")
                    .offset(y: -76)
                Text("15")
                    .offset(x: 76)
                Text("30")
                    .offset(y: 76)
                Text("45")
                    .offset(x: -76)
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundColor(Color(hex: "#9A8BBF"))
            .allowsHitTesting(false)

            // Center serif readout
            VStack(spacing: 4) {
                if store.isFocusRunning || isPausedMidway {
                    Text(formattedCountdown)
                        .font(.system(size: 42, weight: .regular, design: .serif))
                        .monospacedDigit()
                        .foregroundColor(.white)
                    Text(store.isFocusRunning ? "집중 중" : "일시정지됨")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Color(hex: "#EFE8FF").opacity(0.88))
                } else {
                    Text("\(store.focusMinutes)")
                        .font(.system(size: 62, weight: .regular, design: .serif))
                        .monospacedDigit()
                        .foregroundColor(.white)
                    Text("분")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(Color(hex: "#EFE8FF").opacity(0.9))
                }
            }
            .allowsHitTesting(false)
        }
        .frame(width: dialSize, height: dialSize)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !store.isFocusRunning else { return }
                    let center = CGPoint(x: dialSize / 2, y: dialSize / 2)
                    let dx = Double(value.location.x - center.x)
                    let dy = Double(value.location.y - center.y)
                    var angle = atan2(dy, dx) + Double.pi / 2.0
                    if angle < 0 { angle += 2.0 * Double.pi }
                    var mins = Int(round((angle / (2.0 * Double.pi)) * 60.0))
                    if mins == 0 { mins = 60 }
                    mins = max(1, min(60, mins))
                    if mins != store.focusMinutes {
                        feedbackGenerator.selectionChanged()
                        store.setFocusMinutes(mins)
                    }
                }
        )
    }

    private var formattedCountdown: String {
        let m = store.focusRemainingSeconds / 60
        let s = store.focusRemainingSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private var controlsArea: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                if store.isFocusRunning {
                    Button {
                        store.pauseFocus()
                    } label: {
                        HStack(spacing: 8) {
                            Text("일시정지")
                                .font(.system(size: 16, weight: .semibold))
                            Image(systemName: "pause.fill")
                                .font(.system(size: 13))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 14)
                        .background(
                            Capsule()
                                .fill(Color(hex: "#402A6C").opacity(0.8))
                                .overlay(Capsule().stroke(Color(hex: "#CEB8FF").opacity(0.28), lineWidth: 1))
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.completeFocusSession()
                    } label: {
                        Text("완료")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Color(hex: "#150D29"))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color(hex: "#C4ACFF")))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        store.startFocus()
                    } label: {
                        HStack(spacing: 10) {
                            Text(isPausedMidway ? "계속하기" : "시작하기")
                                .font(.system(size: 16, weight: .semibold))
                            Image(systemName: "play.fill")
                                .font(.system(size: 13))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: "#4B3280"), Color(hex: "#2D1D52")],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(Capsule().stroke(Color(hex: "#D0BCFF").opacity(0.3), lineWidth: 1))
                                .shadow(color: Color(hex: "#663ED2").opacity(0.35), radius: 16, x: 0, y: 8)
                        )
                    }
                    .buttonStyle(.plain)

                    if isPausedMidway {
                        Button {
                            store.resetFocus()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(Color(hex: "#E6DCFF"))
                                .frame(width: 48, height: 48)
                                .background(
                                    Circle()
                                        .fill(PurpleTheme.accentMuted.opacity(0.18))
                                        .overlay(Circle().stroke(PurpleTheme.accentBright.opacity(0.22), lineWidth: 1))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !store.isFocusRunning {
                HStack(spacing: 8) {
                    ForEach([5, 15, 25, 45, 60], id: \.self) { m in
                        let selected = store.focusMinutes == m && !isPausedMidway
                        Button {
                            store.setFocusMinutes(m)
                        } label: {
                            Text("\(m)분")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(selected ? Color(hex: "#EAE0FF") : PurpleTheme.textSecondary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(selected ? PurpleTheme.accentMuted.opacity(0.32) : PurpleTheme.accentMuted.opacity(0.1))
                                        .overlay(
                                            Capsule()
                                                .stroke(selected ? PurpleTheme.accentBright.opacity(0.5) : PurpleTheme.accentBright.opacity(0.12), lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
