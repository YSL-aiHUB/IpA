import WidgetKit
import SwiftUI
import UIKit

struct PixelEntry: TimelineEntry {
    let date: Date
    let config: WidgetConfig
    let customImage: UIImage?
}

struct PixelProvider: TimelineProvider {
    func placeholder(in context: Context) -> PixelEntry {
        PixelEntry(date: Date(), config: WidgetConfig(), customImage: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PixelEntry) -> Void) {
        completion(loadEntry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PixelEntry>) -> Void) {
        let now = Date()
        let config = SharedStore.loadConfig()
        let image = SharedStore.loadImage()

        var entries: [PixelEntry] = []
        for step in 0..<12 {
            let entryDate = Calendar.current.date(byAdding: .minute, value: step * 30, to: now) ?? now
            entries.append(PixelEntry(date: entryDate, config: config, customImage: image))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func loadEntry(for date: Date) -> PixelEntry {
        PixelEntry(
            date: date,
            config: SharedStore.loadConfig(),
            customImage: SharedStore.loadImage()
        )
    }
}

struct PixelLockWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: PixelEntry

    var body: some View {
        Group {
            switch family {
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
        .widgetBackgroundCompat()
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
                artworkView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .scaleEffect(cfg.scale)

            case .hud:
                HStack(spacing: 8) {
                    artworkView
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
                    artworkView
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
            artworkView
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
    private var artworkView: some View {
        switch entry.config.artSource {
        case .preset:
            PixelArtShape(grid: entry.config.preset.grid).fill(.primary)
        case .studio:
            PixelArtShape(grid: entry.config.customGrid).fill(.primary)
        case .photo:
            if let img = entry.customImage {
                Image(uiImage: img)
                    .renderingMode(entry.config.isMonochrome ? .template : .original)
                    .interpolation(entry.config.isPixelSharp ? .none : .high)
                    .resizable()
                    .scaledToFit()
            } else {
                PixelArtShape(grid: entry.config.preset.grid).fill(.primary)
            }
        }
    }
}

extension View {
    @ViewBuilder
    func widgetBackgroundCompat() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(.clear, for: .widget)
        } else {
            self
        }
    }
}

@main
struct PixelLockWidget: Widget {
    let kind = "PixelLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PixelProvider()) { entry in
            PixelLockWidgetView(entry: entry)
        }
        .configurationDisplayName("PixelLock Pro")
        .description("Tranh Pixel Art tự vẽ, sticker nét mảnh và bảng HUD Màn hình khóa.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}