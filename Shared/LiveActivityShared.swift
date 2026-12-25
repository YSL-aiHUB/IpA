import Foundation
import SwiftUI
import UIKit
import ActivityKit
import AppIntents

enum EyeIrisStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case amber = "Hổ Phách"
    case iceBlue = "Xanh Băng"
    case sharingan3D = "Sharingan 3D"
    case goldenCat = "Mắt Mèo"
    case emerald = "Ngọc Lục"
    case cyberPink = "Cyber Hồng"

    var id: String { rawValue }

    var outerColor: Color {
        switch self {
        case .amber: return Color(red: 0.34, green: 0.16, blue: 0.04)
        case .iceBlue: return Color(red: 0.05, green: 0.24, blue: 0.56)
        case .sharingan3D: return Color(red: 0.42, green: 0.01, blue: 0.02)
        case .goldenCat: return Color(red: 0.45, green: 0.30, blue: 0.02)
        case .emerald: return Color(red: 0.04, green: 0.32, blue: 0.18)
        case .cyberPink: return Color(red: 0.48, green: 0.05, blue: 0.36)
        }
    }

    var midColor: Color {
        switch self {
        case .amber: return Color(red: 0.78, green: 0.46, blue: 0.14)
        case .iceBlue: return Color(red: 0.20, green: 0.68, blue: 0.98)
        case .sharingan3D: return Color(red: 0.92, green: 0.08, blue: 0.12)
        case .goldenCat: return Color(red: 0.96, green: 0.78, blue: 0.14)
        case .emerald: return Color(red: 0.14, green: 0.76, blue: 0.44)
        case .cyberPink: return Color(red: 0.98, green: 0.28, blue: 0.74)
        }
    }

    var innerGlow: Color {
        switch self {
        case .amber: return Color(red: 1.0, green: 0.78, blue: 0.36)
        case .iceBlue: return Color(red: 0.74, green: 0.95, blue: 1.0)
        case .sharingan3D: return Color(red: 1.0, green: 0.28, blue: 0.22)
        case .goldenCat: return Color(red: 1.0, green: 0.95, blue: 0.55)
        case .emerald: return Color(red: 0.62, green: 1.0, blue: 0.74)
        case .cyberPink: return Color(red: 1.0, green: 0.74, blue: 0.94)
        }
    }
}

enum EyeMood: String, CaseIterable, Identifiable, Codable, Hashable {
    case normal = "Tự nhiên"
    case curious = "Tò mò"
    case suspicious = "Lườm"
    case angry = "Giận dữ"
    case sleepy = "Buồn ngủ"
    case happy = "Cười tít"
    case shocked = "Giật mình"
    case wink = "Nháy mắt"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .normal: return "eye"
        case .curious: return "sparkle.magnifyingglass"
        case .suspicious: return "eyes"
        case .angry: return "flame.fill"
        case .sleepy: return "moon.zzz.fill"
        case .happy: return "face.smiling"
        case .shocked: return "exclamationmark.circle.fill"
        case .wink: return "sparkles"
        }
    }

    func topLidCover(isRightEye: Bool) -> Double {
        switch self {
        case .normal: return 0.12
        case .curious: return 0.04
        case .suspicious: return 0.40
        case .angry: return 0.36
        case .sleepy: return 0.58
        case .happy: return 0.14
        case .shocked: return 0.0
        case .wink: return isRightEye ? 0.56 : 0.06
        }
    }

    func bottomLidCover(isRightEye: Bool) -> Double {
        switch self {
        case .normal: return 0.08
        case .curious: return 0.04
        case .suspicious: return 0.28
        case .angry: return 0.16
        case .sleepy: return 0.14
        case .happy: return 0.44
        case .shocked: return 0.0
        case .wink: return isRightEye ? 0.48 : 0.08
        }
    }

    func lidTilt(isRightEye: Bool) -> Double {
        switch self {
        case .angry:
            return isRightEye ? -0.22 : 0.22
        case .suspicious:
            return isRightEye ? -0.07 : 0.07
        case .sleepy:
            return isRightEye ? 0.08 : -0.08
        default:
            return 0.0
        }
    }

    func smileArc(isRightEye: Bool) -> Double {
        switch self {
        case .happy: return 0.30
        case .wink: return isRightEye ? 0.34 : 0.06
        default: return 0.0
        }
    }

    var pupilScale: Double {
        switch self {
        case .normal: return 1.0
        case .curious: return 1.24
        case .suspicious: return 0.85
        case .angry: return 0.72
        case .sleepy: return 1.12
        case .happy: return 1.16
        case .shocked: return 0.56
        case .wink: return 1.15
        }
    }
}

