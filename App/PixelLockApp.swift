import SwiftUI
import PhotosUI
import WidgetKit
import ActivityKit
import Combine
import UIKit

@main
struct PixelLockProApp: App {
    @State private var selectedTab = 0

    init() {
        Task { @MainActor in
            _ = UniversalLyricManager.shared
        }
    }

    private var currentAccent: Color {
        switch selectedTab {
        case 0: return CyberPalette.crimson
        case 1: return CyberPalette.neonGreen
        case 2: return CyberPalette.cyan
        default: return CyberPalette.violet
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                CyberBackgroundView(accent: currentAccent)

                TabView(selection: $selectedTab) {
                    LiveStudioView()
                        .tabItem {
                            Label("Song Nhãn", systemImage: "eye.fill")
                        }
                        .tag(0)

                    SpotifyLyricsView()
                        .tabItem {
                            Label("Lyric", systemImage: "music.note.list")
                        }
                        .tag(1)

                    SystemCoreView()
                        .tabItem {
                            Label("RIO Core", systemImage: "terminal.fill")
                        }
                        .tag(2)

                    ContentView()
                        .tabItem {
                            Label("Tiện ích", systemImage: "square.grid.2x2.fill")
                        }
                        .tag(3)
                }
                .tint(currentAccent)
                .preferredColorScheme(.dark)
            }
            .onOpenURL { url in
                SpotifyLyricsManager.shared.handleCallbackURL(url)
                selectedTab = 1
            }
        }
    }
}

// MARK: - Tab 1: Song Nhãn Anime & Dynamic Island

struct LiveStudioView: View {
    @State private var eyeCombo: AnimeEyeCombo = .sasukeDual
    @State private var mood: EyeMood = .glare
    @State private var gazeX: Double = 0.0
    @State private var gazeY: Double = 0.0
    @State private var blinkAmount: Double = 0.0
    @State private var stepCounter: Int = 0
    @State private var autoLifePreview: Bool = true

    @State private var compactMode: IslandCompactMode = .dualEyes
    @State private var theme: LiveThemeStyle = .crimson
    @State private var titleText: String = "RIO"
    @State private var subtitleText: String = "@Rioysl • Song Nhãn"
    @State private var showSecondsClock: Bool = true
    @State private var showColorPhoto: Bool = false

    @State private var photoPickerItem: PhotosPickerItem?
    @State private var livePhoto: UIImage?
    @State private var statusMessage: String = ""

