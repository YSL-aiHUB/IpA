import Foundation
import SwiftUI
import UIKit
import ActivityKit
import AppIntents

enum LiveActivityMode: String, CaseIterable, Identifiable, Codable, Hashable {
    case animeEyes = "Mắt Anime"
    case spotifyLyrics = "Spotify Lyric"

    var id: String { rawValue }
}

enum SingleEyeType: String, Codable, Hashable {
    case sasukeSharingan
    case rinnegan6Tomoe
    case gojoSixEyes
    case goldenCat
}

enum AnimeEyeCombo: String, CaseIterable, Identifiable, Codable, Hashable {
    case sasukeDual = "Sasuke Song Nhãn"
    case dualSharingan = "Song Sharingan"
    case dualRinnegan = "Song Rinnegan"
    case dualGojo = "Lục Nhãn"
    case dualCat = "Mắt Mèo Vàng"

    var id: String { rawValue }

    var leftEye: SingleEyeType {
        switch self {
        case .sasukeDual, .dualSharingan: return .sasukeSharingan
        case .dualRinnegan: return .rinnegan6Tomoe
        case .dualGojo: return .gojoSixEyes
        case .dualCat: return .goldenCat
        }
    }

    var rightEye: SingleEyeType {
        switch self {
        case .sasukeDual, .dualRinnegan: return .rinnegan6Tomoe
        case .dualSharingan: return .sasukeSharingan
        case .dualGojo: return .gojoSixEyes
        case .dualCat: return .goldenCat
        }
    }

    var glowColor: Color {
        switch self {
        case .sasukeDual, .dualSharingan: return Color(red: 0.96, green: 0.14, blue: 0.18)
        case .dualRinnegan: return Color(red: 0.78, green: 0.48, blue: 0.98)
        case .dualGojo: return Color(red: 0.24, green: 0.85, blue: 1.0)
        case .dualCat: return Color(red: 0.98, green: 0.78, blue: 0.16)
        }
    }
}

enum EyeMood: String, CaseIterable, Identifiable, Codable, Hashable {
    case normal = "Tự nhiên"
    case glare = "Lạnh lùng"
    case angry = "Sát khí"
    case sleepy = "Buồn ngủ"
    case happy = "Cười"
    case shocked = "Mở to"
    case wink = "Nháy mắt"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .normal: return "eye"
        case .glare: return "eyes"
        case .angry: return "flame.fill"
        case .sleepy: return "moon.zzz.fill"
        case .happy: return "face.smiling"
        case .shocked: return "exclamationmark.circle.fill"
        case .wink: return "sparkles"
        }
    }

    func topCover(isRightEye: Bool) -> Double {
        switch self {
        case .normal: return 0.16
        case .glare: return 0.34
        case .angry: return 0.36
        case .sleepy: return 0.56
        case .happy: return 0.14
        case .shocked: return 0.02
        case .wink: return isRightEye ? 0.58 : 0.08
        }
    }

    func bottomCover(isRightEye: Bool) -> Double {
        switch self {
        case .normal: return 0.06
        case .glare: return 0.18
        case .angry: return 0.14
        case .sleepy: return 0.12
        case .happy: return 0.44
        case .shocked: return 0.0
        case .wink: return isRightEye ? 0.46 : 0.06
        }
    }

    func lidTilt(isRightEye: Bool) -> Double {
        switch self {
        case .angry: return isRightEye ? -0.20 : 0.20
        case .glare: return isRightEye ? -0.09 : 0.09
        case .sleepy: return isRightEye ? 0.08 : -0.08
        default: return 0.0
        }
    }

    func smileArc(isRightEye: Bool) -> Double {
        switch self {
        case .happy: return 0.28
        case .wink: return isRightEye ? 0.32 : 0.04
        default: return 0.0
        }
    }
}

enum IslandCompactMode: String, CaseIterable, Identifiable, Codable, Hashable {
    case dualEyes = "Song Nhãn 2 bên"
    case eyeAndClock = "1 Mắt + Đồng hồ giây"