enum IslandCompactMode: String, CaseIterable, Identifiable, Codable, Hashable {
    case dualEyes = "2 mắt 3D đối xứng"
    case eyeAndClock = "1 mắt 3D + Đồng hồ giây"

    var id: String { rawValue }
}

enum LiveThemeStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case obsidian = "Đen Sâu 3D"
    case crimson = "Đỏ Sharingan"
    case midnight = "Đêm Băng"
    case violet = "Tím Vũ Trụ"

    var id: String { rawValue }

    var backgroundTint: Color {
        switch self {
        case .obsidian: return Color(red: 0.05, green: 0.06, blue: 0.08)
        case .crimson: return Color(red: 0.14, green: 0.02, blue: 0.04)
        case .midnight: return Color(red: 0.03, green: 0.08, blue: 0.16)
        case .violet: return Color(red: 0.10, green: 0.04, blue: 0.18)
        }
    }

    var highlightColor: Color {
        switch self {
        case .obsidian: return Color(red: 0.96, green: 0.72, blue: 0.28)
        case .crimson: return Color(red: 1.0, green: 0.22, blue: 0.24)
        case .midnight: return Color(red: 0.32, green: 0.85, blue: 1.0)
        case .violet: return Color(red: 0.78, green: 0.52, blue: 1.0)
        }
    }
}

struct PixelLiveAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var irisStyle: EyeIrisStyle
        var mood: EyeMood
        var gazeX: Double        // -1.0 (trái) -> 1.0 (phải)
        var gazeY: Double        // -1.0 (lên)  -> 1.0 (xuống)
        var blinkAmount: Double  // 0.0 (mở)    -> 1.0 (nhắm kín)
        var stepCounter: Int
        var title: String
        var subtitle: String
        var showSecondsClock: Bool
        var showColorPhoto: Bool
        var compactMode: IslandCompactMode
        var theme: LiveThemeStyle
        var clockStart: Date
        var clockEnd: Date
    }

    var createdAt: Date
}

extension SharedStore {
    private static let livePhotoFileName = "live_color_photo_v3.jpg"

    static func saveLivePhoto(_ image: UIImage) {
        let resized = resizeLiveImage(image, maxDimension: 360)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return }
        if let dir = sharedContainerURL {
            try? data.write(to: dir.appendingPathComponent(livePhotoFileName), options: .atomic)
        }
        if let localDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            try? data.write(to: localDir.appendingPathComponent(livePhotoFileName), options: .atomic)
        }
    }

    static func loadLivePhoto() -> UIImage? {
        if let dir = sharedContainerURL,
           let data = try? Data(contentsOf: dir.appendingPathComponent(livePhotoFileName)),
           let img = UIImage(data: data) {
            return img
        }
        if let localDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first,
           let data = try? Data(contentsOf: localDir.appendingPathComponent(livePhotoFileName)),
           let img = UIImage(data: data) {
            return img
        }
        return nil
    }

    static func todayClockRange(from now: Date = Date()) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? now.addingTimeInterval(86400)
        return (start, end)
    }

    static func nextRandomGaze(avoiding currentX: Double, currentY: Double) -> (Double, Double) {
        let presets: [(Double, Double)] = [
            (-0.85, 0.0),    // Liếc trái
            (0.85, 0.0),     // Liếc phải
            (0.0, -0.78),    // Nhìn lên
            (0.0, 0.72),     // Nhìn xuống
            (-0.72, -0.52),  // Liếc chéo trên trái
            (0.72, -0.52),   // Liếc chéo trên phải
            (-0.68, 0.48),   // Liếc chéo dưới trái
            (0.68, 0.48),    // Liếc chéo dưới phải
            (0.0, 0.0)       // Nhìn thẳng
        ]
        let filtered = presets.filter { abs($0.0 - currentX) + abs($0.1 - currentY) > 0.45 }
        return filtered.randomElement() ?? (0.0, 0.0)
    }

    private static func resizeLiveImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let ratio = maxDimension / maxSide
        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

