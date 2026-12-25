import SwiftUI
import PhotosUI
import WidgetKit
import ActivityKit
import Combine
import UIKit

@main
struct PixelLockProApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                ContentView()
                    .tabItem {
                        Label("Tiện ích", systemImage: "square.grid.2x2.fill")
                    }

                LiveStudioView()
                    .tabItem {
                        Label("Mắt 3D & Live", systemImage: "eye.fill")
                    }
            }
        }
    }
}

struct LiveStudioView: View {
    @State private var irisStyle: EyeIrisStyle = .amber
    @State private var mood: EyeMood = .normal
    @State private var gazeX: Double = 0.0
    @State private var gazeY: Double = 0.0
    @State private var blinkAmount: Double = 0.0
    @State private var stepCounter: Int = 0
    @State private var autoLifePreview: Bool = true
    @State private var syncAutoLifeToIsland: Bool = false

    @State private var compactMode: IslandCompactMode = .dualEyes
    @State private var theme: LiveThemeStyle = .obsidian
    @State private var titleText: String = "LIVING EYE 3D"
    @State private var subtitleText: String = "Chạm Dynamic Island để chớp & liếc"
    @State private var showSecondsClock: Bool = true
    @State private var showColorPhoto: Bool = false

    @State private var photoPickerItem: PhotosPickerItem?
    @State private var livePhoto: UIImage?
    @State private var statusMessage: String = ""