    var id: String { rawValue }
}

enum LiveThemeStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case crimson = "Đỏ Đen Uchiha"
    case rinnegan = "Tím Rinnegan"
    case obsidian = "Đen Tuyền RIO"
    case midnight = "Xanh Lục Nhãn"

    var id: String { rawValue }

    var backgroundTint: Color {
        switch self {
        case .crimson: return Color(red: 0.08, green: 0.01, blue: 0.02)
        case .rinnegan: return Color(red: 0.08, green: 0.03, blue: 0.14)
        case .obsidian: return Color(red: 0.03, green: 0.03, blue: 0.04)
        case .midnight: return Color(red: 0.02, green: 0.07, blue: 0.14)
        }
    }

    var highlightColor: Color {
        switch self {
        case .crimson: return Color(red: 1.0, green: 0.22, blue: 0.24)
        case .rinnegan: return Color(red: 0.84, green: 0.54, blue: 1.0)
        case .obsidian: return Color(red: 0.98, green: 0.78, blue: 0.36)
        case .midnight: return Color(red: 0.30, green: 0.86, blue: 1.0)
        }
    }
}

struct PixelLiveAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var mode: LiveActivityMode
        var eyeCombo: AnimeEyeCombo
        var mood: EyeMood
        var gazeX: Double
        var gazeY: Double
        var blinkAmount: Double
        var stepCounter: Int
        var title: String
        var subtitle: String
        var showSecondsClock: Bool
        var showColorPhoto: Bool
        var compactMode: IslandCompactMode
        var theme: LiveThemeStyle
        var clockStart: Date
        var clockEnd: Date

        // Spotify Lyrics
        var trackTitle: String
        var artistName: String
        var currentLyric: String
        var nextLyric: String
        var isPlaying: Bool
        var trackStart: Date
        var trackEnd: Date
        var hasAlbumArt: Bool
    }

    var createdAt: Date
}

extension SharedStore {
    private static let livePhotoFileName = "rio_live_photo_v4.jpg"
    private static let spotifyCoverFileName = "rio_spotify_cover_v4.jpg"

    static func saveLivePhoto(_ image: UIImage) {
        saveJpeg(image, maxDimension: 360, fileName: livePhotoFileName)
    }

    static func loadLivePhoto() -> UIImage? {
        loadJpeg(fileName: livePhotoFileName)
    }

    static func saveSpotifyCover(_ image: UIImage) {
        saveJpeg(image, maxDimension: 180, fileName: spotifyCoverFileName)
    }

    static func loadSpotifyCover() -> UIImage? {
        loadJpeg(fileName: spotifyCoverFileName)
    }

