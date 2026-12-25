import Foundation
import SwiftUI
import UIKit
import AppIntents

enum ArtSource: String, CaseIterable, Identifiable, Codable {
    case preset = "Mẫu sẵn"
    case studio = "Tự vẽ"
    case photo = "Ảnh PNG"

    var id: String { rawValue }
}

enum WidgetLayoutMode: String, CaseIterable, Identifiable, Codable, AppEnum {
    case fullArt = "Tranh to"
    case hud = "Bảng HUD"
    case quote = "Tranh + Chữ"

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Bố cục tiện ích" }
    static var caseDisplayRepresentations: [WidgetLayoutMode: DisplayRepresentation] {
        [
            .fullArt: "Tranh to",
            .hud: "Bảng HUD",
            .quote: "Tranh + Chữ"
        ]
    }
}

enum HomeTheme: String, CaseIterable, Identifiable, Codable, AppEnum {
    case gameboy = "GameBoy"
    case cyber = "Cyber Neon"
    case sakura = "Sakura"
    case dark = "Tối giản Đen"
    case paper = "Giấy Sáng"

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Màu Màn hình chính" }
    static var caseDisplayRepresentations: [HomeTheme: DisplayRepresentation] {
        [
            .gameboy: "GameBoy Retro",
            .cyber: "Cyber Neon",
            .sakura: "Sakura Pastel",
            .dark: "Tối giản Đen",
            .paper: "Giấy Sáng"
        ]
    }

    var backgroundColors: [Color] {
        switch self {
        case .gameboy:
            return [Color(red: 0.61, green: 0.74, blue: 0.06), Color(red: 0.55, green: 0.67, blue: 0.06)]
        case .cyber:
            return [Color(red: 0.05, green: 0.07, blue: 0.14), Color(red: 0.11, green: 0.06, blue: 0.22)]
        case .sakura:
            return [Color(red: 1.0, green: 0.90, blue: 0.94), Color(red: 0.98, green: 0.82, blue: 0.89)]
        case .dark:
            return [Color(red: 0.09, green: 0.09, blue: 0.11), Color(red: 0.04, green: 0.04, blue: 0.05)]
        case .paper:
            return [Color(red: 0.97, green: 0.95, blue: 0.90), Color(red: 0.93, green: 0.90, blue: 0.84)]
        }
    }

    var foregroundColor: Color {
        switch self {
        case .gameboy: return Color(red: 0.06, green: 0.22, blue: 0.06)
        case .cyber: return Color(red: 0.16, green: 0.96, blue: 0.92)
        case .sakura: return Color(red: 0.56, green: 0.14, blue: 0.30)
        case .dark: return .white
        case .paper: return Color(red: 0.14, green: 0.13, blue: 0.12)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .gameboy: return Color(red: 0.19, green: 0.38, blue: 0.19)
        case .cyber: return Color(red: 0.96, green: 0.38, blue: 0.84)
        case .sakura: return Color(red: 0.75, green: 0.28, blue: 0.45)
        case .dark: return Color.white.opacity(0.72)
        case .paper: return Color(red: 0.42, green: 0.39, blue: 0.35)
        }
    }

    var cardTint: Color {
        switch self {
        case .gameboy: return Color(red: 0.06, green: 0.22, blue: 0.06).opacity(0.12)
        case .cyber: return Color.white.opacity(0.08)
        case .sakura: return Color.white.opacity(0.45)
        case .dark: return Color.white.opacity(0.10)
        case .paper: return Color.black.opacity(0.06)
        }
    }
}

enum PixelPreset: String, CaseIterable, Identifiable, Codable, AppEnum {
    case cat = "Mèo"
    case dino = "Khủng long"
    case ufo = "Đĩa bay"
    case ghost = "Bóng ma"
    case heart = "Trái tim"
    case sparkle = "Sao Y2K"
    case coffee = "Cà phê"
    case skull = "Đầu lâu"
    case butterfly = "Bướm"
    case music = "Nốt nhạc"

    var id: String { rawValue }

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Mẫu Pixel Art" }
    static var caseDisplayRepresentations: [PixelPreset: DisplayRepresentation] {
        [
            .cat: "Mèo",
            .dino: "Khủng long",
            .ufo: "Đĩa bay",
            .ghost: "Bóng ma",
            .heart: "Trái tim",
            .sparkle: "Sao Y2K",
            .coffee: "Cà phê",
            .skull: "Đầu lâu",
            .butterfly: "Bướm",
            .music: "Nốt nhạc"
        ]
    }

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
        case .butterfly:
            return [
                "............",
                ".###....###.",
                "#####..#####",
                "#####..#####",
                ".####..####.",
                "..########..",
                "...######...",
                "..########..",
                ".####..####.",
                ".###....###.",
                "..##....##..",
                "............"
            ]
        case .music:
            return [
                "....########",
                "....########",
                "....##....##",
                "....##....##",
                "....##....##",
                "....##....##",
                "..####..####",
                ".#####.#####",
                ".#####.#####",
                "..###...###.",
                "............",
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
    var homeTheme: HomeTheme = .gameboy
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
    var updatedAt: Date = Date()
}

enum SharedStore {
    private static let configKey = "pixellock_pro_config_v25"
    private static let configFileName = "pixellock_config_v25.json"
    private static let imageFileName = "custom_sticker_v25.png"