struct TriggerEyeActionIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Điều khiển mắt 3D Dynamic Island"
    static var description = IntentDescription("Chớp mắt, liếc qua lại lên xuống và đổi biểu cảm trên Dynamic Island.")

    @Parameter(title: "Lệnh")
    var action: String

    init() {
        self.action = "glance"
    }

    init(action: String) {
        self.action = action
    }

    func perform() async throws -> some IntentResult {
        let range = SharedStore.todayClockRange()
        let activities = Activity<PixelLiveAttributes>.activities
        guard !activities.isEmpty else { return .result() }

        let shouldBlinkFirst = ["glance", "blink", "mood", "iris"].contains(action)

        if shouldBlinkFirst {
            for act in activities {
                var closed = act.content.state
                closed.blinkAmount = 1.0
                closed.clockStart = range.start
                closed.clockEnd = range.end
                await act.update(ActivityContent(state: closed, staleDate: nil))
            }
            try? await Task.sleep(nanoseconds: 160_000_000)
        }

        for act in activities {
            var next = act.content.state
            next.blinkAmount = 0.0
            next.clockStart = range.start
            next.clockEnd = range.end
            next.stepCounter += 1

            switch action {
            case "glance":
                let target = SharedStore.nextRandomGaze(avoiding: next.gazeX, currentY: next.gazeY)
                next.gazeX = target.0
                next.gazeY = target.1
            case "blink":
                break
            case "mood":
                let all = EyeMood.allCases
                if let idx = all.firstIndex(of: next.mood) {
                    next.mood = all[(idx + 1) % all.count]
                }
                let target = SharedStore.nextRandomGaze(avoiding: next.gazeX, currentY: next.gazeY)
                next.gazeX = target.0 * 0.65
                next.gazeY = target.1 * 0.65
            case "iris":
                let all = EyeIrisStyle.allCases
                if let idx = all.firstIndex(of: next.irisStyle) {
                    next.irisStyle = all[(idx + 1) % all.count]
                }
            case "left":
                next.gazeX = -0.88
                next.gazeY = 0.0
            case "right":
                next.gazeX = 0.88
                next.gazeY = 0.0
            case "up":
                next.gazeX = 0.0
                next.gazeY = -0.80
            case "down":
                next.gazeX = 0.0
                next.gazeY = 0.74
            default:
                next.gazeX = 0.0
                next.gazeY = 0.0
            }

            await act.update(ActivityContent(state: next, staleDate: nil))
        }

        return .result()
    }
}

struct RealisticEye3DView: View {
    let irisStyle: EyeIrisStyle
    let mood: EyeMood
    let gazeX: Double
    let gazeY: Double
    let blinkAmount: Double
    var isRightEye: Bool = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let minSide = min(w, h)
            let clampedX = min(max(gazeX, -1.0), 1.0)
            let clampedY = min(max(gazeY, -1.0), 1.0)
            let clampedBlink = min(max(blinkAmount, 0.0), 1.0)

            let topCover = max(mood.topLidCover(isRightEye: isRightEye), clampedBlink)
            let bottomCover = max(mood.bottomLidCover(isRightEye: isRightEye), clampedBlink * 0.48)
            let tilt = clampedBlink > 0.75 ? 0.0 : mood.lidTilt(isRightEye: isRightEye)
            let smileArc = clampedBlink > 0.75 ? 0.0 : mood.smileArc(isRightEye: isRightEye)