    private let autoLifeTimer = Timer.publish(every: 2.8, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    CyberCard(accent: eyeCombo.glowColor) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(LinearGradient(colors: [CyberPalette.crimson, CyberPalette.violet], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 46, height: 46)
                                Text("R")
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("RIO OS v5.2")
                                    .font(.system(size: 17, weight: .black, design: .rounded))
                                Text("Engineered by RIO • @Rioysl")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                            Spacer()
                            Label("LIVE", systemImage: "waveform.path.ecg")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(CyberPalette.neonGreen)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(CyberPalette.neonGreen.opacity(0.16)))
                        }
                    }

                    CyberSectionHeader(title: "Dynamic Island & Song Nhãn", badge: "120FPS", accent: eyeCombo.glowColor)

                    CyberCard(accent: eyeCombo.glowColor, padding: 12) {
                        VStack(spacing: 14) {
                            HStack(spacing: 8) {
                                AnimeEyeView(eyeType: eyeCombo.leftEye, mood: mood, gazeX: gazeX, gazeY: gazeY, blinkAmount: blinkAmount, isRightEye: false)
                                    .frame(width: 32, height: 21)
                                Spacer()
                                if compactMode == .dualEyes {
                                    AnimeEyeView(eyeType: eyeCombo.rightEye, mood: mood, gazeX: gazeX, gazeY: gazeY, blinkAmount: blinkAmount, isRightEye: true)
                                        .frame(width: 32, height: 21)
                                } else {
                                    let range = SharedStore.todayClockRange()
                                    Text(timerInterval: range.start...range.end, pauseTime: nil, countsDown: false, showsHours: true)
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .monospacedDigit()
                                        .foregroundStyle(theme.highlightColor)
                                }
                            }
                            .padding(.horizontal, 12)
                            .frame(width: 192, height: 38)
                            .background(Capsule().fill(Color.black))
                            .overlay(Capsule().stroke(eyeCombo.glowColor.opacity(0.65), lineWidth: 1.2))
                            .shadow(color: eyeCombo.glowColor.opacity(0.35), radius: 10)
                            .frame(maxWidth: .infinity)

                            GeometryReader { geo in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.black.opacity(0.92))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(eyeCombo.glowColor.opacity(0.35), lineWidth: 1)
                                        )

                                    Circle().fill(Color.orange.opacity(0.75)).frame(width: 3, height: 3).offset(x: -115, y: -32)
                                    Circle().fill(Color.red.opacity(0.85)).frame(width: 2.5, height: 2.5).offset(x: 118, y: -22)
                                    Circle().fill(Color.orange.opacity(0.6)).frame(width: 2.5, height: 2.5).offset(x: 14, y: 38)

                                    HStack(spacing: 24) {
                                        AnimeEyeView(eyeType: eyeCombo.leftEye, mood: mood, gazeX: gazeX, gazeY: gazeY, blinkAmount: blinkAmount, isRightEye: false)
                                            .frame(width: 110, height: 72)
                                        AnimeEyeView(eyeType: eyeCombo.rightEye, mood: mood, gazeX: gazeX, gazeY: gazeY, blinkAmount: blinkAmount, isRightEye: true)
                                            .frame(width: 110, height: 72)
                                    }
                                }
                                .contentShape(Rectangle())
                                .highPriorityGesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            let nx = ((value.location.x / max(geo.size.width, 1)) - 0.5) * 2.2
                                            let ny = ((value.location.y / max(geo.size.height, 1)) - 0.5) * 2.2
                                            gazeX = min(max(nx, -1.0), 1.0)
                                            gazeY = min(max(ny, -1.0), 1.0)
                                        }
                                        .onEnded { _ in
                                            updateRunningActivity()
                                        }
                                )
                            }
                            .frame(height: 126)

                            HStack(spacing: 8) {
                                quickGazeButton("Trái", icon: "arrow.left") { setGaze(-0.85, 0.0) }
                                quickGazeButton("Lên", icon: "arrow.up") { setGaze(0.0, -0.76) }
                                quickGazeButton("Chớp", icon: "eye.slash") { performBlinkAndGlance(randomMove: false) }
                                quickGazeButton("Xuống", icon: "arrow.down") { setGaze(0.0, 0.70) }
                                quickGazeButton("Phải", icon: "arrow.right") { setGaze(0.85, 0.0) }
                            }
                        }
                    }

                    CyberSectionHeader(title: "Bộ mắt & Biểu cảm", badge: eyeCombo.rawValue, accent: eyeCombo.glowColor)

                    CyberCard(accent: eyeCombo.glowColor) {
                        VStack(spacing: 12) {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(AnimeEyeCombo.allCases) { item in
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                                                eyeCombo = item
                                            }
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            performBlinkAndGlance(randomMove: false)
                                        } label: {
                                            VStack(spacing: 6) {
                                                HStack(spacing: 4) {
                                                    AnimeEyeView(eyeType: item.leftEye, mood: .glare, gazeX: 0, gazeY: 0, blinkAmount: 0, isRightEye: false)
                                                        .frame(width: 34, height: 22)
                                                    AnimeEyeView(eyeType: item.rightEye, mood: .glare, gazeX: 0, gazeY: 0, blinkAmount: 0, isRightEye: true)
                                                        .frame(width: 34, height: 22)
                                                }
                                                Text(item.rawValue)
                                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                                    .foregroundStyle(.white)
                                            }
                                            .frame(width: 98, height: 68)
                                            .background(
                                                RoundedRectangle(cornerRadius: 14)
                                                    .fill(eyeCombo == item ? item.glowColor.opacity(0.28) : Color.white.opacity(0.06))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 14)
                                                            .stroke(eyeCombo == item ? item.glowColor : Color.clear, lineWidth: 1.2)
                                                    )
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(EyeMood.allCases) { item in
                                        Button {
                                            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                                mood = item
                                            }
                                            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                                            updateRunningActivity()
                                        } label: {
                                            Label(item.rawValue, systemImage: item.icon)
                                                .font(.caption.weight(.bold))
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 7)
                                                .background(Capsule().fill(mood == item ? eyeCombo.glowColor : Color.white.opacity(0.10)))
                                                .foregroundStyle(.white)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            Toggle("Tự chớp & liếc tự nhiên trong phòng thử", isOn: $autoLifePreview)
                                .font(.subheadline)
                                .tint(eyeCombo.glowColor)
                        }
                    }

                    CyberSectionHeader(title: "Cấu hình Dynamic & Ảnh màu", badge: "LIVE KIT", accent: eyeCombo.glowColor)

                    CyberCard(accent: eyeCombo.glowColor) {
                        VStack(spacing: 12) {
                            HStack {
                                Text("Dynamic thu gọn").font(.subheadline)
                                Spacer()
                                Picker("", selection: $compactMode) {
                                    ForEach(IslandCompactMode.allCases) { mode in
                                        Text(mode.rawValue).tag(mode)
                                    }
                                }
                                .tint(eyeCombo.glowColor)
                            }

                            Divider().overlay(Color.white.opacity(0.1))

                            HStack {
                                Text("Tông màu thẻ Live").font(.subheadline)
                                Spacer()
                                Picker("", selection: $theme) {
                                    ForEach(LiveThemeStyle.allCases) { item in
                                        Text(item.rawValue).tag(item)
                                    }
                                }
                                .tint(eyeCombo.glowColor)
                            }

                            Divider().overlay(Color.white.opacity(0.1))

                            Toggle("Đồng hồ đếm giây thực tế (HH:MM:SS)", isOn: $showSecondsClock)
                                .font(.subheadline)
                                .tint(eyeCombo.glowColor)

                            Toggle("Gắn ảnh màu ở Màn hình khóa", isOn: $showColorPhoto)
                                .font(.subheadline)
                                .tint(eyeCombo.glowColor)

                            if showColorPhoto {
                                PhotosPicker(selection: $photoPickerItem, matching: .images) {
                                    HStack {
                                        Image(systemName: "photo.fill.on.rectangle.fill")
                                        Text(livePhoto == nil ? "Chọn ảnh màu từ Thư viện" : "Đổi ảnh màu khác")
                                            .fontWeight(.semibold)
                                        Spacer()
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(eyeCombo.glowColor)
                                    .padding(10)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(eyeCombo.glowColor.opacity(0.14)))
                                }
                            }

                            TextField("Tiêu đề thẻ (ví dụ: RIO)", text: $titleText)
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))

                            TextField("Phụ đề (@Rioysl)", text: $subtitleText)
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))
                        }
                    }

                    VStack(spacing: 10) {
                        Button(action: startOrUpdateEyeActivity) {
                            Label("Bật / Cập nhật Song Nhãn lên Island", systemImage: "bolt.fill")
                        }
                        .buttonStyle(CyberPrimaryButtonStyle(accent: eyeCombo.glowColor))

                        Button(action: stopLiveActivity) {
                            Label("Tắt Live Activity", systemImage: "xmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white.opacity(0.75))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        if !statusMessage.isEmpty {
                            Text(statusMessage)
                                .font(.caption.monospaced())
                                .foregroundStyle(CyberPalette.neonGreen)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 4)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("RIO Dynamic")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { livePhoto = SharedStore.loadLivePhoto() }
            .onReceive(autoLifeTimer) { _ in
                guard autoLifePreview else { return }
                performBlinkAndGlance(randomMove: true, pushToIsland: false)
            }
            .onChange(of: photoPickerItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            livePhoto = img
                            showColorPhoto = true
                            SharedStore.saveLivePhoto(img)
                        }
                    }
                }
            }
        }
    }

    private func quickGazeButton(_ label: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.caption.weight(.bold))
                Text(label).font(.system(size: 10, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.09)))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private func setGaze(_ x: Double, _ y: Double) {
        withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
            gazeX = x; gazeY = y
        }
        stepCounter += 1
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        updateRunningActivity()
    }

    private func performBlinkAndGlance(randomMove: Bool, pushToIsland: Bool = true) {
        Task { @MainActor in
            withAnimation(.easeIn(duration: 0.08)) { blinkAmount = 1.0 }
            if pushToIsland { updateRunningActivity() }
            try? await Task.sleep(nanoseconds: 110_000_000)
            if randomMove {
                let target = SharedStore.nextRandomGaze(avoiding: gazeX, currentY: gazeY)
                gazeX = target.0; gazeY = target.1
            }
            withAnimation(.easeOut(duration: 0.11)) { blinkAmount = 0.0 }
            stepCounter += 1
            if pushToIsland { updateRunningActivity() }
        }
    }

    private func currentState() -> PixelLiveAttributes.ContentState {
        let range = SharedStore.todayClockRange()
        let uni = UniversalLyricManager.shared
        return PixelLiveAttributes.ContentState(
            mode: .animeEyes,
            eyeCombo: eyeCombo,
            mood: mood,
            gazeX: gazeX,
            gazeY: gazeY,
            blinkAmount: blinkAmount,
            stepCounter: stepCounter,
            title: titleText,
            subtitle: subtitleText,
            showSecondsClock: showSecondsClock,
            showColorPhoto: showColorPhoto,
            compactMode: compactMode,
            theme: theme,
            clockStart: range.start,
            clockEnd: range.end,
            trackTitle: uni.trackTitle,
            artistName: uni.artistName,
            currentLyric: uni.currentLyric,
            nextLyric: uni.nextLyric,
            isPlaying: uni.isPlaying,
            trackStart: Date(),
            trackEnd: Date().addingTimeInterval(180),
            hasAlbumArt: (uni.coverImage != nil)
        )
    }

    private func startOrUpdateEyeActivity() {
        if let img = livePhoto { SharedStore.saveLivePhoto(img) }
        let state = currentState()
        let existing = Activity<PixelLiveAttributes>.activities

        if !existing.isEmpty {
            Task {
                for act in existing {
                    await act.update(ActivityContent(state: state, staleDate: nil))
                }
                await MainActor.run {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    statusMessage = "✓ Đã cập nhật Song Nhãn lên Dynamic Island."
                }
            }
            return
        }

        do {
            _ = try Activity.request(
                attributes: PixelLiveAttributes(createdAt: Date()),
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            statusMessage = "✓ Đã bật Song Nhãn RIO trên Dynamic Island!"
        } catch {
            statusMessage = "Lỗi bật Live Activity: \(error.localizedDescription)"
        }
    }

    private func updateRunningActivity() {
        let existing = Activity<PixelLiveAttributes>.activities
        guard !existing.isEmpty else { return }
        let state = currentState()
        Task {
            for act in existing {
                await act.update(ActivityContent(state: state, staleDate: nil))
            }
        }
    }

    private func stopLiveActivity() {
        Task {
            for act in Activity<PixelLiveAttributes>.activities {
                await act.end(nil, dismissalPolicy: .immediate)
            }
            await MainActor.run {
                statusMessage = "Đã tắt Live Activity."
            }
        }
    }
}