    private static func saveJpeg(_ image: UIImage, maxDimension: CGFloat, fileName: String) {
        let resized = resizeLiveImage(image, maxDimension: maxDimension)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return }
        if let dir = sharedContainerURL {
            try? data.write(to: dir.appendingPathComponent(fileName), options: .atomic)
        }
        if let localDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            try? data.write(to: localDir.appendingPathComponent(fileName), options: .atomic)
        }
    }

    private static func loadJpeg(fileName: String) -> UIImage? {
        if let dir = sharedContainerURL,
           let data = try? Data(contentsOf: dir.appendingPathComponent(fileName)),
           let img = UIImage(data: data) {
            return img
        }
        if let localDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first,
           let data = try? Data(contentsOf: localDir.appendingPathComponent(fileName)),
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
            (-0.85, 0.0), (0.85, 0.0), (0.0, -0.75), (0.0, 0.70),
            (-0.70, -0.45), (0.70, -0.45), (-0.65, 0.45), (0.65, 0.45), (0.0, 0.0)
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
    static var title: LocalizedStringResource = "Điều khiển RIO Dynamic"
    static var description = IntentDescription("Chớp mắt, liếc 4 hướng, đổi biểu cảm hoặc chuyển giữa Mắt Anime và Spotify Lyric.")

    @Parameter(title: "Lệnh")
    var action: String

    init() { self.action = "glance" }
    init(action: String) { self.action = action }

    func perform() async throws -> some IntentResult {
        let range = SharedStore.todayClockRange()
        let activities = Activity<PixelLiveAttributes>.activities
        guard !activities.isEmpty else { return .result() }

        let shouldBlink = ["glance", "blink", "mood", "combo"].contains(action)

        if shouldBlink {
            for act in activities {
                var closed = act.content.state
                closed.blinkAmount = 1.0
                closed.clockStart = range.start
                closed.clockEnd = range.end
                await act.update(ActivityContent(state: closed, staleDate: nil))
            }
            try? await Task.sleep(nanoseconds: 145_000_000)
        }

        for act in activities {
            var next = act.content.state
            next.blinkAmount = 0.0
            next.clockStart = range.start
            next.clockEnd = range.end
            next.stepCounter += 1

            switch action {
            case "toggleMode":
                next.mode = (next.mode == .animeEyes) ? .spotifyLyrics : .animeEyes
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
            case "combo":
                let all = AnimeEyeCombo.allCases
                if let idx = all.firstIndex(of: next.eyeCombo) {
                    next.eyeCombo = all[(idx + 1) % all.count]
                }
            case "left":
                next.gazeX = -0.85; next.gazeY = 0.0
            case "right":
                next.gazeX = 0.85; next.gazeY = 0.0
            case "up":
                next.gazeX = 0.0; next.gazeY = -0.76
            case "down":
                next.gazeX = 0.0; next.gazeY = 0.70
            default:
                next.gazeX = 0.0; next.gazeY = 0.0
            }

            await act.update(ActivityContent(state: next, staleDate: nil))
        }
        return .result()
    }
}

// MARK: - Động cơ mắt Anime sắc nét siêu nhẹ (Zero Blur, Zero Lag)

struct AnimeEyeView: View {
    let eyeType: SingleEyeType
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
            let cx = min(max(gazeX, -1.0), 1.0)
            let cy = min(max(gazeY, -1.0), 1.0)
            let blink = min(max(blinkAmount, 0.0), 1.0)

            let topCover = max(mood.topCover(isRightEye: isRightEye), blink)
            let bottomCover = max(mood.bottomCover(isRightEye: isRightEye), blink * 0.45)
            let tilt = blink > 0.72 ? 0.0 : mood.lidTilt(isRightEye: isRightEye)
            let smile = blink > 0.72 ? 0.0 : mood.smileArc(isRightEye: isRightEye)

            let irisDiameter = minSide * 0.78
            let offsetX = CGFloat(cx) * (w * 0.19)
            let offsetY = CGFloat(cy) * (h * 0.17)

            ZStack {
                // 1. Tròng trắng sắc nét với bóng xám anime từ mí trên
                LinearGradient(
                    colors: [
                        Color(red: 0.62, green: 0.64, blue: 0.70),
                        Color(red: 0.90, green: 0.92, blue: 0.95),
                        Color(red: 0.98, green: 0.98, blue: 0.99)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // 2. Mống mắt Anime (Sharingan Đỏ / Rinnegan Tím 6 phẩy / Lục Nhãn / Mèo)
                irisCore(diameter: irisDiameter)
                    .scaleEffect(x: 1.0 - abs(cx) * 0.10, y: 1.0 - abs(cy) * 0.08)
                    .offset(x: offsetX, y: offsetY)

                // 3. Ánh sáng phản chiếu giác mạc (tạo chiều sâu cầu 3D không cần blur)
                Ellipse()
                    .fill(Color.white.opacity(0.86))
                    .frame(width: irisDiameter * 0.22, height: irisDiameter * 0.13)
                    .rotationEffect(.degrees(-25))
                    .offset(x: offsetX * 0.55 - irisDiameter * 0.22, y: offsetY * 0.55 - irisDiameter * 0.22)

                // 4. Bóng đổ tối gọn từ mí trên
                LinearGradient(
                    colors: [Color.black.opacity(0.60), Color.clear],
                    startPoint: .top,
                    endPoint: .center
                )
                .offset(y: CGFloat(topCover - 0.14) * h * 0.5)

                // 5. Mí trên đen sắc nét kiểu nét mực Anime
                AnimeUpperLid(cover: topCover, tilt: tilt)
                    .fill(Color.black)

                // 6. Mí dưới động (cười / nheo / nháy mắt)
                AnimeLowerLid(cover: bottomCover, smile: smile)
                    .fill(Color.black)
            }
            .clipShape(AnimeAlmondShape(isRightEye: isRightEye))
            .overlay(
                AnimeEyeOutline(isRightEye: isRightEye)
                    .stroke(Color.black, style: StrokeStyle(lineWidth: max(minSide * 0.085, 1.8), lineCap: .round, lineJoin: .round))
            )
        }
        .aspectRatio(1.52, contentMode: .fit)
    }

