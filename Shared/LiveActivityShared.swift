import Foundation
import SwiftUI
import UIKit
import ActivityKit
import AppIntents

enum DynamicEffectStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case sharingan = "Sharingan"
    case rinnegan = "Rinnegan"
    case sixEyes = "Lục Nhãn"
    case radar = "Radar Cyber"
    case arcReactor = "Lò Arc"

    var id: String { rawValue }

    var accentColor: Color {
        switch self {
        case .sharingan: return Color(red: 0.95, green: 0.12, blue: 0.16)
        case .rinnegan: return Color(red: 0.72, green: 0.45, blue: 0.98)
        case .sixEyes: return Color(red: 0.22, green: 0.82, blue: 1.0)
        case .radar: return Color(red: 0.12, green: 0.95, blue: 0.56)
        case .arcReactor: return Color(red: 0.30, green: 0.90, blue: 1.0)
        }
    }

    func stageName(for stage: Int) -> String {
        switch self {
        case .sharingan:
            switch stage % 4 {
            case 0: return "1 Phẩy"
            case 1: return "2 Phẩy"
            case 2: return "3 Phẩy"
            default: return "Mangekyou"
            }
        case .rinnegan:
            return (stage % 4) >= 2 ? "6 Phẩy Tối Thượng" : "Thức Tỉnh"
        case .sixEyes:
            return (stage % 4) >= 2 ? "Vô Lượng Không Xứ" : "Lục Nhãn"
        case .radar:
            return "Quét tầng \((stage % 4) + 1)"
        case .arcReactor:
            return "Năng lượng \((stage % 4 + 1) * 25)%"
        }
    }
}

enum IslandCompactMode: String, CaseIterable, Identifiable, Codable, Hashable {
    case dualEyes = "2 mắt đối xứng"
    case eyeAndClock = "Mắt + Đồng hồ giây"

    var id: String { rawValue }
}

enum LiveThemeStyle: String, CaseIterable, Identifiable, Codable, Hashable {
    case crimson = "Đỏ Sharingan"
    case violet = "Tím Rinnegan"
    case cyber = "Cyber Đen"
    case midnight = "Đêm Băng"

    var id: String { rawValue }

    var backgroundTint: Color {
        switch self {
        case .crimson: return Color(red: 0.14, green: 0.02, blue: 0.04)
        case .violet: return Color(red: 0.10, green: 0.04, blue: 0.18)
        case .cyber: return Color(red: 0.04, green: 0.07, blue: 0.10)
        case .midnight: return Color(red: 0.03, green: 0.08, blue: 0.16)
        }
    }

    var highlightColor: Color {
        switch self {
        case .crimson: return Color(red: 1.0, green: 0.22, blue: 0.24)
        case .violet: return Color(red: 0.78, green: 0.52, blue: 1.0)
        case .cyber: return Color(red: 0.16, green: 0.96, blue: 0.70)
        case .midnight: return Color(red: 0.32, green: 0.85, blue: 1.0)
        }
    }
}

struct PixelLiveAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var effect: DynamicEffectStyle
        var stage: Int
        var rotationSteps: Int
        var pulseToggle: Bool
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

struct TriggerIslandEffectIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Tương tác Dynamic Island"
    static var description = IntentDescription("Xoay, thức tỉnh Sharingan hoặc đổi hiệu ứng ngay trên Dynamic Island và Màn hình khóa.")

    @Parameter(title: "Hành động")
    var action: String

    init() {
        self.action = "evolve"
    }

    init(action: String) {
        self.action = action
    }

    func perform() async throws -> some IntentResult {
        let range = SharedStore.todayClockRange()
        for activity in Activity<PixelLiveAttributes>.activities {
            var next = activity.content.state
            next.clockStart = range.start
            next.clockEnd = range.end

            switch action {
            case "evolve":
                next.stage = (next.stage + 1) % 4
                next.rotationSteps += 1
                next.pulseToggle.toggle()
            case "cycle":
                let all = DynamicEffectStyle.allCases
                if let idx = all.firstIndex(of: next.effect) {
                    next.effect = all[(idx + 1) % all.count]
                }
                next.stage = 2
                next.rotationSteps += 1
                next.pulseToggle.toggle()
            default:
                next.rotationSteps += 1
                next.pulseToggle.toggle()
            }

            await activity.update(ActivityContent(state: next, staleDate: nil))
        }
        return .result()
    }
}

