import WidgetKit
import SwiftUI
import ActivityKit
import AppIntents

struct PixelLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PixelLiveAttributes.self) { context in
            LockScreenLiveBannerView(state: context.state)
                .activityBackgroundTint(context.state.theme.backgroundTint.opacity(0.94))
                .activitySystemActionForegroundColor(context.state.theme.highlightColor)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    RealisticEye3DView(
                        irisStyle: context.state.irisStyle,
                        mood: context.state.mood,
                        gazeX: context.state.gazeX,
                        gazeY: context.state.gazeY,
                        blinkAmount: context.state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 56, height: 42)
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.showColorPhoto, let img = SharedStore.loadLivePhoto() {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(context.state.theme.highlightColor.opacity(0.7), lineWidth: 1.3)
                            )
                            .padding(.trailing, 4)
                    } else {
                        RealisticEye3DView(
                            irisStyle: context.state.irisStyle,
                            mood: context.state.mood,
                            gazeX: context.state.gazeX,
                            gazeY: context.state.gazeY,
                            blinkAmount: context.state.blinkAmount,
                            isRightEye: true
                        )
                        .frame(width: 56, height: 42)
                        .padding(.trailing, 4)
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.mood.rawValue)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(context.state.theme.highlightColor)
                            .lineLimit(1)

                        if context.state.showSecondsClock {
                            Text(
                                timerInterval: context.state.clockStart...context.state.clockEnd,
                                pauseTime: nil,
                                countsDown: false,
                                showsHours: true
                            )
                            .font(.system(size: 16, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                        } else {
                            Text(context.state.title.isEmpty ? context.state.irisStyle.rawValue : context.state.title)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        // Hàng 1: Nút liếc 4 hướng trực tiếp
                        HStack(spacing: 6) {
                            dirButton(icon: "arrow.left", action: "left", tint: context.state.theme.highlightColor)
                            dirButton(icon: "arrow.up", action: "up", tint: context.state.theme.highlightColor)
                            dirButton(icon: "arrow.down", action: "down", tint: context.state.theme.highlightColor)
                            dirButton(icon: "arrow.right", action: "right", tint: context.state.theme.highlightColor)
                            dirButton(icon: "eye.slash.fill", action: "blink", tint: context.state.theme.highlightColor)
                        }

                        // Hàng 2: Chớp & Liếc ngẫu nhiên + Đổi biểu cảm
                        HStack(spacing: 8) {
                            Button(intent: TriggerEyeActionIntent(action: "glance")) {
                                Label("Chớp & Liếc", systemImage: "eye.fill")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(context.state.theme.highlightColor.opacity(0.36))
                                    )
                            }
                            .buttonStyle(.plain)

                            Button(intent: TriggerEyeActionIntent(action: "mood")) {
                                Label("Biểu cảm", systemImage: "face.smiling")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.92))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(Color.white.opacity(0.14))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                RealisticEye3DView(
                    irisStyle: context.state.irisStyle,
                    mood: context.state.mood,
                    gazeX: context.state.gazeX,
                    gazeY: context.state.gazeY,
                    blinkAmount: context.state.blinkAmount,
                    isRightEye: false
                )
                .frame(width: 28, height: 21)
            } compactTrailing: {
                if context.state.compactMode == .dualEyes {
                    RealisticEye3DView(
                        irisStyle: context.state.irisStyle,
                        mood: context.state.mood,
                        gazeX: context.state.gazeX,
                        gazeY: context.state.gazeY,
                        blinkAmount: context.state.blinkAmount,
                        isRightEye: true
                    )
                    .frame(width: 28, height: 21)
                } else {
                    Text(
                        timerInterval: context.state.clockStart...context.state.clockEnd,
                        pauseTime: nil,
                        countsDown: false,
                        showsHours: true
                    )
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(context.state.theme.highlightColor)
                    .frame(maxWidth: 62)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                }
            } minimal: {
                RealisticEye3DView(
                    irisStyle: context.state.irisStyle,
                    mood: context.state.mood,
                    gazeX: context.state.gazeX,
                    gazeY: context.state.gazeY,
                    blinkAmount: context.state.blinkAmount,
                    isRightEye: false
                )
                .frame(width: 24, height: 18)
            }
            .keylineTint(context.state.theme.highlightColor)
        }
    }

    private func dirButton(icon: String, action: String, tint: Color) -> some View {
        Button(intent: TriggerEyeActionIntent(action: action)) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(tint.opacity(0.22))
                )
        }
        .buttonStyle(.plain)
    }
}

struct LockScreenLiveBannerView: View {
    let state: PixelLiveAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            if state.showColorPhoto, let img = SharedStore.loadLivePhoto() {
                ZStack(alignment: .bottomTrailing) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 66, height: 66)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(state.theme.highlightColor.opacity(0.75), lineWidth: 1.5)
                        )

                    RealisticEye3DView(
                        irisStyle: state.irisStyle,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 28, height: 21)
                    .offset(x: 5, y: 4)
                }
            } else {
                HStack(spacing: 6) {
                    RealisticEye3DView(
                        irisStyle: state.irisStyle,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 46, height: 34)

                    RealisticEye3DView(
                        irisStyle: state.irisStyle,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: true
                    )
                    .frame(width: 46, height: 34)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(state.title.isEmpty ? state.irisStyle.rawValue : state.title)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(state.mood.rawValue)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(state.theme.highlightColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(state.theme.highlightColor.opacity(0.20)))
                        .lineLimit(1)
                }

                if state.showSecondsClock {
                    Text(
                        timerInterval: state.clockStart...state.clockEnd,
                        pauseTime: nil,
                        countsDown: false,
                        showsHours: true
                    )
                    .font(.system(size: 22, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                }

                if !state.subtitle.isEmpty {
                    Text(state.subtitle)
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 6) {
                Button(intent: TriggerEyeActionIntent(action: "glance")) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(state.theme.highlightColor.opacity(0.38))
                        )
                }
                .buttonStyle(.plain)

                Button(intent: TriggerEyeActionIntent(action: "mood")) {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 34, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white.opacity(0.14))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}