    @ViewBuilder
    private func irisCore(diameter: CGFloat) -> some View {
        ZStack {
            switch eyeType {
            case .sasukeSharingan:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 1.0, green: 0.22, blue: 0.24),
                                Color(red: 0.88, green: 0.04, blue: 0.08),
                                Color(red: 0.42, green: 0.0, blue: 0.02)
                            ],
                            center: .center,
                            startRadius: diameter * 0.05,
                            endRadius: diameter * 0.52
                        )
                    )
                    .frame(width: diameter, height: diameter)

                SasukeSharinganPattern()
                    .stroke(Color.black, style: StrokeStyle(lineWidth: max(diameter * 0.055, 1.0), lineCap: .round))
                    .frame(width: diameter, height: diameter)

                SasukeSharinganFill()
                    .fill(Color.black)
                    .frame(width: diameter, height: diameter)

                Circle()
                    .stroke(Color(red: 1.0, green: 0.20, blue: 0.22), lineWidth: max(diameter * 0.035, 0.8))
                    .frame(width: diameter * 0.18, height: diameter * 0.18)

            case .rinnegan6Tomoe:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.94, green: 0.72, blue: 1.0),
                                Color(red: 0.80, green: 0.46, blue: 0.96),
                                Color(red: 0.56, green: 0.28, blue: 0.78)
                            ],
                            center: .center,
                            startRadius: diameter * 0.05,
                            endRadius: diameter * 0.52
                        )
                    )
                    .frame(width: diameter, height: diameter)

                RinneganRingsPath()
                    .stroke(Color.black, lineWidth: max(diameter * 0.038, 0.8))
                    .frame(width: diameter, height: diameter)

                RinneganTomoePath()
                    .fill(Color.black)
                    .frame(width: diameter, height: diameter)

            case .gojoSixEyes:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white,
                                Color(red: 0.42, green: 0.92, blue: 1.0),
                                Color(red: 0.08, green: 0.50, blue: 0.92),
                                Color(red: 0.02, green: 0.14, blue: 0.36)
                            ],
                            center: .center,
                            startRadius: diameter * 0.06,
                            endRadius: diameter * 0.52
                        )
                    )
                    .frame(width: diameter, height: diameter)

                GojoIrisRays()
                    .stroke(Color.white.opacity(0.62), lineWidth: max(diameter * 0.025, 0.6))
                    .frame(width: diameter, height: diameter)

                Circle()
                    .stroke(Color.black.opacity(0.85), lineWidth: max(diameter * 0.065, 1.2))
                    .frame(width: diameter, height: diameter)

                Circle()
                    .fill(Color(red: 0.02, green: 0.08, blue: 0.22))
                    .frame(width: diameter * 0.26, height: diameter * 0.26)

            case .goldenCat:
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 1.0, green: 0.94, blue: 0.48),
                                Color(red: 0.96, green: 0.72, blue: 0.10),
                                Color(red: 0.48, green: 0.28, blue: 0.02)
                            ],
                            center: .center,
                            startRadius: diameter * 0.05,
                            endRadius: diameter * 0.52
                        )
                    )
                    .frame(width: diameter, height: diameter)

                Circle()
                    .stroke(Color.black, lineWidth: max(diameter * 0.07, 1.2))
                    .frame(width: diameter, height: diameter)

                Capsule()
                    .fill(Color.black)
                    .frame(width: diameter * 0.16, height: diameter * 0.68)
            }
        }
    }
}

