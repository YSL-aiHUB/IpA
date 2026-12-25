import Foundation
import SwiftUI
import UIKit

enum ArtSource: String, CaseIterable, Identifiable, Codable {
    case preset = "Mẫu sẵn"
    case studio = "Tự vẽ"
    case photo = "Ảnh PNG"

    var id: String { rawValue }
}

enum WidgetLayoutMode: String, CaseIterable, Identifiable, Codable {
    case fullArt = "Tranh to"
    case hud = "Bảng HUD"
    case quote = "Tranh + Chữ"

    var id: String { rawValue }
}

enum PixelPreset: String, CaseIterable, Identifiable, Codable {
    case cat = "Mèo"
    case dino = "Khủng long"
    case ufo = "Đĩa bay"
    case ghost = "Bóng ma"
    case heart = "Trái tim"
    case sparkle = "Sao Y2K"
    case coffee = "Cà phê"
    case skull = "Đầu lâu"

    var id: String { rawValue }

    var grid: [String] {
        switch self {
        case .cat:
            return [
                "..#......#..",
                "..##....##..",
                "..########..",
                ".##########.",
                ".##.####.##.",
                ".####..####.",
                "..########..",
                "...######...",
                "..#######.#.",
                "..#########.",
                "..########..",
                "..##....##.."
            ]
        case .dino:
            return [
                "......#####.",
                ".....#######",
                ".....##.####",
                ".....#######",
                ".....####...",
                ".#..#######.",
                ".#..#####...",
                ".########...",
                "..#######...",
                "...#####....",
                "...##.##....",
                "...##.##...."
            ]
        case .ufo:
            return [
                "............",
                "....####....",
                "...######...",
                "..##.##.##..",
                ".##########.",
                "############",
                "##.##..##.##",
                ".##########.",
                "...##..##...",
                "..#......#..",
                ".#........#.",
                "............"
            ]
        case .ghost:
            return [
                "....####....",
                "..########..",
                ".##########.",
                ".##########.",
                ".##..##..##.",
                ".##..##..##.",
                ".##########.",
                ".##########.",
                ".##########.",
                ".##########.",
                ".##..##..##.",
                ".#...##...#."
            ]
        case .heart:
            return [
                "............",
                "..###..###..",
                ".####..####.",
                "############",
                "############",
                "############",
                ".##########.",
                "..########..",
                "...######...",
                "....####....",
                ".....##.....",
                "............"
            ]
        case .sparkle:
            return [
                ".....##.....",
                ".....##.....",
                "....####....",
                "...######...",
                "..########..",
                "############",
                "############",
                "..########..",
                "...######...",
                "....####....",
                ".....##.....",
                ".....##....."
            ]
        case .coffee:
            return [
                "...#...#....",
                "....#...#...",
                "...#...#....",
                "............",
                ".########...",
                ".##########.",
                ".########.#.",
                ".########.#.",
                ".##########.",
                ".########...",
                "..######....",
                "############"
            ]
        case .skull:
            return [
                "...######...",
                "..########..",
                ".##########.",
                ".##########.",
                ".##..##..##.",
                ".##..##..##.",
                ".####..####.",
                "..########..",
                "...######...",
                "...#.##.#...",
                "...#.##.#...",
                "............"
            ]
        }
    }
}

struct PixelArtShape: Shape {
    let grid: [String]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let rows = grid.count
        let cols = grid.first?.count ?? 1
        guard rows > 0, cols > 0 else { return path }

        let size = min(rect.width / CGFloat(cols), rect.height / CGFloat(rows))
        let xOffset = (rect.width - size * CGFloat(cols)) / 2
        let yOffset = (rect.height - size * CGFloat(rows)) / 2

        for (r, row) in grid.enumerated() {
            for (c, char) in row.enumerated() where char == "#" {
                path.addRect(CGRect(
                    x: xOffset + CGFloat(c) * size,
                    y: yOffset + CGFloat(r) * size,
                    width: size + 0.35,
                    height: size + 0.35
                ))
            }
        }
        return path
    }
}

struct WidgetConfig: Codable {
    var artSource: ArtSource = .preset
    var preset: PixelPreset = .cat
    var customGrid: [String] = PixelPreset.cat.grid
    var layoutMode: WidgetLayoutMode = .hud
    var titleText: String = "PIXEL LOCK"
    var subtitleText: String = ""
    var autoTimeMood: Bool = true
    var useCountdown: Bool = false
    var targetDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    var showCircularRing: Bool = true
    var showGlassFrame: Bool = false
    var isPixelSharp: Bool = true
    var isMonochrome: Bool = true
    var scale: Double = 1.0
}

enum SharedStore {
    private static let configKey = "pixellock_pro_config_v2"

    static var appGroupID: String {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.pixellock.pro"
        let baseID = bundleID.hasSuffix(".widget")
            ? String(bundleID.dropLast(".widget".count))
            : bundleID
        return "group.\(baseID)"
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private static var imageURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent("custom_sticker_v2.png")
    }

    static func saveConfig(_ config: WidgetConfig) {
        if let data = try? JSONEncoder().encode(config) {
            defaults.set(data, forKey: configKey)
        }
    }

    static func loadConfig() -> WidgetConfig {
        guard let data = defaults.data(forKey: configKey),
              let decoded = try? JSONDecoder().decode(WidgetConfig.self, from: data) else {
            return WidgetConfig()
        }
        return decoded
    }

    static func saveImage(_ image: UIImage) {
        guard let url = imageURL else { return }
        let resized = resizeImage(image, maxDimension: 480)
        if let data = resized.pngData() {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func loadImage() -> UIImage? {
        guard let url = imageURL,
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func dayProgress(for date: Date) -> Double {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let elapsed = date.timeIntervalSince(start)
        return min(max(elapsed / 86400.0, 0.0), 1.0)
    }

    static func asciiBar(progress: Double, slots: Int = 8) -> String {
        let filled = Int((progress * Double(slots)).rounded())
        let clamped = min(max(filled, 0), slots)
        return String(repeating: "█", count: clamped) + String(repeating: "░", count: slots - clamped)
    }

    static func daysRemaining(until target: Date, from now: Date) -> Int {
        let cal = Calendar.current
        let startNow = cal.startOfDay(for: now)
        let startTarget = cal.startOfDay(for: target)
        return cal.dateComponents([.day], from: startNow, to: startTarget).day ?? 0
    }

    static func autoMood(for date: Date) -> (text: String, icon: String) {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<11:
            return ("Sáng rồi, nạp pin!", "sunrise.fill")
        case 11..<14:
            return ("Nghỉ trưa thôi nào", "sun.max.fill")
        case 14..<18:
            return ("Chiều tập trung nhé", "sparkles")
        case 18..<22:
            return ("Tối chill nhẹ thôi", "sunset.fill")
        default:
            return ("Khuya rồi ngủ sớm", "moon.stars.fill")
        }
    }

    private static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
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