            let irisDiameter = minSide * 0.68
            let offsetX = CGFloat(clampedX) * (w * 0.22)
            let offsetY = CGFloat(clampedY) * (h * 0.20)

            ZStack {
                // 1. Tròng trắng 3D với đổ bóng cầu và góc mắt hồng nhẹ
                scleraLayer(w: w, h: h)

                // 2. Mống mắt & Đồng tử 3D bẻ cong phối cảnh khi liếc
                irisAndPupilLayer(diameter: irisDiameter)
                    .rotation3DEffect(.degrees(clampedX * 28.0), axis: (x: 0, y: 1, z: 0), perspective: 0.65)
                    .rotation3DEffect(.degrees(-clampedY * 24.0), axis: (x: 1, y: 0, z: 0), perspective: 0.65)
                    .offset(x: offsetX, y: offsetY)

                // 3. Điểm sáng phản chiếu giác mạc (dịch chuyển lệch pha tạo độ bóng 3D)
                corneaHighlights(diameter: irisDiameter)
                    .offset(x: offsetX * 0.45, y: offsetY * 0.45)

                // 4. Bóng đổ 3D từ mí trên và viền hốc mắt xuống nhãn cầu
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.58),
                        Color.black.opacity(0.18),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
                .offset(y: CGFloat(topCover - 0.12) * h * 0.6)

                EyeApertureShape()
                    .stroke(Color.black.opacity(0.55), lineWidth: max(minSide * 0.09, 2.0))
                    .blur(radius: max(minSide * 0.04, 0.8))