// MARK: - Các Shape hợp nhất (1 đường vẽ duy nhất -> 120fps)

private struct AnimeAlmondShape: Shape {
    let isRightEye: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        if !isRightEye {
            // Mắt trái (phía trái màn hình): khóe trong bên phải thấp hơn, đuôi mắt bên trái vút lên sắc nét
            path.move(to: CGPoint(x: 0, y: h * 0.34))
            path.addCurve(
                to: CGPoint(x: w, y: h * 0.62),
                control1: CGPoint(x: w * 0.32, y: -h * 0.06),
                control2: CGPoint(x: w * 0.78, y: h * 0.08)
            )
            path.addCurve(
                to: CGPoint(x: 0, y: h * 0.34),
                control1: CGPoint(x: w * 0.70, y: h * 1.08),
                control2: CGPoint(x: w * 0.22, y: h * 1.02)
            )
        } else {
            // Mắt phải (phía phải màn hình): đối xứng sắc nét
            path.move(to: CGPoint(x: w, y: h * 0.34))
            path.addCurve(
                to: CGPoint(x: 0, y: h * 0.62),
                control1: CGPoint(x: w * 0.68, y: -h * 0.06),
                control2: CGPoint(x: w * 0.22, y: h * 0.08)
            )
            path.addCurve(
                to: CGPoint(x: w, y: h * 0.34),
                control1: CGPoint(x: w * 0.30, y: h * 1.08),
                control2: CGPoint(x: w * 0.78, y: h * 1.02)
            )
        }
        path.closeSubpath()
        return path
    }
}

private struct AnimeEyeOutline: Shape {
    let isRightEye: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        if !isRightEye {
            path.move(to: CGPoint(x: -w * 0.03, y: h * 0.32))
            path.addCurve(
                to: CGPoint(x: w * 1.02, y: h * 0.62),
                control1: CGPoint(x: w * 0.32, y: -h * 0.07),
                control2: CGPoint(x: w * 0.78, y: h * 0.08)
            )
        } else {
            path.move(to: CGPoint(x: w * 1.03, y: h * 0.32))
            path.addCurve(
                to: CGPoint(x: -w * 0.02, y: h * 0.62),
                control1: CGPoint(x: w * 0.68, y: -h * 0.07),
                control2: CGPoint(x: w * 0.22, y: h * 0.08)
            )
        }
        return path
    }
}

private struct SasukeSharinganPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5

        // Viền ngoài đậm + vòng tròn giữa
        p.addEllipse(in: CGRect(x: cx - r * 0.96, y: cy - r * 0.96, width: r * 1.92, height: r * 1.92))
        p.addEllipse(in: CGRect(x: cx - r * 0.54, y: cy - r * 0.54, width: r * 1.08, height: r * 1.08))

        // 3 tia nối sắc nét kiểu Sharingan Sasuke trong ảnh
        for i in 0..<3 {
            let angle = (Double(i) * 120.0 - 90.0) * .pi / 180.0
            let x1 = cx + CGFloat(cos(angle)) * r * 0.22
            let y1 = cy + CGFloat(sin(angle)) * r * 0.22
            let x2 = cx + CGFloat(cos(angle)) * r * 0.92
            let y2 = cy + CGFloat(sin(angle)) * r * 0.92
            p.move(to: CGPoint(x: x1, y: y1))
            p.addLine(to: CGPoint(x: x2, y: y2))
        }
        return p
    }
}