// MARK: - Tab 2: Lyric Hub (Tự do cho Spotify Free & YouTube + Spotify Premium API)

struct SpotifyLyricsView: View {
    @State private var lyricSourceTab = 0 // 0 = Universal Free/YouTube, 1 = Spotify Premium API
    @ObservedObject private var uni = UniversalLyricManager.shared
    @ObservedObject private var spotify = SpotifyLyricsManager.shared

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    Picker("Chế độ Lyric", selection: $lyricSourceTab) {
                        Text("Spotify Free & YouTube").tag(0)
                        Text("Spotify Premium API").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if lyricSourceTab == 0 {
                        universalLyricSection
                    } else {
                        spotifyPremiumSection
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("RIO Lyric Hub")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: Chế độ 1 — Universal Lyric (Miễn phí cho Spotify Free, YouTube, SoundCloud...)

    @ViewBuilder
    private var universalLyricSection: some View {
        CyberSectionHeader(
            title: "Dynamic Island Lyric (Free / YT)",
            badge: uni.isPlaying ? "PLAYING" : "READY",
            accent: CyberPalette.neonGreen
        )

        CyberCard(accent: CyberPalette.neonGreen) {
            VStack(spacing: 12) {
                // Mô phỏng Dynamic Island
                HStack(spacing: 8) {
                    if let img = uni.coverImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 22, height: 22)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    } else {
                        Image(systemName: "music.note")
                            .font(.caption.bold())
                            .foregroundStyle(CyberPalette.neonGreen)
                    }
                    Spacer()
                    Text(uni.currentLyric)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(CyberPalette.neonGreen)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .frame(width: 236, height: 36)
                .background(Capsule().fill(Color.black))
                .overlay(Capsule().stroke(CyberPalette.neonGreen.opacity(0.65), lineWidth: 1))
                .frame(maxWidth: .infinity)

                // Thẻ bài hát đang phát
                HStack(spacing: 12) {
                    if let img = uni.coverImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14).fill(CyberPalette.neonGreen.opacity(0.16))
                            Image(systemName: "music.mic")
                                .font(.title2)
                                .foregroundStyle(CyberPalette.neonGreen)
                        }
                        .frame(width: 60, height: 60)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(uni.trackTitle)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(uni.currentLyric)
                            .font(.callout.weight(.heavy))
                            .foregroundStyle(CyberPalette.neonGreen)
                            .lineLimit(2)
                        Text(uni.nextLyric)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.78)))

