import WidgetKit
import SwiftUI
import UIKit
import AppIntents

enum WidgetDataSource: String, AppEnum {
    case syncApp = "Đồng bộ từ App"
    case directEdit = "Chỉnh trực tiếp tại đây"

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Nguồn dữ liệu" }
    static var caseDisplayRepresentations: [WidgetDataSource: DisplayRepresentation] {
        [
            .syncApp: "Đồng bộ từ App",
            .directEdit: "Chỉnh trực tiếp tại đây"
        ]
    }
}

struct PixelWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "Tùy chỉnh PixelLock" }
    static var description: IntentDescription { "Đồng bộ từ app chính hoặc tùy chỉnh độc lập từng tiện ích." }

    @Parameter(title: "Chế độ", default: .syncApp)
    var dataSource: WidgetDataSource

    @Parameter(title: "Mẫu Pixel", default: .cat)
    var preset: PixelPreset

    @Parameter(title: "Bố cục", default: .hud)
    var layoutMode: WidgetLayoutMode

    @Parameter(title: "Màu Màn hình chính", default: .gameboy)
    var homeTheme: HomeTheme

    @Parameter(title: "Tiêu đề", default: "PIXEL LOCK")
    var titleText: String

    @Parameter(title: "Lời nhắn (trống = đổi theo giờ)", default: "")
    var subtitleText: String
}

struct PixelEntry: TimelineEntry {
    let date: Date
    let config: WidgetConfig
    let customImage: UIImage?
}