    static var resolvedAppGroupID: String? {
        for candidate in candidateAppGroupIDs() {
            if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: candidate) != nil {
                return candidate
            }
        }
        return nil
    }

    static var sharedContainerURL: URL? {
        guard let groupID = resolvedAppGroupID else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    private static var localDocumentsURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    }

    private static func candidateAppGroupIDs() -> [String] {
        var candidates: [String] = []

        func appendUnique(_ id: String) {
            let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.contains("*"), !candidates.contains(trimmed) else { return }
            candidates.append(trimmed)
        }

        // 1. Đọc trực tiếp App Group từ embedded.mobileprovision của app hoặc extension
        for group in groupsFromEmbeddedProvision(in: Bundle.main.bundleURL) {
            appendUnique(group)
        }

        // 2. Nếu đang chạy trong Widget (.appex), đọc thêm từ app mẹ (.app)
        if Bundle.main.bundleURL.pathExtension == "appex" {
            let hostAppURL = Bundle.main.bundleURL
                .deletingLastPathComponent()
                .deletingLastPathComponent()
            for group in groupsFromEmbeddedProvision(in: hostAppURL) {
                appendUnique(group)
            }
            if let hostBundleID = Bundle(url: hostAppURL)?.bundleIdentifier {
                appendUnique("group.\(hostBundleID)")
            }
        }

        // 3. Tự chuẩn hóa Bundle ID (xử lý cả dạng .widget ở cuối lẫn .widget.TEAMID ở giữa)
        if let bundleID = Bundle.main.bundleIdentifier {
            if bundleID.contains(".widget.") {
                let normalized = bundleID.replacingOccurrences(of: ".widget.", with: ".")
                appendUnique("group.\(normalized)")
            }
            if bundleID.hasSuffix(".widget") {
                let normalized = String(bundleID.dropLast(".widget".count))
                appendUnique("group.\(normalized)")
            }
            appendUnique("group.\(bundleID)")
        }

        // 4. App Group mặc định của project
        appendUnique("group.com.pixellock.pro")

        return candidates
    }

    private static func groupsFromEmbeddedProvision(in bundleURL: URL) -> [String] {
        let provisionURL = bundleURL.appendingPathComponent("embedded.mobileprovision")
        guard let data = try? Data(contentsOf: provisionURL),
              let content = String(data: data, encoding: .isoLatin1),
              let startRange = content.range(of: "<plist"),
              let endRange = content.range(of: "</plist>") else {
            return []
        }

        let plistString = String(content[startRange.lowerBound..<endRange.upperBound])
        guard let plistData = plistString.data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else {
            return []
        }
        return groups
    }

    static func saveConfig(_ config: WidgetConfig) {
        var copy = config
        copy.updatedAt = Date()
        guard let data = try? JSONEncoder().encode(copy) else { return }

        // Ghi thẳng ra file trong App Group (đồng bộ tức thì, không bị cache)
        if let dir = sharedContainerURL {
            let fileURL = dir.appendingPathComponent(configFileName)
            try? data.write(to: fileURL, options: .atomic)
        }
        if let groupID = resolvedAppGroupID, let sharedDefaults = UserDefaults(suiteName: groupID) {
            sharedDefaults.set(data, forKey: configKey)
        }
        // Bản sao cục bộ cho app
        if let localDir = localDocumentsURL {
            try? data.write(to: localDir.appendingPathComponent(configFileName), options: .atomic)
        }
        UserDefaults.standard.set(data, forKey: configKey)
    }

    static func loadConfig() -> WidgetConfig {
        let decoder = JSONDecoder()

        if let dir = sharedContainerURL,
           let data = try? Data(contentsOf: dir.appendingPathComponent(configFileName)),
           let decoded = try? decoder.decode(WidgetConfig.self, from: data) {
            return decoded
        }
        if let groupID = resolvedAppGroupID,
           let data = UserDefaults(suiteName: groupID)?.data(forKey: configKey),
           let decoded = try? decoder.decode(WidgetConfig.self, from: data) {
            return decoded
        }
        if let localDir = localDocumentsURL,
           let data = try? Data(contentsOf: localDir.appendingPathComponent(configFileName)),
           let decoded = try? decoder.decode(WidgetConfig.self, from: data) {
            return decoded
        }
        if let data = UserDefaults.standard.data(forKey: configKey),
           let decoded = try? decoder.decode(WidgetConfig.self, from: data) {
            return decoded
        }
        return WidgetConfig()
    }

    static func saveImage(_ image: UIImage) {
        let resized = resizeImage(image, maxDimension: 480)
        guard let data = resized.pngData() else { return }
        if let dir = sharedContainerURL {
            try? data.write(to: dir.appendingPathComponent(imageFileName), options: .atomic)
        }
        if let localDir = localDocumentsURL {
            try? data.write(to: localDir.appendingPathComponent(imageFileName), options: .atomic)
        }
    }

    static func loadImage() -> UIImage? {
        if let dir = sharedContainerURL,
           let data = try? Data(contentsOf: dir.appendingPathComponent(imageFileName)),
           let img = UIImage(data: data) {
            return img
        }
        if let localDir = localDocumentsURL,
           let data = try? Data(contentsOf: localDir.appendingPathComponent(imageFileName)),
           let img = UIImage(data: data) {
            return img
        }
        return nil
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