                // Thanh tua thời gian + nút căn nhịp nhanh
                if !uni.lines.isEmpty {
                    VStack(spacing: 6) {
                        Slider(
                            value: Binding(
                                get: { uni.currentTime },
                                set: { uni.seek(to: $0) }
                            ),
                            in: 0...max(uni.duration, 10)
                        )
                        .tint(CyberPalette.neonGreen)

                        HStack {
                            Text(UniversalLyricManager.formatTime(uni.currentTime))
                            Spacer()
                            Text(UniversalLyricManager.formatTime(uni.duration))
                        }
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.7))

                        HStack(spacing: 8) {
                            Button { uni.nudge(by: -1.0) } label: {
                                Label("-1s", systemImage: "gobackward")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)

                            Button { uni.togglePlayPause() } label: {
                                Label(uni.isPlaying ? "Tạm dừng" : "Chạy Lyric", systemImage: uni.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(CyberPalette.neonGreen))
                                    .foregroundStyle(.black)
                            }
                            .buttonStyle(.plain)

                            Button { uni.nudge(by: 1.0) } label: {
                                Label("+1s", systemImage: "goforward")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }

        // Ô tìm bài hát hoặc dán link Spotify Free / YouTube
        CyberSectionHeader(title: "Tự tìm bài / Dán link Spotify & YouTube", badge: "100% FREE", accent: CyberPalette.cyan)

        CyberCard(accent: CyberPalette.cyan) {
            VStack(spacing: 10) {
                TextField("Tên bài hát hoặc dán link Spotify / YouTube...", text: $uni.searchQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                    .onSubmit {
                        Task { await uni.searchFromInput(uni.searchQuery) }
                    }

                HStack(spacing: 8) {
                    Button {
                        Task { await uni.searchFromInput(uni.searchQuery) }
                    } label: {
                        if uni.isSearching {
                            ProgressView().tint(.white)
                        } else {
                            Label("Tìm lời bài hát", systemImage: "magnifyingglass")
                        }
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(accent: CyberPalette.neonGreen))

                    Button {
                        uni.pasteAndAutoDetect()
                    } label: {
                        Label("Dán link", systemImage: "link.badge.plus")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(CyberPalette.cyan)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(CyberPalette.cyan.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }

                Toggle("Chạy nền liên tục (không làm tắt nhạc Spotify/YT)", isOn: $uni.keepAliveInBackground)
                    .font(.caption)
                    .tint(CyberPalette.neonGreen)

                HStack(spacing: 8) {
                    Button {
                        uni.openExternalApp(scheme: "spotify://", fallbackWeb: "https://open.spotify.com")
                    } label: {
                        Label("Mở Spotify", systemImage: "waveform.circle.fill")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(CyberPalette.neonGreen.opacity(0.18)))
                            .foregroundStyle(CyberPalette.neonGreen)
                    }
                    .buttonStyle(.plain)

                    Button {
                        uni.openExternalApp(scheme: "youtube://", fallbackWeb: "https://m.youtube.com")
                    } label: {
                        Label("Mở YouTube", systemImage: "play.rectangle.fill")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(CyberPalette.crimson.opacity(0.20)))
                            .foregroundStyle(CyberPalette.crimson)
                    }
                    .buttonStyle(.plain)

                    Button {
                        uni.stopLiveActivity()
                    } label: {
                        Label("Tắt", systemImage: "xmark.circle")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.10)))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                }

                Text(uni.statusMessage)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(CyberPalette.cyan)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        // Kết quả tìm kiếm bài hát
        if !uni.searchResults.isEmpty {
            CyberSectionHeader(title: "Chọn đúng bản khớp nhịp", badge: "\(uni.searchResults.count) BẢN", accent: CyberPalette.neonGreen)

            CyberCard(accent: CyberPalette.neonGreen, padding: 10) {
                VStack(spacing: 8) {
                    ForEach(uni.searchResults.prefix(8)) { item in
                        Button {
                            uni.selectCandidate(item)
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.trackName)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text("\(item.artistName) • \(UniversalLyricManager.formatTime(item.duration))")
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                                Spacer()
                                Text(item.hasSyncedTimestamps ? "SYNC" : "TEXT")
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .foregroundStyle(item.hasSyncedTimestamps ? .black : .white)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(item.hasSyncedTimestamps ? CyberPalette.neonGreen : Color.white.opacity(0.2)))
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        // Bảng lời Tap-to-Sync (chạm câu nào nhảy đúng câu đó)
        if !uni.lines.isEmpty {
            CyberSectionHeader(title: "Chạm vào câu đang hát để khớp nhịp", badge: "\(uni.lines.count) CÂU", accent: CyberPalette.violet)

            CyberCard(accent: CyberPalette.violet, padding: 10) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 6) {
                            ForEach(Array(uni.lines.enumerated()), id: \.element.id) { idx, line in
                                let isActive = (idx == uni.activeLineIndex)
                                Button {
                                    uni.jumpToLine(line)
                                } label: {
                                    HStack(alignment: .top, spacing: 8) {
                                        Text(UniversalLyricManager.formatTime(line.time))
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isActive ? CyberPalette.neonGreen : .white.opacity(0.45))
                                            .frame(width: 38, alignment: .leading)

                                        Text(line.text)
                                            .font(.system(size: isActive ? 14 : 12, weight: isActive ? .heavy : .regular, design: .rounded))
                                            .foregroundStyle(isActive ? CyberPalette.neonGreen : .white.opacity(0.75))
                                            .multilineTextAlignment(.leading)

                                        Spacer(minLength: 0)
                                    }
                                    .padding(.vertical, 6)
                                    .padding(.horizontal, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(isActive ? CyberPalette.neonGreen.opacity(0.15) : Color.clear)
                                    )
                                }
                                .buttonStyle(.plain)
                                .id(idx)
                            }
                        }
                    }
                    .frame(height: 220)
                    .onChange(of: uni.activeLineIndex) { _, newIdx in
                        withAnimation(.easeInOut(duration: 0.25)) {
                            proxy.scrollTo(newIdx, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    // MARK: Chế độ 2 — Spotify Premium Web API (giữ nguyên từ v5.1)

    @ViewBuilder
    private var spotifyPremiumSection: some View {
        CyberSectionHeader(
            title: "Spotify Web API (Yêu cầu chủ App Premium)",
            badge: spotify.isAuthorized ? spotify.accountProduct : "OFFLINE",
            accent: CyberPalette.neonGreen
        )

        CyberCard(accent: CyberPalette.neonGreen) {
            VStack(spacing: 12) {
                TextField("Dán Spotify Client ID (32 ký tự)", text: $spotify.clientID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 13, design: .monospaced))
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))

                Button {
                    spotify.authorizeExternally()
                } label: {
                    Label(
                        spotify.isAuthorized ? "Xóa phiên cũ & Ủy quyền lại qua Safari" : "Ủy quyền qua Safari / Spotify",
                        systemImage: "arrow.up.forward.app.fill"
                    )
                }
                .buttonStyle(CyberPrimaryButtonStyle(accent: CyberPalette.neonGreen))

                Toggle("Bật đồng bộ tự động Spotify Premium", isOn: Binding(
                    get: { spotify.isSyncing },
                    set: { spotify.toggleLyricsMode(enabled: $0) }
                ))
                .font(.subheadline.weight(.semibold))
                .tint(CyberPalette.neonGreen)

                HStack(spacing: 8) {
                    Button {
                        Task { await spotify.runFullDiagnostic() }
                    } label: {
                        Label("Chẩn đoán", systemImage: "stethoscope")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(CyberPalette.cyan.opacity(0.22)))
                            .foregroundStyle(CyberPalette.cyan)
                    }
                    .buttonStyle(.plain)

                    Button {
                        spotify.copyLogsToClipboard()
                    } label: {
                        Label("Copy Log", systemImage: "doc.on.doc")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.10)))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(spotify.debugLogs.prefix(6).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(line.contains("❌") || line.contains("403") ? CyberPalette.crimson : .white.opacity(0.82))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.75)))
            }
        }
    }
}