struct PixelProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PixelEntry {
        PixelEntry(date: Date(), config: WidgetConfig(), customImage: nil)
    }

    func snapshot(for configuration: PixelWidgetIntent, in context: Context) async -> PixelEntry {
        loadEntry(for: Date(), intent: configuration)
    }

    func timeline(for configuration: PixelWidgetIntent, in context: Context) async -> Timeline<PixelEntry> {
        let now = Date()
        let base = loadEntry(for: now, intent: configuration)

        var entries: [PixelEntry] = []
        for step in 0..<12 {
            let entryDate = Calendar.current.date(byAdding: .minute, value: step * 30, to: now) ?? now
            entries.append(PixelEntry(date: entryDate, config: base.config, customImage: base.customImage))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    private func loadEntry(for date: Date, intent: PixelWidgetIntent) -> PixelEntry {
        var config = SharedStore.loadConfig()
        var image = SharedStore.loadImage()

        if intent.dataSource == .directEdit {
            config.artSource = .preset
            config.preset = intent.preset
            config.layoutMode = intent.layoutMode
            config.homeTheme = intent.homeTheme
            config.titleText = intent.titleText
            let trimmedSub = intent.subtitleText.trimmingCharacters(in: .whitespacesAndNewlines)
            config.autoTimeMood = trimmedSub.isEmpty
            config.subtitleText = trimmedSub
            image = nil
        }

        return PixelEntry(date: date, config: config, customImage: image)
    }
}

struct PixelLockWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: PixelEntry

    private var isHomeScreen: Bool {
        family == .systemSmall || family == .systemMedium
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                homeSmallView
            case .systemMedium:
                homeMediumView
            case .accessoryRectangular:
                rectangularView
            case .accessoryCircular:
                circularView
            case .accessoryInline:
                inlineView
            default:
                rectangularView
            }
        }
        .containerBackground(for: .widget) {
            if isHomeScreen {
                LinearGradient(
                    colors: entry.config.homeTheme.backgroundColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                Color.clear
            }
        }
    }

    @ViewBuilder
    private var homeSmallView: some View {
        let cfg = entry.config
        let theme = cfg.homeTheme
        let mood = SharedStore.autoMood(for: entry.date)
        let sub = cfg.autoTimeMood ? mood.text : cfg.subtitleText
        let progress = SharedStore.dayProgress(for: entry.date)

        VStack(spacing: 8) {
            if cfg.layoutMode == .fullArt {
                artworkView(tint: theme.foregroundColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(6)
                    .scaleEffect(cfg.scale)
            } else {
                HStack {
                    Text(cfg.titleText.isEmpty ? "PIXEL" : cfg.titleText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.foregroundColor)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: mood.icon)
                        .font(.caption2)
                        .foregroundStyle(theme.secondaryColor)
                }

                artworkView(tint: theme.foregroundColor)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.cardTint))
                    .scaleEffect(cfg.scale)

                if cfg.layoutMode == .hud {
                    if cfg.useCountdown {
                        let days = SharedStore.daysRemaining(until: cfg.targetDate, from: entry.date)
                        Text(days >= 0 ? "Còn \(days) ngày" : "Qua \(-days) ngày")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.secondaryColor)
                    } else {
                        Text("\(SharedStore.asciiBar(progress: progress, slots: 6)) \(Int(progress * 100))%")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(theme.secondaryColor)
                    }
                } else {
                    Text(sub.isEmpty ? "Tự do sáng tạo" : sub)
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(theme.foregroundColor.opacity(0.85))
                        .lineLimit(1)
                }
            }
        }
    }

    @ViewBuilder
    private var homeMediumView: some View {
        let cfg = entry.config
        let theme = cfg.homeTheme
        let mood = SharedStore.autoMood(for: entry.date)
        let sub = cfg.autoTimeMood ? mood.text : cfg.subtitleText
        let progress = SharedStore.dayProgress(for: entry.date)

        if cfg.layoutMode == .fullArt {
            artworkView(tint: theme.foregroundColor)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(8)
                .scaleEffect(cfg.scale)
        } else {
            HStack(spacing: 14) {
                artworkView(tint: theme.foregroundColor)
                    .frame(width: 82, height: 82)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 16).fill(theme.cardTint))
                    .scaleEffect(cfg.scale)

                VStack(alignment: .leading, spacing: 6) {
                    Text(cfg.titleText.isEmpty ? "PIXEL LOCK" : cfg.titleText)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.foregroundColor)
                        .lineLimit(1)

                    if cfg.layoutMode == .hud {
                        if cfg.useCountdown {
                            let days = SharedStore.daysRemaining(until: cfg.targetDate, from: entry.date)
                            Text(days >= 0 ? "Còn \(days) ngày nữa" : "Đã qua \(-days) ngày")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundStyle(theme.secondaryColor)
                        } else {
                            Text("\(SharedStore.asciiBar(progress: progress)) \(Int(progress * 100))%")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundStyle(theme.secondaryColor)
                        }
                    }

                    Text(sub.isEmpty ? "Tự do sáng tạo" : sub)
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(theme.foregroundColor.opacity(0.88))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private var rectangularView: some View {
        let cfg = entry.config
        let mood = SharedStore.autoMood(for: entry.date)
        let sub = cfg.autoTimeMood ? mood.text : cfg.subtitleText
        let progress = SharedStore.dayProgress(for: entry.date)

        Group {
            switch cfg.layoutMode {
            case .fullArt:
                artworkView(tint: .primary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .scaleEffect(cfg.scale)

            case .hud:
                HStack(spacing: 8) {
                    artworkView(tint: .primary)
                        .frame(width: 42, height: 42)
                        .scaleEffect(cfg.scale)

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(cfg.titleText.isEmpty ? "PIXEL LOCK" : cfg.titleText)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .lineLimit(1)

                        if cfg.useCountdown {
                            let days = SharedStore.daysRemaining(until: cfg.targetDate, from: entry.date)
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
                HStack(spacing: 8) {
                    artworkView(tint: .primary)
                        .frame(width: 44, height: 44)
                        .scaleEffect(cfg.scale)

                    VStack(alignment: .leading, spacing: 2) {
                        if !cfg.titleText.isEmpty {
                            Text(cfg.titleText)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .lineLimit(1)
                        }
                        Text(sub.isEmpty ? "Tự do sáng tạo" : sub)
                            .font(.system(size: 12, design: .rounded))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(cfg.showGlassFrame ? 6 : 0)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(cfg.showGlassFrame ? Color.white.opacity(0.14) : Color.clear)
        )
    }

    @ViewBuilder
    private var circularView: some View {
        ZStack {
            if entry.config.showCircularRing {
                Circle()
                    .stroke(.primary.opacity(0.25), lineWidth: 3)
                    .padding(2)
                Circle()
                    .trim(from: 0, to: SharedStore.dayProgress(for: entry.date))
                    .stroke(.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(2)
            }
            artworkView(tint: .primary)
                .padding(entry.config.showCircularRing ? 11 : 6)
                .scaleEffect(entry.config.scale)
        }
    }

    @ViewBuilder
    private var inlineView: some View {
        let cfg = entry.config
        let mood = SharedStore.autoMood(for: entry.date)
        if cfg.useCountdown {
            let days = SharedStore.daysRemaining(until: cfg.targetDate, from: entry.date)
            let title = cfg.titleText.isEmpty ? "Đếm ngược" : cfg.titleText
            Label("\(title): \(max(days, 0)) ngày", systemImage: "hourglass")
        } else if cfg.autoTimeMood {
            Label(mood.text, systemImage: mood.icon)
        } else {
            let text = cfg.subtitleText.isEmpty ? cfg.preset.rawValue : cfg.subtitleText
            Label(text, systemImage: "sparkles")
        }
    }

    @ViewBuilder
    private func artworkView(tint: Color) -> some View {
        switch entry.config.artSource {
        case .preset:
            PixelArtShape(grid: entry.config.preset.grid).fill(tint)
        case .studio:
            PixelArtShape(grid: entry.config.customGrid).fill(tint)
        case .photo:
            if let img = entry.customImage {
                if entry.config.isMonochrome {
                    Image(uiImage: img)
                        .renderingMode(.template)
                        .interpolation(entry.config.isPixelSharp ? .none : .high)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(tint)
                } else {
                    Image(uiImage: img)
                        .renderingMode(.original)
                        .interpolation(entry.config.isPixelSharp ? .none : .high)
                        .resizable()
                        .scaledToFit()
                }
            } else {
                PixelArtShape(grid: entry.config.preset.grid).fill(tint)
            }
        }
    }
}

@main
struct PixelLockWidget: Widget {
    let kind = "PixelLockWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: PixelWidgetIntent.self, provider: PixelProvider()) { entry in
            PixelLockWidgetView(entry: entry)
        }
        .configurationDisplayName("PixelLock Pro")
        .description("Tranh Pixel Art tự vẽ, sticker nét mảnh và bảng HUD cho Màn hình chính & Màn hình khóa.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryCircular,
            .accessoryInline
        ])
    }
}

@main
struct PixelLockWidgetBundle: WidgetBundle {
    var body: some Widget {
        PixelLockWidget()
        PixelLiveActivityWidget()
    }
}