private struct SasukeSharinganFill: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5

        // Đồng tử trung tâm
        p.addEllipse(in: CGRect(x: cx - r * 0.24, y: cy - r * 0.24, width: r * 0.48, height: r * 0.48))

        // 3 phẩy đen sắc nét bám trên vòng tròn giữa
        for i in 0..<3 {
            let angle = (Double(i) * 120.0 + 30.0) * .pi / 180.0
            let tx = cx + CGFloat(cos(angle)) * r * 0.54
            let ty = cy + CGFloat(sin(angle)) * r * 0.54
            let tr = r * 0.14
            p.addEllipse(in: CGRect(x: tx - tr, y: ty - tr, width: tr * 2, height: tr * 2))
        }
        return p
    }
}

private struct RinneganRingsPath: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5

        // 6 vòng đồng tâm đen chuẩn Rinnegan Sasuke
        for ratio in [0.96, 0.80, 0.64, 0.48, 0.32] {
            let rad = r * CGFloat(ratio)
            p.addEllipse(in: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2))
        }
        return p
    }
}

private struct RinneganTomoePath: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5

        // Tâm đồng tử đen
        p.addEllipse(in: CGRect(x: cx - r * 0.13, y: cy - r * 0.13, width: r * 0.26, height: r * 0.26))

        // 6 phẩy đen nằm trên 2 vòng trong giống ảnh
        for i in 0..<6 {
            let angle = (Double(i) * 60.0 - 30.0) * .pi / 180.0
            let ringRadius = (i % 2 == 0) ? r * 0.48 : r * 0.64
            let tx = cx + CGFloat(cos(angle)) * ringRadius
            let ty = cy + CGFloat(sin(angle)) * ringRadius
            let tr = r * 0.085
            p.addEllipse(in: CGRect(x: tx - tr, y: ty - tr, width: tr * 2, height: tr * 2))
        }
        return p
    }
}

private struct GojoIrisRays: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.5
        for i in 0..<12 {
            let angle = Double(i) * 30.0 * .pi / 180.0
            p.move(to: CGPoint(x: cx + CGFloat(cos(angle)) * r * 0.26, y: cy + CGFloat(sin(angle)) * r * 0.26))
            p.addLine(to: CGPoint(x: cx + CGFloat(cos(angle)) * r * 0.88, y: cy + CGFloat(sin(angle)) * r * 0.88))
        }
        return p
    }
}

private struct AnimeUpperLid: Shape {
    var cover: Double
    var tilt: Double

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let yL = h * CGFloat(min(max(cover - tilt, -0.1), 1.1))
        let yR = h * CGFloat(min(max(cover + tilt, -0.1), 1.1))
        let yMid = (yL + yR) / 2.0 - h * CGFloat(max(0.06 - cover * 0.06, 0.0))

        p.move(to: CGPoint(x: -2, y: -2))
        p.addLine(to: CGPoint(x: w + 2, y: -2))
        p.addLine(to: CGPoint(x: w + 2, y: yR))
        p.addQuadCurve(to: CGPoint(x: -2, y: yL), control: CGPoint(x: w * 0.5, y: yMid))
        p.closeSubpath()
        return p
    }
}

private struct AnimeLowerLid: Shape {
    var cover: Double
    var smile: Double

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let yEdge = h * CGFloat(1.0 - min(max(cover, 0.0), 1.0))
        let yCtrl = yEdge - h * CGFloat(smile)

        p.move(to: CGPoint(x: -2, y: h + 2))
        p.addLine(to: CGPoint(x: -2, y: yEdge))
        p.addQuadCurve(to: CGPoint(x: w + 2, y: yEdge), control: CGPoint(x: w * 0.5, y: yCtrl))
        p.addLine(to: CGPoint(x: w + 2, y: h + 2))
        p.closeSubpath()
        return p
    }
}