                // 5. Mí trên động (chớp / lườm / giận / buồn ngủ)
                UpperLidShape(cover: topCover, tilt: tilt)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.07, green: 0.07, blue: 0.09),
                                Color(red: 0.14, green: 0.13, blue: 0.16)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                UpperLidEdgeLine(cover: topCover, tilt: tilt)
                    .stroke(Color.black, style: StrokeStyle(lineWidth: max(minSide * 0.065, 1.5), lineCap: .round))

                // 6. Mí dưới động (cười tít / nháy mắt / nheo mắt)
                LowerLidShape(cover: bottomCover, smileArc: smileArc)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.13, green: 0.12, blue: 0.15),
                                Color(red: 0.05, green: 0.05, blue: 0.07)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                if bottomCover > 0.18 || smileArc > 0.1 {
                    LowerLidEdgeLine(cover: bottomCover, smileArc: smileArc)
                        .stroke(Color.black.opacity(0.9), style: StrokeStyle(lineWidth: max(minSide * 0.045, 1.1), lineCap: .round))
                }
            }
            .clipShape(EyeApertureShape())
            .overlay(
                EyeApertureShape()
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.18), Color.black.opacity(0.85)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: max(minSide * 0.04, 1.0)
                    )
            )
            .shadow(color: irisStyle.midColor.opacity(0.32), radius: minSide * 0.12)
            .animation(.spring(response: 0.28, dampingFraction: 0.76), value: gazeX)
            .animation(.spring(response: 0.28, dampingFraction: 0.76), value: gazeY)
            .animation(.easeInOut(duration: 0.13), value: blinkAmount)
            .animation(.spring(response: 0.30, dampingFraction: 0.80), value: mood)
        }
        .aspectRatio(1.38, contentMode: .fit)
    }

    @ViewBuilder
    private func scleraLayer(w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            RadialGradient(
                colors: [
                    Color(red: 0.99, green: 0.99, blue: 0.98),
                    Color(red: 0.91, green: 0.93, blue: 0.96),
                    Color(red: 0.68, green: 0.72, blue: 0.80),
                    Color(red: 0.36, green: 0.39, blue: 0.48)
                ],
                center: UnitPoint(x: 0.5 + gazeX * 0.08, y: 0.46 + gazeY * 0.08),
                startRadius: min(w, h) * 0.08,
                endRadius: max(w, h) * 0.62
            )

            // Ánh hồng nhạt ở 2 khóe mắt tăng độ thật
            HStack {
                Circle()
                    .fill(Color(red: 0.88, green: 0.48, blue: 0.50).opacity(0.35))
                    .frame(width: h * 0.45, height: h * 0.45)
                    .blur(radius: h * 0.12)
                    .offset(x: -h * 0.15)
                Spacer()
                Circle()
                    .fill(Color(red: 0.88, green: 0.48, blue: 0.50).opacity(0.28))
                    .frame(width: h * 0.42, height: h * 0.42)
                    .blur(radius: h * 0.12)
                    .offset(x: h * 0.15)
            }
        }
    }

    @ViewBuilder
    private func irisAndPupilLayer(diameter: CGFloat) -> some View {
        let pupilSize = diameter * 0.42 * mood.pupilScale

        ZStack {
            // Bóng viền ngoài mống mắt (limbal shadow)
            Circle()
                .fill(Color.black.opacity(0.45))
                .frame(width: diameter * 1.07, height: diameter * 1.07)
                .blur(radius: max(diameter * 0.04, 0.8))

            // Thân mống mắt đa lớp 3D
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            irisStyle.innerGlow,
                            irisStyle.midColor,
                            irisStyle.outerColor,
                            Color.black
                        ],
                        center: UnitPoint(x: 0.48, y: 0.58),
                        startRadius: diameter * 0.10,
                        endRadius: diameter * 0.52
                    )
                )
                .frame(width: diameter, height: diameter)

            // Họa tiết mống mắt
            if irisStyle == .sharingan3D {
                Circle()
                    .stroke(Color.black.opacity(0.75), lineWidth: max(diameter * 0.035, 0.8))
                    .frame(width: diameter * 0.58, height: diameter * 0.58)

                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.black)
                        .frame(width: diameter * 0.14, height: diameter * 0.14)
                        .offset(y: -diameter * 0.29)
                        .rotationEffect(.degrees(Double(i) * 120.0 + gazeX * 35.0))
                }
            } else {
                // 24 tia vân mống mắt siêu mảnh
                ForEach(0..<24, id: \.self) { i in
                    Capsule()
                        .fill(
                            i % 2 == 0
                                ? irisStyle.innerGlow.opacity(0.45)
                                : Color.black.opacity(0.32)
                        )
                        .frame(width: max(diameter * 0.025, 0.6), height: diameter * 0.28)
                        .offset(y: -diameter * 0.28)
                        .rotationEffect(.degrees(Double(i) * 15.0))
                }
            }

            // Viền sẫm ngoài cùng (limbal ring)
            Circle()
                .stroke(Color.black.opacity(0.82), lineWidth: max(diameter * 0.075, 1.3))
                .frame(width: diameter, height: diameter)

            // Ánh sáng cong phần dưới mống mắt (caustic light refraction)
            Circle()
                .trim(from: 0.12, to: 0.38)
                .stroke(
                    irisStyle.innerGlow.opacity(0.65),
                    style: StrokeStyle(lineWidth: max(diameter * 0.08, 1.2), lineCap: .round)
                )
                .frame(width: diameter * 0.72, height: diameter * 0.72)
                .blur(radius: max(diameter * 0.03, 0.5))

            // Đồng tử (tròn hoặc khe dọc mắt mèo)
            if irisStyle == .goldenCat {
                Capsule()
                    .fill(Color.black)
                    .frame(
                        width: max(diameter * 0.16 * mood.pupilScale, diameter * 0.10),
                        height: diameter * 0.68
                    )
            } else {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.black, Color(red: 0.04, green: 0.04, blue: 0.08)],
                            center: .center,
                            startRadius: 0,
                            endRadius: pupilSize * 0.5
                        )
                    )
                    .frame(width: pupilSize, height: pupilSize)
            }
        }
    }

    @ViewBuilder
    private func corneaHighlights(diameter: CGFloat) -> some View {
        ZStack {
            // Đốm sáng chính góc trên trái
            Ellipse()
                .fill(Color.white.opacity(0.92))
                .frame(width: diameter * 0.25, height: diameter * 0.17)
                .rotationEffect(.degrees(-28))
                .offset(x: -diameter * 0.22, y: -diameter * 0.22)

            // Đốm sáng phụ nhỏ góc dưới phải
            Circle()
                .fill(Color.white.opacity(0.65))
                .frame(width: diameter * 0.09, height: diameter * 0.09)
                .offset(x: diameter * 0.20, y: diameter * 0.18)
        }
    }
}

