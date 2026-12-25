import WidgetKit
import SwiftUI
import ActivityKit
import AppIntents

struct PixelLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PixelLiveAttributes.self) { context in
            if context.state.mode == .spotifyLyrics {
                LockScreenSpotifyBanner(state: context.state)
                    .activityBackgroundTint(Color.black.opacity(0.92))
                    .activitySystemActionForegroundColor(Color.green)
            } else {
                LockScreenAnimeEyeBanner(state: context.state)
                    .activityBackgroundTint(context.state.theme.backgroundTint.opacity(0.95))
                    .activitySystemActionForegroundColor(context.state.theme.highlightColor)
            }
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if context.state.mode == .spotifyLyrics {
                        spotifyArtView(size: 46)
                            .padding(.leading, 4)
                    } else {
                        AnimeEyeView(
                            eyeType: context.state.eyeCombo.leftEye,
                            mood: context.state.mood,
                            gazeX: context.state.gazeX,
                            gazeY: context.state.gazeY,
                            blinkAmount: context.state.blinkAmount,
                            isRightEye: false
                        )
                        .frame(width: 58, height: 38)
                        .padding(.leading, 4)
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.mode == .spotifyLyrics {
                        Button(intent: TriggerEyeActionIntent(action: "toggleMode")) {
                            Image(systemName: "eye.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(Color.white.opacity(0.14)))
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 4)
                    } else if context.state.showColorPhoto, let img = SharedStore.loadLivePhoto() {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(context.state.theme.highlightColor.opacity(0.7), lineWidth: 1.2)
                            )
                            .padding(.trailing, 4)
                    } else {
                        AnimeEyeView(
                            eyeType: context.state.eyeCombo.rightEye,
                            mood: context.state.mood,
                            gazeX: context.state.gazeX,
                            gazeY: context.state.gazeY,
                            blinkAmount: context.state.blinkAmount,
                            isRightEye: true
                        )
                        .frame(width: 58, height: 38)
                        .padding(.trailing, 4)
                    }
                }

                DynamicIslandExpandedRegion(.center) {
                    if context.state.mode == .spotifyLyrics {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.state.trackTitle)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(context.state.artistName)
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(.white.opacity(0.68))
                                .lineLimit(1)
                        }
                    } else {
                        VStack(spacing: 2) {
                            Text(context.state.mood.rawValue)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(context.state.theme.highlightColor)
                                .lineLimit(1)

                            if context.state.showSecondsClock {
                                Text(
                                    timerInterval: context.state.clockStart...context.state.clockEnd,
                                    pauseTime: nil,
                                    countsDown: false,
                                    showsHours: true
                                )
                                .font(.system(size: 15, weight: .heavy, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .contentTransition(.numericText())
                                .lineLimit(1)
                            } else {
                                Text("RIO • @Rioysl")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                        }
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    if context.state.mode == .spotifyLyrics {
                        VStack(spacing: 6) {
                            Text(context.state.currentLyric)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 0.25, green: 0.96, blue: 0.56))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)

                            Text(context.state.nextLyric)
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(.white.opacity(0.60))
                                .lineLimit(1)

                            if context.state.isPlaying && context.state.trackEnd > context.state.trackStart {
                                ProgressView(timerInterval: context.state.trackStart...context.state.trackEnd, countsDown: false) {
                                    EmptyView()
                                } currentValueLabel: {
                                    EmptyView()
                                }
                                .tint(Color(red: 0.18, green: 0.85, blue: 0.45))
                            }

                            // Hàng nút căn nhịp trực tiếp trên Dynamic Island
                            HStack(spacing: 8) {
                                Button(intent: TriggerLyricControlIntent(action: "rewind")) {
                                    Label("-1s", systemImage: "gobackward")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(Color.white.opacity(0.14)))
                                }
                                .buttonStyle(.plain)

                                Button(intent: TriggerLyricControlIntent(action: "playPause")) {
                                    Image(systemName: context.state.isPlaying ? "pause.fill" : "play.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.black)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(Color(red: 0.25, green: 0.96, blue: 0.56)))
                                }
                                .buttonStyle(.plain)

                                Button(intent: TriggerLyricControlIntent(action: "forward")) {
                                    Label("+1s", systemImage: "goforward")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 5)
                                        .background(Capsule().fill(Color.white.opacity(0.14)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.top, 4)
                    } else {
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                dirButton(icon: "arrow.left", action: "left", tint: context.state.theme.highlightColor)
                                dirButton(icon: "arrow.up", action: "up", tint: context.state.theme.highlightColor)
                                dirButton(icon: "arrow.down", action: "down", tint: context.state.theme.highlightColor)
                                dirButton(icon: "arrow.right", action: "right", tint: context.state.theme.highlightColor)
                                dirButton(icon: "eye.slash.fill", action: "blink", tint: context.state.theme.highlightColor)
                            }

                            HStack(spacing: 8) {
                                Button(intent: TriggerEyeActionIntent(action: "glance")) {
                                    Label("Chớp & Liếc", systemImage: "eye.fill")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(context.state.theme.highlightColor.opacity(0.36)))
                                }
                                .buttonStyle(.plain)

                                Button(intent: TriggerEyeActionIntent(action: "mood")) {
                                    Label("Biểu cảm", systemImage: "face.smiling")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.92))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Color.white.opacity(0.14)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 4)
                        .padding(.horizontal, 4)
                    }
                }
            } compactLeading: {
                if context.state.mode == .spotifyLyrics {
                    spotifyArtView(size: 22)
                } else {
                    AnimeEyeView(
                        eyeType: context.state.eyeCombo.leftEye,
                        mood: context.state.mood,
                        gazeX: context.state.gazeX,
                        gazeY: context.state.gazeY,
                        blinkAmount: context.state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 30, height: 20)
                }
            } compactTrailing: {
                if context.state.mode == .spotifyLyrics {
                    Text(context.state.currentLyric)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(red: 0.25, green: 0.96, blue: 0.56))
                        .lineLimit(1)
                        .frame(maxWidth: 104, alignment: .trailing)
                } else if context.state.compactMode == .dualEyes {
                    AnimeEyeView(
                        eyeType: context.state.eyeCombo.rightEye,
                        mood: context.state.mood,
                        gazeX: context.state.gazeX,
                        gazeY: context.state.gazeY,
                        blinkAmount: context.state.blinkAmount,
                        isRightEye: true
                    )
                    .frame(width: 30, height: 20)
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
                if context.state.mode == .spotifyLyrics {
                    Image(systemName: "music.note")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(red: 0.25, green: 0.96, blue: 0.56))
                } else {
                    AnimeEyeView(
                        eyeType: context.state.eyeCombo.leftEye,
                        mood: context.state.mood,
                        gazeX: context.state.gazeX,
                        gazeY: context.state.gazeY,
                        blinkAmount: context.state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 26, height: 18)
                }
            }
            .keylineTint(context.state.mode == .spotifyLyrics ? Color.green : context.state.theme.highlightColor)
        }
    }

    @ViewBuilder
    private func spotifyArtView(size: CGFloat) -> some View {
        if let img = SharedStore.loadSpotifyCover() {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.26))
        } else {
            ZStack {
                Circle().fill(Color(red: 0.12, green: 0.78, blue: 0.38))
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.48, weight: .bold))
                    .foregroundStyle(.black)
            }
            .frame(width: size, height: size)
        }
    }

    private func dirButton(icon: String, action: String, tint: Color) -> some View {
        Button(intent: TriggerEyeActionIntent(action: action)) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 24)
                .background(RoundedRectangle(cornerRadius: 8).fill(tint.opacity(0.24)))
        }
        .buttonStyle(.plain)
    }
}

