import WidgetKit
import SwiftUI
import ActivityKit
import AppIntents

struct PixelLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PixelLiveAttributes.self) { context in
            LockScreenLiveBannerView(state: context.state)
                .activityBackgroundTint(context.state.theme.backgroundTint.opacity(0.92))
                .activitySystemActionForegroundColor(context.state.theme.highlightColor)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    DynamicEffectView(
                        effect: context.state.effect,
                        stage: context.state.stage,
                        rotationSteps: context.state.rotationSteps,
                        pulseToggle: context.state.pulseToggle
                    )
                    .frame(width: 44, height: 44)
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.showColorPhoto, let img = SharedStore.loadLivePhoto() {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(context.state.theme.highlightColor.opacity(0.65), lineWidth: 1.2)
                            )
                            .padding(.trailing, 4)
                    } else {
                        DynamicEffectView(
                            effect: context.state.effect,
                            stage: context.state.stage,
                            rotationSteps: context.state.rotationSteps,
                            pulseToggle: context.state.pulseToggle
                        )
                        .frame(width: 44, height: 44)
                        .padding(.trailing, 4)
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.title.isEmpty ? context.state.effect.rawValue : context.state.title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        if context.state.showSecondsClock {
                            Text(
                                timerInterval: context.state.clockStart...context.state.clockEnd,
                                pauseTime: nil,
                                countsDown: false,
                                showsHours: true
                            )
                            .font(.system(size: 18, weight: .heavy, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(context.state.theme.highlightColor)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                        } else {
                            Text(context.state.effect.stageName(for: context.state.stage))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(context.state.theme.highlightColor)
                                .lineLimit(1)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        Button(intent: TriggerIslandEffectIntent(action: "evolve")) {
                            Label("Thức tỉnh", systemImage: "eye.fill")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(context.state.theme.highlightColor.opacity(0.32))
                                )
                        }
                        .buttonStyle(.plain)

                        Button(intent: TriggerIslandEffectIntent(action: "cycle")) {
                            Label("Đổi mắt", systemImage: "sparkles")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(Color.white.opacity(0.14))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                DynamicEffectView(
                    effect: context.state.effect,
                    stage: context.state.stage,
                    rotationSteps: context.state.rotationSteps,
                    pulseToggle: context.state.pulseToggle
                )
                .frame(width: 22, height: 22)
            } compactTrailing: {
                if context.state.compactMode == .dualEyes {
                    DynamicEffectView(
                        effect: context.state.effect,
                        stage: context.state.stage,
                        rotationSteps: context.state.rotationSteps,
                        pulseToggle: context.state.pulseToggle
                    )
                    .frame(width: 22, height: 22)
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
                DynamicEffectView(
                    effect: context.state.effect,
                    stage: context.state.stage,
                    rotationSteps: context.state.rotationSteps,
                    pulseToggle: context.state.pulseToggle
                )
                .frame(width: 22, height: 22)
            }
            .keylineTint(context.state.theme.highlightColor)
        }
    }
}

struct LockScreenLiveBannerView: View {
    let state: PixelLiveAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            // Bên trái: Ảnh màu full color hoặc hiệu ứng mắt lớn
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

                    DynamicEffectView(
                        effect: state.effect,
                        stage: state.stage,
                        rotationSteps: state.rotationSteps,
                        pulseToggle: state.pulseToggle
                    )
                    .frame(width: 22, height: 22)
                    .offset(x: 4, y: 4)
                }
            } else {
                DynamicEffectView(
                    effect: state.effect,
                    stage: state.stage,
                    rotationSteps: state.rotationSteps,
                    pulseToggle: state.pulseToggle
                )
                .frame(width: 60, height: 60)
            }

            // Ở giữa: Tiêu đề + Đồng hồ đếm giây thực tế + Lời nhắn
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(state.title.isEmpty ? state.effect.rawValue : state.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(state.effect.stageName(for: state.stage))
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(state.theme.highlightColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(state.theme.highlightColor.opacity(0.18)))
                        .lineLimit(1)
                }

                if state.showSecondsClock {
                    Text(
                        timerInterval: state.clockStart...state.clockEnd,
                        pauseTime: nil,
                        countsDown: false,
                        showsHours: true
                    )
                    .font(.system(size: 24, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                }

                if !state.subtitle.isEmpty {
                    Text(state.subtitle)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)

            // Bên phải: Nút bấm xoay & thức tỉnh ngay trên Màn hình khóa
            VStack(spacing: 6) {
                Button(intent: TriggerIslandEffectIntent(action: "evolve")) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(state.theme.highlightColor.opacity(0.38))
                        )
                }
                .buttonStyle(.plain)

                Button(intent: TriggerIslandEffectIntent(action: "cycle")) {
                    Image(systemName: "sparkles")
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