// MARK: - Tab 3: RIO Core

struct SystemCoreView: View {
    @ObservedObject private var core = SystemCoreManager.shared
    @State private var quickCommand: String = ""
    private let refreshTimer = Timer.publish(every: 3.0, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    CyberSectionHeader(title: "Giám sát phần cứng iOS", badge: "REALTIME", accent: CyberPalette.cyan)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        metricTile(
                            title: "BỘ NHỚ RAM",
                            value: String(format: "%.2f GB", core.metrics.ramUsedGB),
                            sub: String(format: "Tổng %.1f GB (%.0f%%)", core.metrics.ramTotalGB, core.metrics.ramRatio * 100),
                            progress: core.metrics.ramRatio,
                            color: CyberPalette.cyan
                        )
                        metricTile(
                            title: "BỘ NHỚ TRONG",
                            value: String(format: "%.1f GB", core.metrics.storageFreeGB),
                            sub: String(format: "Còn trống / %.0f GB", core.metrics.storageTotalGB),
                            progress: core.metrics.storageRatio,
                            color: CyberPalette.violet
                        )
                        metricTile(
                            title: "NHIỆT ĐỘ & CPU",
                            value: core.metrics.thermalText,
                            sub: "\(core.metrics.cpuCores) nhân • Up \(core.metrics.uptimeText)",
                            progress: core.metrics.lowPowerMode ? 0.35 : 0.78,
                            color: core.metrics.thermalColor
                        )
                        metricTile(
                            title: "PIN & MẠNG",
                            value: "\(core.metrics.batteryPercent)% • \(core.metrics.networkType)",
                            sub: "IP: \(core.metrics.localIP)",
                            progress: Double(core.metrics.batteryPercent) / 100.0,
                            color: CyberPalette.neonGreen
                        )
                    }