struct LockScreenSpotifyBanner: View {
    let state: PixelLiveAttributes.ContentState

    var body: some View {
        HStack(spacing: 10) {
            if let img = SharedStore.loadSpotifyCover() {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(red: 0.12, green: 0.78, blue: 0.38).opacity(0.25))
                    Image(systemName: "music.note.list")
                        .font(.title2)
                        .foregroundStyle(Color(red: 0.25, green: 0.96, blue: 0.56))
                }
                .frame(width: 58, height: 58)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(state.trackTitle)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text("RIO")
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(red: 0.25, green: 0.96, blue: 0.56))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.green.opacity(0.2)))
                }

                Text(state.currentLyric)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.28, green: 0.98, blue: 0.58))
                    .lineLimit(2)

                Text(state.nextLyric)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
            }

            // Cột nút căn nhịp ngay trên Màn hình khóa
            VStack(spacing: 5) {
                Button(intent: TriggerLyricControlIntent(action: "playPause")) {
                    Image(systemName: state.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 34, height: 26)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.25, green: 0.96, blue: 0.56)))
                }
                .buttonStyle(.plain)

                HStack(spacing: 4) {
                    Button(intent: TriggerLyricControlIntent(action: "rewind")) {
                        Text("-1")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.15)))
                    }
                    .buttonStyle(.plain)

                    Button(intent: TriggerLyricControlIntent(action: "forward")) {
                        Text("+1")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.15)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }
}

struct LockScreenAnimeEyeBanner: View {
    let state: PixelLiveAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            if state.showColorPhoto, let img = SharedStore.loadLivePhoto() {
                ZStack(alignment: .bottomTrailing) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(state.theme.highlightColor.opacity(0.75), lineWidth: 1.5)
                        )
                    AnimeEyeView(
                        eyeType: state.eyeCombo.leftEye,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 30, height: 20)
                    .offset(x: 4, y: 4)
                }
            } else {
                HStack(spacing: 6) {
                    AnimeEyeView(
                        eyeType: state.eyeCombo.leftEye,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: false
                    )
                    .frame(width: 48, height: 32)

                    AnimeEyeView(
                        eyeType: state.eyeCombo.rightEye,
                        mood: state.mood,
                        gazeX: state.gazeX,
                        gazeY: state.gazeY,
                        blinkAmount: state.blinkAmount,
                        isRightEye: true
                    )
                    .frame(width: 48, height: 32)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(state.title.isEmpty ? "RIO" : state.title)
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
                    .font(.system(size: 21, weight: .heavy, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                }

                Text(state.subtitle.isEmpty ? "@Rioysl" : state.subtitle)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            VStack(spacing: 6) {
                Button(intent: TriggerEyeActionIntent(action: "glance")) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 28)
                        .background(RoundedRectangle(cornerRadius: 10).fill(state.theme.highlightColor.opacity(0.38)))
                }
                .buttonStyle(.plain)

                Button(intent: TriggerEyeActionIntent(action: "mood")) {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(width: 34, height: 28)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.14)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}