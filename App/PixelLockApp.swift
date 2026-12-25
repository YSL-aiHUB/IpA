import SwiftUI
import PhotosUI
import WidgetKit
import UIKit

@main
struct PixelLockProApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var config = WidgetConfig()
    @State private var pickerItem: PhotosPickerItem?
    @State private var customUIImage: UIImage?
    @State private var showStudio = false
    @State private var showSavedToast = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Xem trước Màn hình khóa") {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.black.opacity(0.88))
                            rectangularPreview
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                        }
                        .frame(height: 84)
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
                        .frame(width: 84, height: 84)
                        .clipped()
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
                                                .frame(width: 38, height: 38)
                                            Text(item.rawValue)
                                                .font(.caption2)
                                                .foregroundStyle(.primary)
                                        }
                                        .frame(width: 68, height: 74)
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
                            Label("Mở mẫu này trong bảng tự vẽ để chỉnh sửa", systemImage: "pencil.and.outline")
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

                Section("2. Bố cục ô chữ nhật dưới đồng hồ") {
                    Picker("Kiểu hiển thị", selection: $config.layoutMode) {
                        ForEach(WidgetLayoutMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if config.layoutMode != .fullArt {
                        TextField("Tiêu đề (ví dụ: tên bạn, tên sự kiện)", text: $config.titleText)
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
                    Toggle("Thêm khung nền kính mờ", isOn: $config.showGlassFrame)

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
                            Label("Áp dụng lên Màn hình khóa", systemImage: "sparkles")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }
                } footer: {
                    if showSavedToast {
                        Text("Đã lưu & đẩy lên Màn hình khóa thành công!")
                            .foregroundStyle(.green)
                    }
                }
            }
            .navigationTitle("PixelLock Pro")
            .onAppear(perform: loadSavedState)
            .sheet(isPresented: $showStudio) {
                PixelStudioSheet(grid: $config.customGrid)
            }
            .onChange(of: pickerItem) { newItem in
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
    private var rectangularPreview: some View {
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
                        .frame(width: 44, height: 44)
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
                        .frame(width: 48, height: 48)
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
        config = SharedStore.loadConfig()
        customUIImage = SharedStore.loadImage()
    }

    private func applyToWidget() {
        SharedStore.saveConfig(config)
        if let img = customUIImage {
            SharedStore.saveImage(img)
        }
        WidgetCenter.shared.reloadAllTimelines()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        showSavedToast = true
    }
}

struct PixelStudioSheet: View {
    @Binding var grid: [String]
    @Environment(\.dismiss) private var dismiss

    @State private var matrix: [[Bool]] = Array(repeating: Array(repeating: false, count: 12), count: 12)
    @State private var isEraser = false
    @State private var mirrorMode = false

    private let gridSize = 12

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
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
                                let col = Int(value.location.x / cell)
                                let row = Int(value.location.y / cell)
                                paint(row: row, col: col)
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

                HStack(spacing: 12) {
                    Button("Đảo nét") {
                        for r in 0..<gridSize {
                            for c in 0..<gridSize {
                                matrix[r][c].toggle()
                            }
                        }
                    }
                    .buttonStyle(.bordered)

                    Button("Xóa hết", role: .destructive) {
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
            .onAppear {
                loadMatrix()
            }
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