                    CyberCard(accent: CyberPalette.cyan) {
                        HStack(spacing: 10) {
                            Button {
                                core.flushSystemCache()
                            } label: {
                                Label("Dọn Cache & Nạp Widget", systemImage: "bolt.shield.fill")
                            }
                            .buttonStyle(CyberPrimaryButtonStyle(accent: CyberPalette.cyan))

                            Button {
                                core.refreshMetrics()
                                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                            } label: {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(width: 48, height: 46)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.12)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    CyberSectionHeader(title: "RIO Code Runner & Terminal", badge: "JSC ENGINE", accent: CyberPalette.neonGreen)

                    CyberCard(accent: CyberPalette.neonGreen) {
                        VStack(alignment: .leading, spacing: 10) {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    presetChip("sysinfo") { core.executeInput("sysinfo") }
                                    presetChip("net") { core.executeInput("net") }
                                    presetChip("bench") { core.executeInput("bench") }
                                    presetChip("spotify") { core.executeInput("spotify") }
                                    presetChip("flush") { core.executeInput("flush") }
                                    presetChip("clear") { core.executeInput("clear") }
                                }
                            }

                            TextEditor(text: $core.codeInput)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(CyberPalette.neonGreen)
                                .scrollContentBackground(.hidden)
                                .frame(height: 118)
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.85)))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(CyberPalette.neonGreen.opacity(0.35), lineWidth: 1))

                            HStack(spacing: 8) {
                                Button {
                                    core.executeInput(core.codeInput)
                                } label: {
                                    Label("CHẠY CODE JS", systemImage: "play.fill")
                                }
                                .buttonStyle(CyberPrimaryButtonStyle(accent: CyberPalette.neonGreen))

                                Button {
                                    core.codeInput = ""
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.white.opacity(0.8))
                                        .frame(width: 46, height: 46)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.10)))
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 8) {
                                TextField("Gõ lệnh nhanh (vd: help, sysinfo, 2**16)...", text: $quickCommand)
                                    .font(.system(size: 12, design: .monospaced))
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(9)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
                                    .onSubmit {
                                        core.executeInput(quickCommand)
                                        quickCommand = ""
                                    }

                                Button("Gửi") {
                                    core.executeInput(quickCommand)
                                    quickCommand = ""
                                }
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(RoundedRectangle(cornerRadius: 10).fill(CyberPalette.cyan.opacity(0.25)))
                                .foregroundStyle(CyberPalette.cyan)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(Array(core.terminalOutput.suffix(10).enumerated()), id: \.offset) { _, line in
                                    Text(line)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(line.contains("ERROR") ? CyberPalette.crimson : CyberPalette.neonGreen.opacity(0.92))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.88)))
                        }
                    }

                    Text("RIO OS v5.2 • Core System by RIO (@Rioysl)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 8)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("RIO Core")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { core.refreshMetrics() }
            .onReceive(refreshTimer) { _ in core.refreshMetrics() }
        }
    }

    private func metricTile(title: String, value: String, sub: String, progress: Double, color: Color) -> some View {
        CyberCard(accent: color, padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(color)
                Text(value)
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(sub)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(color)
                            .frame(width: geo.size.width * CGFloat(min(max(progress, 0.04), 1.0)))
                            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: progress)
                    }
                }
                .frame(height: 5)
            }
        }
    }

    private func presetChip(_ cmd: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("$ \(cmd)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(CyberPalette.cyan)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(CyberPalette.cyan.opacity(0.15)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tab 4: Tiện ích Màn hình chính & Màn hình khóa

struct ContentView: View {
    @State private var config = WidgetConfig()
    @State private var pickerItem: PhotosPickerItem?
    @State private var customUIImage: UIImage?
    @State private var showStudio = false
    @State private var lastSyncText = ""
    @State private var resolvedGroup: String? = SharedStore.resolvedAppGroupID

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    CyberSectionHeader(title: "Xem trước Tiện ích RIO", badge: resolvedGroup != nil ? "SYNC OK" : "DIRECT", accent: CyberPalette.violet)

                    CyberCard(accent: CyberPalette.violet) {
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.86))
                                    lockRectangularPreview
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 8)
                                }
                                .frame(height: 82)
                                .clipped()

                                ZStack {
                                    Circle().fill(Color.black.opacity(0.86))
                                    if config.showCircularRing {
                                        Circle().stroke(.white.opacity(0.2), lineWidth: 3.5).padding(4)
                                        Circle()
                                            .trim(from: 0, to: SharedStore.dayProgress(for: Date()))
                                            .stroke(.white, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                                            .rotationEffect(.degrees(-90))
                                            .padding(4)
                                    }
                                    activeArtwork
                                        .foregroundStyle(.white)
                                        .padding(16)
                                        .scaleEffect(config.scale)
                                }
                                .frame(width: 82, height: 82)
                                .clipped()
                            }

                            homeMediumPreview
                                .frame(height: 112)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }

                    CyberSectionHeader(title: "Nguồn hình trang trí", badge: config.artSource.rawValue, accent: CyberPalette.violet)

                    CyberCard(accent: CyberPalette.violet) {
                        VStack(spacing: 12) {
                            Picker("Nguồn hình", selection: $config.artSource) {
                                ForEach(ArtSource.allCases) { source in
                                    Text(source.rawValue).tag(source)
                                }
                            }
                            .pickerStyle(.segmented)

                            switch config.artSource {
                            case .preset:
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 10) {
                                        ForEach(PixelPreset.allCases) { item in
                                            Button {
                                                config.preset = item
                                            } label: {
                                                VStack(spacing: 6) {
                                                    PixelArtShape(grid: item.grid)
                                                        .fill(config.preset == item ? CyberPalette.violet : Color.white)
                                                        .frame(width: 34, height: 34)
                                                    Text(item.rawValue)
                                                        .font(.caption2)
                                                        .foregroundStyle(.white)
                                                }
                                                .frame(width: 68, height: 70)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .fill(config.preset == item ? CyberPalette.violet.opacity(0.26) : Color.white.opacity(0.07))
                                                )
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }

                                Button {
                                    config.customGrid = config.preset.grid
                                    config.artSource = .studio
                                    showStudio = true
                                } label: {
                                    Label("Chỉnh sửa mẫu này trong Xưởng vẽ 12×12", systemImage: "pencil.and.outline")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CyberPalette.violet)
                                }

                            case .studio:
                                HStack(spacing: 14) {
                                    PixelArtShape(grid: config.customGrid)
                                        .fill(Color.white)
                                        .frame(width: 54, height: 54)
                                        .padding(6)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.10)))

                                    Button {
                                        showStudio = true
                                    } label: {
                                        Label("Mở Xưởng vẽ Pixel 12×12", systemImage: "paintbrush.pointed.fill")
                                            .fontWeight(.bold)
                                            .foregroundStyle(CyberPalette.violet)
                                    }
                                    Spacer()
                                }

                            case .photo:
                                PhotosPicker(selection: $pickerItem, matching: .images) {
                                    Label(
                                        customUIImage == nil ? "Chọn ảnh PNG tách nền" : "Đổi ảnh PNG khác",
                                        systemImage: "photo.on.rectangle.angled"
                                    )
                                    .font(.subheadline.bold())
                                    .foregroundStyle(CyberPalette.violet)
                                }
                                Toggle("Giữ nét Pixel (không làm mờ)", isOn: $config.isPixelSharp).tint(CyberPalette.violet)
                                Toggle("Nét đơn sắc kính mờ", isOn: $config.isMonochrome).tint(CyberPalette.violet)
                            }
                        }
                    }

                    CyberSectionHeader(title: "Bố cục & Giao diện", badge: config.homeTheme.rawValue, accent: CyberPalette.violet)

                    CyberCard(accent: CyberPalette.violet) {
                        VStack(spacing: 12) {
                            Picker("Kiểu bố cục", selection: $config.layoutMode) {
                                ForEach(WidgetLayoutMode.allCases) { mode in
                                    Text(mode.rawValue).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)

                            HStack {
                                Text("Màu Màn hình chính").font(.subheadline)
                                Spacer()
                                Picker("", selection: $config.homeTheme) {
                                    ForEach(HomeTheme.allCases) { theme in
                                        Text(theme.rawValue).tag(theme)
                                    }
                                }
                                .tint(CyberPalette.violet)
                            }

                            if config.layoutMode != .fullArt {
                                TextField("Tiêu đề (ví dụ: RIO)", text: $config.titleText)
                                    .padding(10)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))
                                Toggle("Tự đổi lời nhắn theo khung giờ", isOn: $config.autoTimeMood).tint(CyberPalette.violet)
                                if !config.autoTimeMood {
                                    TextField("Lời nhắn tùy chỉnh", text: $config.subtitleText)
                                        .padding(10)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))
                                }
                            }

                            if config.layoutMode == .hud {
                                Toggle("Đếm ngược ngày thay vì % ngày", isOn: $config.useCountdown).tint(CyberPalette.violet)
                                if config.useCountdown {
                                    DatePicker("Ngày đích", selection: $config.targetDate, displayedComponents: .date)
                                }
                            }

                            Toggle("Vòng tiến độ ở ô tròn", isOn: $config.showCircularRing).tint(CyberPalette.violet)
                            Toggle("Khung nền kính mờ (Màn khóa)", isOn: $config.showGlassFrame).tint(CyberPalette.violet)

                            VStack(alignment: .leading) {
                                Text("Độ phóng to hình: \(Int(config.scale * 100))%").font(.caption)
                                Slider(value: $config.scale, in: 0.65...1.35, step: 0.05).tint(CyberPalette.violet)
                            }
                        }
                    }

                    Button(action: applyToWidget) {
                        Label("Áp dụng lên Tiện ích ngay", systemImage: "sparkles")
                    }
                    .buttonStyle(CyberPrimaryButtonStyle(accent: CyberPalette.violet))

                    if !lastSyncText.isEmpty {
                        Text(lastSyncText)
                            .font(.caption.monospaced())
                            .foregroundStyle(CyberPalette.neonGreen)
                    }

                    Text("RIO Lock • Created by RIO (@Rioysl)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("Tiện ích RIO")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear(perform: loadSavedState)
            .sheet(isPresented: $showStudio) {
                PixelStudioSheet(grid: $config.customGrid)
            }
            .onChange(of: pickerItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            customUIImage = image
                            config.artSource = .photo
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var homeMediumPreview: some View {
        let now = Date()
        let mood = SharedStore.autoMood(for: now)
        let sub = config.autoTimeMood ? mood.text : config.subtitleText
        let progress = SharedStore.dayProgress(for: now)
        let theme = config.homeTheme

        ZStack {
            LinearGradient(colors: theme.backgroundColors, startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 14) {
                activeArtwork
                    .foregroundStyle(theme.foregroundColor)
                    .frame(width: 68, height: 68)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 14).fill(theme.cardTint))
                    .scaleEffect(config.scale)

                if config.layoutMode != .fullArt {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(config.titleText.isEmpty ? "RIO" : config.titleText)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.foregroundColor)
                            .lineLimit(1)

                        if config.layoutMode == .hud {
                            if config.useCountdown {
                                let days = SharedStore.daysRemaining(until: config.targetDate, from: now)
                                Text(days >= 0 ? "Còn \(days) ngày nữa" : "Đã qua \(-days) ngày")
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.secondaryColor)
                            } else {
                                Text("\(SharedStore.asciiBar(progress: progress)) \(Int(progress * 100))%")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(theme.secondaryColor)
                            }
                        }

                        Text(sub.isEmpty ? "@Rioysl" : sub)
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(theme.foregroundColor.opacity(0.85))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(14)
        }
    }

    @ViewBuilder
    private var lockRectangularPreview: some View {
        let now = Date()
        let mood = SharedStore.autoMood(for: now)
        let sub = config.autoTimeMood ? mood.text : config.subtitleText
        let progress = SharedStore.dayProgress(for: now)

        Group {
            switch config.layoutMode {
            case .fullArt:
                activeArtwork.frame(maxWidth: .infinity, maxHeight: .infinity).scaleEffect(config.scale)
            case .hud:
                HStack(spacing: 10) {
                    activeArtwork.frame(width: 42, height: 42).scaleEffect(config.scale)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(config.titleText.isEmpty ? "RIO" : config.titleText)
                            .font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(1)
                        if config.useCountdown {
                            let days = SharedStore.daysRemaining(until: config.targetDate, from: now)
                            Text(days >= 0 ? "Còn \(days) ngày nữa" : "Đã qua \(-days) ngày")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced)).lineLimit(1)
                        } else {
                            Text("\(SharedStore.asciiBar(progress: progress)) \(Int(progress * 100))%")
                                .font(.system(size: 10, weight: .medium, design: .monospaced)).lineLimit(1)
                        }
                        Text(sub).font(.system(size: 11, design: .rounded)).opacity(0.85).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
            case .quote:
                HStack(spacing: 10) {
                    activeArtwork.frame(width: 46, height: 46).scaleEffect(config.scale)
                    VStack(alignment: .leading, spacing: 2) {
                        if !config.titleText.isEmpty {
                            Text(config.titleText).font(.system(size: 13, weight: .bold, design: .rounded)).lineLimit(1)
                        }
                        Text(sub.isEmpty ? "@Rioysl" : sub).font(.system(size: 12, design: .rounded)).opacity(0.9).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(config.showGlassFrame ? 6 : 0)
        .background(RoundedRectangle(cornerRadius: 12).fill(config.showGlassFrame ? Color.white.opacity(0.14) : Color.clear))
    }

    @ViewBuilder
    private var activeArtwork: some View {
        switch config.artSource {
        case .preset:
            PixelArtShape(grid: config.preset.grid).fill(.primary)
        case .studio:
            PixelArtShape(grid: config.customGrid).fill(.primary)
        case .photo:
            if let img = customUIImage {
                Image(uiImage: img)
                    .renderingMode(config.isMonochrome ? .template : .original)
                    .interpolation(config.isPixelSharp ? .none : .high)
                    .resizable()
                    .scaledToFit()
            } else {
                PixelArtShape(grid: config.preset.grid).fill(.primary)
            }
        }
    }

    private func loadSavedState() {
        resolvedGroup = SharedStore.resolvedAppGroupID
        config = SharedStore.loadConfig()
        if config.titleText == "PIXEL LOCK" { config.titleText = "RIO" }
        customUIImage = SharedStore.loadImage()
    }

    private func applyToWidget() {
        SharedStore.saveConfig(config)
        if let img = customUIImage { SharedStore.saveImage(img) }
        WidgetCenter.shared.reloadTimelines(ofKind: "PixelLockWidget")
        WidgetCenter.shared.reloadAllTimelines()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let timeStr = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        lastSyncText = "✓ Đã đồng bộ RIO Widget lúc \(timeStr)."
    }
}

struct PixelStudioSheet: View {
    @Binding var grid: [String]
    @Environment(\.dismiss) private var dismiss

    @State private var matrix: [[Bool]] = Array(repeating: Array(repeating: false, count: 12), count: 12)
    @State private var history: [[[Bool]]] = []
    @State private var hasSavedStroke = false
    @State private var isEraser = false
    @State private var mirrorMode = false

    private let gridSize = 12

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Chạm hoặc kéo ngón tay để vẽ tranh Pixel 12×12")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let cell = side / CGFloat(gridSize)

                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.92))
                        VStack(spacing: 0) {
                            ForEach(0..<gridSize, id: \.self) { r in
                                HStack(spacing: 0) {
                                    ForEach(0..<gridSize, id: \.self) { c in
                                        Rectangle()
                                            .fill(matrix[r][c] ? Color.white : Color.clear)
                                            .border(Color.white.opacity(0.12), width: 0.5)
                                            .frame(width: cell, height: cell)
                                    }
                                }
                            }
                        }
                    }
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if !hasSavedStroke { pushHistory(); hasSavedStroke = true }
                                let col = Int(value.location.x / cell)
                                let row = Int(value.location.y / cell)
                                paint(row: row, col: col)
                            }
                            .onEnded { _ in hasSavedStroke = false }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    toolButton(title: "Vẽ", icon: "pencil", active: !isEraser) { isEraser = false }
                    toolButton(title: "Tẩy", icon: "eraser", active: isEraser) { isEraser = true }
                    toolButton(title: "Đối xứng", icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", active: mirrorMode) { mirrorMode.toggle() }
                }
                .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    Button("Hoàn tác") { if let prev = history.popLast() { matrix = prev } }
                        .buttonStyle(.bordered).disabled(history.isEmpty)
                    Button("Đảo nét") {
                        pushHistory()
                        for r in 0..<gridSize { for c in 0..<gridSize { matrix[r][c].toggle() } }
                    }
                    .buttonStyle(.bordered)
                    Button("Xóa hết", role: .destructive) {
                        pushHistory()
                        matrix = Array(repeating: Array(repeating: false, count: gridSize), count: gridSize)
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()
            }
            .padding(.top, 12)
            .navigationTitle("RIO Pixel Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu tranh") {
                        grid = matrix.map { row in String(row.map { $0 ? "#" : "." }) }
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear(perform: loadMatrix)
        }
    }

    private func pushHistory() {
        history.append(matrix)
        if history.count > 20 { history.removeFirst() }
    }

    private func toolButton(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.headline)
                Text(title).font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12).fill(active ? CyberPalette.violet : Color.secondary.opacity(0.15)))
            .foregroundStyle(active ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    private func paint(row: Int, col: Int) {
        guard row >= 0, row < gridSize, col >= 0, col < gridSize else { return }
        let value = !isEraser
        matrix[row][col] = value
        if mirrorMode { matrix[row][gridSize - 1 - col] = value }
    }

    private func loadMatrix() {
        var loaded = Array(repeating: Array(repeating: false, count: gridSize), count: gridSize)
        for r in 0..<min(gridSize, grid.count) {
            let chars = Array(grid[r])
            for c in 0..<min(gridSize, chars.count) {
                loaded[r][c] = (chars[c] == "#")
            }
        }
        matrix = loaded
    }
}