private struct EyeApertureShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let cy = rect.midY

        path.move(to: CGPoint(x: 0, y: cy))
        path.addCurve(
            to: CGPoint(x: w, y: cy),
            control1: CGPoint(x: w * 0.24, y: -h * 0.14),
            control2: CGPoint(x: w * 0.76, y: -h * 0.14)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: cy),
            control1: CGPoint(x: w * 0.76, y: h * 1.14),
            control2: CGPoint(x: w * 0.24, y: h * 1.14)
        )
        path.closeSubpath()
        return path
    }
}

private struct UpperLidShape: Shape {
    var cover: Double
    var tilt: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(cover, tilt) }
        set {
            cover = newValue.first
            tilt = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let yLeft = h * CGFloat(min(max(cover - tilt, -0.1), 1.1))
        let yRight = h * CGFloat(min(max(cover + tilt, -0.1), 1.1))
        let yMid = (yLeft + yRight) / 2.0 - h * CGFloat(max(0.08 - cover * 0.08, 0.0))

        path.move(to: CGPoint(x: -2, y: -2))
        path.addLine(to: CGPoint(x: w + 2, y: -2))
        path.addLine(to: CGPoint(x: w + 2, y: yRight))
        path.addQuadCurve(
            to: CGPoint(x: -2, y: yLeft),
            control: CGPoint(x: w * 0.5, y: yMid)
        )
        path.closeSubpath()
        return path
    }
}

private struct UpperLidEdgeLine: Shape {
    var cover: Double
    var tilt: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(cover, tilt) }
        set {
            cover = newValue.first
            tilt = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let yLeft = h * CGFloat(min(max(cover - tilt, -0.1), 1.1))
        let yRight = h * CGFloat(min(max(cover + tilt, -0.1), 1.1))
        let yMid = (yLeft + yRight) / 2.0 - h * CGFloat(max(0.08 - cover * 0.08, 0.0))

        path.move(to: CGPoint(x: -2, y: yLeft))
        path.addQuadCurve(
            to: CGPoint(x: w + 2, y: yRight),
            control: CGPoint(x: w * 0.5, y: yMid)
        )
        return path
    }
}

private struct LowerLidShape: Shape {
    var cover: Double
    var smileArc: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(cover, smileArc) }
        set {
            cover = newValue.first
            smileArc = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let yEdge = h * CGFloat(1.0 - min(max(cover, 0.0), 1.0))
        let yControl = yEdge - h * CGFloat(smileArc)

        path.move(to: CGPoint(x: -2, y: h + 2))
        path.addLine(to: CGPoint(x: -2, y: yEdge))
        path.addQuadCurve(
            to: CGPoint(x: w + 2, y: yEdge),
            control: CGPoint(x: w * 0.5, y: yControl)
        )
        path.addLine(to: CGPoint(x: w + 2, y: h + 2))
        path.closeSubpath()
        return path
    }
}

private struct LowerLidEdgeLine: Shape {
    var cover: Double
    var smileArc: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(cover, smileArc) }
        set {
            cover = newValue.first
            smileArc = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let yEdge = h * CGFloat(1.0 - min(max(cover, 0.0), 1.0))
        let yControl = yEdge - h * CGFloat(smileArc)

        path.move(to: CGPoint(x: -2, y: yEdge))
        path.addQuadCurve(
            to: CGPoint(x: w + 2, y: yEdge),
            control: CGPoint(x: w * 0.5, y: yControl)
        )
        return path
    }
}