    private let autoLifeTimer = Timer.publish(every: 2.3, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Form {
                Section("Phòng thử Mắt 3D (di ngón tay để mắt liếc theo)") {
                    VStack(spacing: 14) {
                        // Mô phỏng viên thuốc Dynamic Island
                        HStack(spacing: 10) {
                            RealisticEye3DView(
                                irisStyle: irisStyle,
                                mood: mood,
                                gazeX: gazeX,
                                gazeY: gazeY,
                                blinkAmount: blinkAmount,
                                isRightEye: false
                            )
                            .frame(width: 30, height: 22)

                            Spacer()

                            if compactMode == .dualEyes {
                                RealisticEye3DView(
                                    irisStyle: irisStyle,
                                    mood: mood,
                                    gazeX: gazeX,
                                    gazeY: gazeY,
                                    blinkAmount: blinkAmount,
                                    isRightEye: true
                                )
                                .frame(width: 30, height: 22)
                            } else {
                                let range = SharedStore.todayClockRange()
                                Text(timerInterval: range.start...range.end, pauseTime: nil, countsDown: false, showsHours: true)
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.highlightColor)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(width: 176, height: 38)
                        .background(Capsule().fill(Color.black))
                        .overlay(Capsule().stroke(theme.highlightColor.opacity(0.45), lineWidth: 1))

                        // Sân khấu Mắt 3D cỡ lớn có cảm ứng theo dõi ngón tay
                        GeometryReader { geo in
                            ZStack {
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(
                                        RadialGradient(
                                            colors: [theme.backgroundTint.opacity(0.95), Color.black],
                                            center: .center,
                                            startRadius: 10,
                                            endRadius: 180
                                        )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 22)
                                            .stroke(theme.highlightColor.opacity(0.28), lineWidth: 1)
                                    )

                                HStack(spacing: 22) {
                                    RealisticEye3DView(
                                        irisStyle: irisStyle,
                                        mood: mood,
                                        gazeX: gazeX,
                                        gazeY: gazeY,
                                        blinkAmount: blinkAmount,
                                        isRightEye: false
                                    )
                                    .frame(width: 106, height: 78)

                                    RealisticEye3DView(
                                        irisStyle: irisStyle,
                                        mood: mood,
                                        gazeX: gazeX,
                                        gazeY: gazeY,
                                        blinkAmount: blinkAmount,
                                        isRightEye: true
                                    )
                                    .frame(width: 106, height: 78)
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
                        .frame(height: 124)

                        // Nút bấm nhanh hướng nhìn & chớp mắt
                        HStack(spacing: 8) {
                            quickGazeButton("Trái", icon: "arrow.left") { setGaze(-0.88, 0.0) }
                            quickGazeButton("Lên", icon: "arrow.up") { setGaze(0.0, -0.80) }
                            quickGazeButton("Chớp", icon: "eye.slash") { performBlinkAndGlance(randomMove: false) }
                            quickGazeButton("Xuống", icon: "arrow.down") { setGaze(0.0, 0.74) }
                            quickGazeButton("Phải", icon: "arrow.right") { setGaze(0.88, 0.0) }
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                }

                Section("1. Kiểu mống mắt & Biểu cảm 3D") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(EyeIrisStyle.allCases) { item in
                                Button {
                                    irisStyle = item
                                    performBlinkAndGlance(randomMove: false)
                                } label: {
                                    VStack(spacing: 6) {
                                        RealisticEye3DView(
                                            irisStyle: item,
                                            mood: .normal,
                                            gazeX: 0,
                                            gazeY: 0,
                                            blinkAmount: 0
                                        )
                                        .frame(width: 52, height: 38)
                                        Text(item.rawValue)
                                            .font(.caption2)
                                            .foregroundStyle(.primary)
                                    }
                                    .frame(width: 78, height: 74)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14)
                                            .fill(irisStyle == item ? item.midColor.opacity(0.22) : Color.secondary.opacity(0.10))
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(EyeMood.allCases) { item in
                                Button {
                                    mood = item
                                    updateRunningActivity()
                                } label: {
                                    Label(item.rawValue, systemImage: item.icon)
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(mood == item ? Color.accentColor : Color.secondary.opacity(0.14))
                                        )
                                        .foregroundStyle(mood == item ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Toggle("Tự chớp & liếc tự nhiên trong app", isOn: $autoLifePreview)
                    Toggle("Đẩy nhịp tự sống lên Island (khi mở app)", isOn: $syncAutoLifeToIsland)
                }

                Section("2. Dynamic Island, Ảnh màu & Đồng hồ giây") {
                    Picker("Kiểu Dynamic Island thu gọn", selection: $compactMode) {
                        ForEach(IslandCompactMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    Picker("Tông màu thẻ Live", selection: $theme) {
                        ForEach(LiveThemeStyle.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }

                    Toggle("Hiện đồng hồ đếm giây (HH:MM:SS)", isOn: $showSecondsClock)
                    Toggle("Gắn ảnh màu trên Màn hình khóa", isOn: $showColorPhoto)

                    if showColorPhoto {
                        PhotosPicker(selection: $photoPickerItem, matching: .images) {
                            Label(
                                livePhoto == nil ? "Chọn ảnh màu từ Thư viện" : "Đổi ảnh màu khác",
                                systemImage: "photo.fill.on.rectangle.fill"
                            )
                        }
                    }

                    TextField("Tiêu đề thẻ", text: $titleText)
                    TextField("Lời nhắn nhỏ", text: $subtitleText)
                }

                Section {
                    Button(action: startOrUpdateLiveActivity) {
                        HStack {
                            Spacer()
                            Label("Bật / Cập nhật Mắt 3D lên Island", systemImage: "bolt.circle.fill")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }

                    Button(role: .destructive, action: stopLiveActivity) {
                        HStack {
                            Spacer()
                            Label("Tắt Live Activity", systemImage: "xmark.circle")
                            Spacer()
                        }
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !ActivityAuthorizationInfo().areActivitiesEnabled {
                            Text("Hoạt động trực tiếp đang tắt — vào Cài đặt → PixelLock Pro → bật Hoạt động trực tiếp.")
                                .foregroundStyle(.orange)
                        }
                        if !statusMessage.isEmpty {
                            Text(statusMessage)
                                .foregroundStyle(.green)
                        }
                    }
                    .font(.caption)
                }
            }
            .navigationTitle("Mắt 3D & Live")
            .onAppear {
                livePhoto = SharedStore.loadLivePhoto()
            }
            .onReceive(autoLifeTimer) { _ in
                guard autoLifePreview else { return }
                performBlinkAndGlance(randomMove: true, pushToIsland: syncAutoLifeToIsland)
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
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                Text(label)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.14)))
            .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private func setGaze(_ x: Double, _ y: Double) {
        gazeX = x
        gazeY = y
        stepCounter += 1
        updateRunningActivity()
    }

    private func performBlinkAndGlance(randomMove: Bool, pushToIsland: Bool = true) {
        Task { @MainActor in
            blinkAmount = 1.0
            if pushToIsland {
                updateRunningActivity()
            }
            try? await Task.sleep(nanoseconds: 145_000_000)
            if randomMove {
                let target = SharedStore.nextRandomGaze(avoiding: gazeX, currentY: gazeY)
                gazeX = target.0
                gazeY = target.1
            }
            blinkAmount = 0.0
            stepCounter += 1
            if pushToIsland {
                updateRunningActivity()
            }
        }
    }

    private func currentState() -> PixelLiveAttributes.ContentState {
        let range = SharedStore.todayClockRange()
        return PixelLiveAttributes.ContentState(
            irisStyle: irisStyle,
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
            clockEnd: range.end
        )
    }

    private func startOrUpdateLiveActivity() {
        if let img = livePhoto {
            SharedStore.saveLivePhoto(img)
        }
        let state = currentState()
        let existing = Activity<PixelLiveAttributes>.activities

        if !existing.isEmpty {
            Task {
                for act in existing {
                    await act.update(ActivityContent(state: state, staleDate: nil))
                }
                await MainActor.run {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    statusMessage = "Đã cập nhật Mắt 3D lên Dynamic Island & Màn hình khóa!"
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
            statusMessage = "Đã bật Mắt 3D trên Dynamic Island! Nhấn giữ Dynamic Island để bấm Liếc & Đổi biểu cảm."
        } catch {
            statusMessage = "Không bật được: \(error.localizedDescription)"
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

struct ContentView: View {
    @State private var config = WidgetConfig()
    @State private var pickerItem: PhotosPickerItem?
    @State private var customUIImage: UIImage?
    @State private var showStudio = false
    @State private var lastSyncText = ""
    @State private var resolvedGroup: String? = SharedStore.resolvedAppGroupID

    var body: some View {
        NavigationStack {
            Form {
                Section("Xem trước Màn hình khóa & Màn hình chính") {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.black.opacity(0.88))
                                lockRectangularPreview
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                            }
                            .frame(height: 82)
                            .clipped()

                            ZStack {
                                Circle()
                                    .fill(Color.black.opacity(0.88))
                                if config.showCircularRing {
                                    Circle()
                                        .stroke(.white.opacity(0.2), lineWidth: 3.5)
                                        .padding(4)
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
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                }

                Section("1. Chọn hoặc tự vẽ hình") {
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
                                                .fill(config.preset == item ? Color.accentColor : Color.primary)
                                                .frame(width: 36, height: 36)
                                            Text(item.rawValue)
                                                .font(.caption2)
                                                .foregroundStyle(.primary)
                                        }
                                        .frame(width: 68, height: 72)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12)
                                                .fill(config.preset == item ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.1))
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }

                        Button {
                            config.customGrid = config.preset.grid
                            config.artSource = .studio
                            showStudio = true
                        } label: {
                            Label("Mở mẫu này trong Xưởng vẽ để sửa lại", systemImage: "pencil.and.outline")
                        }

                    case .studio:
                        HStack(spacing: 14) {
                            PixelArtShape(grid: config.customGrid)
                                .fill(Color.primary)
                                .frame(width: 54, height: 54)
                                .padding(6)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.12)))

                            Button {
                                showStudio = true
                            } label: {
                                Label("Mở Xưởng vẽ Pixel 12×12", systemImage: "paintbrush.pointed.fill")
                                    .fontWeight(.semibold)
                            }
                        }

                    case .photo:
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(
                                customUIImage == nil ? "Chọn ảnh PNG tách nền" : "Đổi ảnh PNG khác",
                                systemImage: "photo.on.rectangle.angled"
                            )
                        }
                        Toggle("Giữ nét Pixel (không làm mờ)", isOn: $config.isPixelSharp)
                        Toggle("Nét đơn sắc kính mờ", isOn: $config.isMonochrome)
                    }
                }

                Section("2. Bố cục & Màu sắc") {
                    Picker("Kiểu bố cục", selection: $config.layoutMode) {
                        ForEach(WidgetLayoutMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker("Màu Màn hình chính", selection: $config.homeTheme) {
                        ForEach(HomeTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }

                    if config.layoutMode != .fullArt {
                        TextField("Tiêu đề (tên bạn hoặc sự kiện)", text: $config.titleText)
                        Toggle("Tự đổi lời nhắn theo khung giờ", isOn: $config.autoTimeMood)
                        if !config.autoTimeMood {
                            TextField("Lời nhắn tùy chỉnh", text: $config.subtitleText)
                        }
                    }

                    if config.layoutMode == .hud {
                        Toggle("Đếm ngược ngày thay vì % ngày", isOn: $config.useCountdown)
                        if config.useCountdown {
                            DatePicker("Ngày đích", selection: $config.targetDate, displayedComponents: .date)
                        }
                    }

                    Toggle("Hiện vòng tiến độ ở ô tròn", isOn: $config.showCircularRing)
                    Toggle("Thêm khung nền kính mờ (Màn khóa)", isOn: $config.showGlassFrame)

                    VStack(alignment: .leading) {
                        Text("Độ phóng to hình: \(Int(config.scale * 100))%")
                            .font(.subheadline)
                        Slider(value: $config.scale, in: 0.65...1.35, step: 0.05)
                    }
                }

                Section {
                    Button(action: applyToWidget) {
                        HStack {
                            Spacer()
                            Label("Áp dụng lên Tiện ích ngay", systemImage: "sparkles")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 6) {
                        if let group = resolvedGroup {
                            Label("Đã kết nối đồng bộ Widget (\(group))", systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        } else {
                            Label("Chứng chỉ ký chưa bật App Group — hãy nhấn giữ tiện ích → Sửa tiện ích → chọn \"Chỉnh trực tiếp tại đây\".", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                        if !lastSyncText.isEmpty {
                            Text(lastSyncText)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                }
            }
            .navigationTitle("PixelLock Pro")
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
                        Text(config.titleText.isEmpty ? "PIXEL LOCK" : config.titleText)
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

                        Text(sub.isEmpty ? "Tự do sáng tạo" : sub)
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
                activeArtwork
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .scaleEffect(config.scale)
            case .hud:
                HStack(spacing: 10) {
                    activeArtwork
                        .frame(width: 42, height: 42)
                        .scaleEffect(config.scale)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(config.titleText.isEmpty ? "PIXEL LOCK" : config.titleText)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .lineLimit(1)
                        if config.useCountdown {
                            let days = SharedStore.daysRemaining(until: config.targetDate, from: now)
                            Text(days >= 0 ? "Còn \(days) ngày nữa" : "Đã qua \(-days) ngày")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .lineLimit(1)
                        } else {
                            Text("\(SharedStore.asciiBar(progress: progress)) \(Int(progress * 100))%")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .lineLimit(1)
                        }
                        Text(sub)
                            .font(.system(size: 11, design: .rounded))
                            .opacity(0.85)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
            case .quote:
                HStack(spacing: 10) {
                    activeArtwork
                        .frame(width: 46, height: 46)
                        .scaleEffect(config.scale)
                    VStack(alignment: .leading, spacing: 2) {
                        if !config.titleText.isEmpty {
                            Text(config.titleText)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                        Text(sub.isEmpty ? "Tự do sáng tạo" : sub)
                            .font(.system(size: 12, design: .rounded))
                            .opacity(0.9)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(config.showGlassFrame ? 6 : 0)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(config.showGlassFrame ? Color.white.opacity(0.14) : Color.clear)
        )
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
        customUIImage = SharedStore.loadImage()
    }

    private func applyToWidget() {
        SharedStore.saveConfig(config)
        if let img = customUIImage {
            SharedStore.saveImage(img)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "PixelLockWidget")
        WidgetCenter.shared.reloadAllTimelines()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        let timeStr = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        lastSyncText = "Đã gửi lệnh làm mới tiện ích lúc \(timeStr)."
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
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.black.opacity(0.9))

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
                                if !hasSavedStroke {
                                    pushHistory()
                                    hasSavedStroke = true
                                }
                                let col = Int(value.location.x / cell)
                                let row = Int(value.location.y / cell)
                                paint(row: row, col: col)
                            }
                            .onEnded { _ in
                                hasSavedStroke = false
                            }
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    toolButton(title: "Vẽ", icon: "pencil", active: !isEraser) {
                        isEraser = false
                    }
                    toolButton(title: "Tẩy", icon: "eraser", active: isEraser) {
                        isEraser = true
                    }
                    toolButton(title: "Đối xứng", icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", active: mirrorMode) {
                        mirrorMode.toggle()
                    }
                }
                .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    Button("Hoàn tác") {
                        if let previous = history.popLast() {
                            matrix = previous
                        }
                    }
                    .buttonStyle(.bordered)
                    .disabled(history.isEmpty)

                    Button("Đảo nét") {
                        pushHistory()
                        for r in 0..<gridSize {
                            for c in 0..<gridSize {
                                matrix[r][c].toggle()
                            }
                        }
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
            .navigationTitle("Pixel Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu tranh") {
                        grid = matrix.map { row in
                            String(row.map { $0 ? "#" : "." })
                        }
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
        if history.count > 20 {
            history.removeFirst()
        }
    }

    private func toolButton(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.headline)
                Text(title)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(active ? Color.accentColor : Color.secondary.opacity(0.15))
            )
            .foregroundStyle(active ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    private func paint(row: Int, col: Int) {
        guard row >= 0, row < gridSize, col >= 0, col < gridSize else { return }
        let value = !isEraser
        matrix[row][col] = value
        if mirrorMode {
            matrix[row][gridSize - 1 - col] = value
        }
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