struct DynamicEffectView: View {
    let effect: DynamicEffectStyle
    let stage: Int
    let rotationSteps: Int
    let pulseToggle: Bool

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                switch effect {
                case .sharingan:
                    sharinganView(size: size)
                case .rinnegan:
                    rinneganView(size: size)
                case .sixEyes:
                    sixEyesView(size: size)
                case .radar:
                    radarView(size: size)
                case .arcReactor:
                    arcReactorView(size: size)
                }
            }
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func sharinganView(size: CGFloat) -> some View {
        let currentStage = stage % 4
        let rotation = Double(rotationSteps) * 120.0

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.18, blue: 0.18),
                            Color(red: 0.72, green: 0.02, blue: 0.04),
                            Color(red: 0.25, green: 0.0, blue: 0.02)
                        ],
                        center: .center,
                        startRadius: size * 0.05,
                        endRadius: size * 0.5
                    )
                )

            Circle()
                .stroke(Color.black, lineWidth: max(size * 0.07, 1.5))

            if currentStage < 3 {
                // Sharingan 1, 2 hoặc 3 Phẩy
                Circle()
                    .stroke(Color.black.opacity(0.82), lineWidth: max(size * 0.035, 1.0))
                    .frame(width: size * 0.56, height: size * 0.56)

                let count = currentStage + 1
                ForEach(0..<count, id: \.self) { i in
                    let deg = Double(i) * (360.0 / Double(count))
                    TomoeMark(size: size * 0.16)
                        .offset(y: -size * 0.28)
                        .rotationEffect(.degrees(deg))
                }

                Circle()
                    .fill(Color.black)
                    .frame(width: size * 0.20, height: size * 0.20)
            } else {
                // Mangekyou Sharingan
                ForEach(0..<3, id: \.self) { i in
                    MangekyouBlade()
                        .fill(Color.black)
                        .frame(width: size * 0.86, height: size * 0.86)
                        .rotationEffect(.degrees(Double(i) * 120.0))
                }

                Circle()
                    .stroke(Color(red: 1.0, green: 0.16, blue: 0.18), lineWidth: max(size * 0.045, 1.2))
                    .frame(width: size * 0.24, height: size * 0.24)

                Circle()
                    .fill(Color.black)
                    .frame(width: size * 0.13, height: size * 0.13)
            }
        }
        .rotationEffect(.degrees(rotation))
        .scaleEffect(pulseToggle ? 1.04 : 0.98)
        .shadow(color: Color.red.opacity(0.65), radius: size * 0.14)
    }

    @ViewBuilder
    private func rinneganView(size: CGFloat) -> some View {
        let currentStage = stage % 4
        let rotation = Double(rotationSteps) * 60.0

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.90, green: 0.78, blue: 1.0),
                            Color(red: 0.62, green: 0.44, blue: 0.84),
                            Color(red: 0.34, green: 0.20, blue: 0.54)
                        ],
                        center: .center,
                        startRadius: size * 0.04,
                        endRadius: size * 0.5
                    )
                )

            ForEach([0.94, 0.72, 0.50, 0.28], id: \.self) { ratio in
                Circle()
                    .stroke(Color.black.opacity(0.88), lineWidth: max(size * 0.035, 1.0))
                    .frame(width: size * ratio, height: size * ratio)
            }

            if currentStage >= 2 {
                ForEach(0..<6, id: \.self) { i in
                    Circle()
                        .fill(Color.black)
                        .frame(width: size * 0.09, height: size * 0.09)
                        .offset(y: -(i % 2 == 0 ? size * 0.25 : size * 0.36))
                        .rotationEffect(.degrees(Double(i) * 60.0))
                }
            }

            Circle()
                .fill(Color.black)
                .frame(width: size * 0.12, height: size * 0.12)
        }
        .rotationEffect(.degrees(rotation))
        .scaleEffect(pulseToggle ? 1.04 : 0.98)
        .shadow(color: Color.purple.opacity(0.65), radius: size * 0.14)
    }

    @ViewBuilder
    private func sixEyesView(size: CGFloat) -> some View {
        let rotation = Double(rotationSteps) * 45.0

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white,
                            Color(red: 0.45, green: 0.92, blue: 1.0),
                            Color(red: 0.06, green: 0.48, blue: 0.88),
                            Color(red: 0.02, green: 0.14, blue: 0.38)
                        ],
                        center: .center,
                        startRadius: size * 0.06,
                        endRadius: size * 0.5
                    )
                )

            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(Color.white.opacity(i % 2 == 0 ? 0.75 : 0.35))
                    .frame(width: max(size * 0.025, 1.0), height: size * 0.26)
                    .offset(y: -size * 0.26)
                    .rotationEffect(.degrees(Double(i) * 30.0))
            }

            Circle()
                .stroke(Color.cyan.opacity(0.9), lineWidth: max(size * 0.05, 1.2))
                .frame(width: size * 0.92, height: size * 0.92)

            Circle()
                .fill(Color(red: 0.03, green: 0.10, blue: 0.24))
                .frame(width: size * 0.24, height: size * 0.24)

            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: size * 0.10, height: size * 0.10)
                .offset(x: -size * 0.09, y: -size * 0.09)
        }
        .rotationEffect(.degrees(rotation))
        .scaleEffect(pulseToggle ? 1.05 : 0.97)
        .shadow(color: Color.cyan.opacity(0.75), radius: size * 0.16)
    }

    @ViewBuilder
    private func radarView(size: CGFloat) -> some View {
        let sweep = Double(rotationSteps) * 90.0

        ZStack {
            Circle()
                .fill(Color(red: 0.02, green: 0.10, blue: 0.07))

            Circle()
                .fill(
                    AngularGradient(
                        colors: [
                            Color.clear,
                            Color(red: 0.10, green: 0.95, blue: 0.55).opacity(0.05),
                            Color(red: 0.10, green: 0.95, blue: 0.55).opacity(0.65)
                        ],
                        center: .center
                    )
                )
                .rotationEffect(.degrees(sweep))

            ForEach([0.92, 0.62, 0.32], id: \.self) { ratio in
                Circle()
                    .stroke(Color(red: 0.12, green: 0.95, blue: 0.56).opacity(0.55), lineWidth: max(size * 0.025, 0.8))
                    .frame(width: size * ratio, height: size * ratio)
            }

            Rectangle()
                .fill(Color(red: 0.12, green: 0.95, blue: 0.56).opacity(0.35))
                .frame(width: size * 0.9, height: max(size * 0.02, 0.7))
            Rectangle()
                .fill(Color(red: 0.12, green: 0.95, blue: 0.56).opacity(0.35))
                .frame(width: max(size * 0.02, 0.7), height: size * 0.9)

            Circle()
                .fill(Color(red: 0.35, green: 1.0, blue: 0.70))
                .frame(width: size * 0.11, height: size * 0.11)
                .offset(x: size * 0.18, y: -size * 0.16)
                .rotationEffect(.degrees(Double(stage) * 75.0))
        }
        .clipShape(Circle())
        .shadow(color: Color.green.opacity(0.55), radius: size * 0.12)
    }

    @ViewBuilder
    private func arcReactorView(size: CGFloat) -> some View {
        let rotation = Double(rotationSteps) * 60.0

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white,
                            Color(red: 0.25, green: 0.88, blue: 1.0),
                            Color(red: 0.03, green: 0.18, blue: 0.32)
                        ],
                        center: .center,
                        startRadius: size * 0.05,
                        endRadius: size * 0.5
                    )
                )

            Circle()
                .stroke(
                    Color(red: 0.35, green: 0.95, blue: 1.0),
                    style: StrokeStyle(lineWidth: max(size * 0.11, 2.0), dash: [size * 0.14, size * 0.07])
                )
                .frame(width: size * 0.76, height: size * 0.76)
                .rotationEffect(.degrees(rotation))

            Circle()
                .stroke(Color.white, lineWidth: max(size * 0.04, 1.0))
                .frame(width: size * 0.42, height: size * 0.42)

            Circle()
                .fill(Color.white)
                .frame(width: size * 0.22, height: size * 0.22)
        }
        .scaleEffect(pulseToggle ? 1.05 : 0.97)
        .shadow(color: Color.cyan.opacity(0.8), radius: size * 0.16)
    }
}

private struct TomoeMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black)
                .frame(width: size, height: size)
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.1))
                path.addQuadCurve(
                    to: CGPoint(x: size * 1.15, y: size * 0.65),
                    control: CGPoint(x: size * 1.05, y: -size * 0.1)
                )
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.5, y: size * 0.65),
                    control: CGPoint(x: size * 0.85, y: size * 0.45)
                )
                path.closeSubpath()
            }
            .fill(Color.black)
            .frame(width: size, height: size)
        }
    }
}

private struct MangekyouBlade: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.48

        path.move(to: CGPoint(x: cx, y: cy))
        path.addQuadCurve(
            to: CGPoint(x: cx + r * 0.12, y: cy - r),
            control: CGPoint(x: cx - r * 0.45, y: cy - r * 0.55)
        )
        path.addQuadCurve(
            to: CGPoint(x: cx + r * 0.34, y: cy - r * 0.12),
            control: CGPoint(x: cx + r * 0.36, y: cy - r * 0.52)
        )
        path.closeSubpath()
        return path
    }
}
