import Foundation
import SwiftUI
import ActivityKit
import UIKit

struct LyricSearchCandidate: Identifiable, Hashable {
    let id: Int
    let trackName: String
    let artistName: String
    let albumName: String
    let duration: TimeInterval
    let syncedLyrics: String
    let plainLyrics: String

    var hasSyncedTimestamps: Bool {
        !syncedLyrics.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

@MainActor
final class UniversalLyricManager: ObservableObject {
    static let shared = UniversalLyricManager()

    @Published var searchQuery: String = ""
    @Published var isSearching: Bool = false
    @Published var searchResults: [LyricSearchCandidate] = []

    @Published var trackTitle: String = "Chưa chọn bài hát"
    @Published var artistName: String = "Tìm tên bài hoặc dán link Spotify / YouTube"
    @Published var coverImage: UIImage? = SharedStore.loadSpotifyCover()

    @Published var lines: [LyricLine] = []
    @Published var activeLineIndex: Int = 0
    @Published var currentLyric: String = "♪ Chọn bài hát để chạy lời lên Island"
    @Published var nextLyric: String = "RIO OS • @Rioysl"

    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 180
    @Published var isPlaying: Bool = false
    @Published var keepAliveInBackground: Bool = true {
        didSet {
            UserDefaults.standard.set(keepAliveInBackground, forKey: "rio_universal_bg")
            if isPlaying {
                SilentBackgroundKeeper.shared.setActive(keepAliveInBackground)
            }
        }
    }
    @Published var statusMessage: String = "Sẵn sàng tìm bài cho Spotify Free & YouTube."

    private var anchorElapsed: TimeInterval = 0
    private var anchorDate: Date = Date()
    private var tickTask: Task<Void, Never>?
    private var lastPushedLine: String = ""
    private var controlObserver: NSObjectProtocol?

    private init() {
        keepAliveInBackground = UserDefaults.standard.object(forKey: "rio_universal_bg") as? Bool ?? true

        controlObserver = NotificationCenter.default.addObserver(
            forName: .rioLyricControl,
            object: nil,
            queue: .main
        ) { [weak self] notif in
            guard let action = notif.userInfo?["action"] as? String else { return }
            Task { @MainActor in
                self?.handleExternalControl(action)
            }
        }
    }

    // MARK: - Dán link Spotify Free / YouTube tự động bắt bài

    func pasteAndAutoDetect() {
        guard let raw = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else {
            statusMessage = "Bộ nhớ tạm đang trống. Hãy bấm Chia sẻ → Sao chép liên kết ở Spotify hoặc YouTube."
            return
        }
        searchQuery = raw
        Task {
            await searchFromInput(raw)
        }
    }

    func searchFromInput(_ rawInput: String) async {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }

        isSearching = true
        searchResults = []

        var resolvedQuery = input
        var preloadedThumbURL: URL?

        if let linkURL = extractFirstURL(from: input) {
            statusMessage = "Đang đọc thông tin bài hát từ liên kết..."
            if let meta = await resolveLinkMetadata(url: linkURL) {
                resolvedQuery = meta.query
                preloadedThumbURL = meta.thumbnailURL
                statusMessage = "Đã bắt được bài: \(meta.query) — đang tải lời đồng bộ..."
            } else {
                statusMessage = "Không đọc được tiêu đề từ link, hãy nhập trực tiếp tên bài hát."
                isSearching = false
                return
            }
        } else {
            statusMessage = "Đang tìm lời bài hát trên LRCLIB..."
        }

        await searchLRCLIB(query: resolvedQuery, preloadedThumbURL: preloadedThumbURL)
        isSearching = false
    }

    // MARK: - Chọn bài & Chạy Lyric đồng bộ

    func selectCandidate(_ item: LyricSearchCandidate, customThumbURL: URL? = nil) {
        trackTitle = item.trackName
        artistName = item.artistName
        duration = max(item.duration, 30)

        let parsed: [LyricLine]
        if item.hasSyncedTimestamps {
            parsed = Self.parseLRC(item.syncedLyrics)
        } else {
            parsed = Self.buildEstimatedLines(from: item.plainLyrics, duration: duration)
        }

        lines = parsed
        activeLineIndex = 0
        anchorElapsed = 0
        currentTime = 0
        anchorDate = Date()
        lastPushedLine = ""

        if let first = parsed.first {
            currentLyric = first.text
            nextLyric = parsed.count > 1 ? parsed[1].text : "♪ • RIO"
        } else {
            currentLyric = "♪ \(item.trackName)"
            nextLyric = item.artistName
        }

        statusMessage = item.hasSyncedTimestamps
            ? "Đã tải \(parsed.count) câu lyric chuẩn nhịp! Bấm Bắt đầu hoặc chạm đúng câu đang phát."
            : "Đã tải \(parsed.count) dòng lời ước lượng. Dùng nút -1s/+1s để căn nhịp."

        Task {
            if let url = customThumbURL {
                await downloadCover(from: url)
            } else {
                await fetchITunesArtwork(track: item.trackName, artist: item.artistName)
            }
            await pushToDynamicIsland(force: true)
        }

        startPlayback(from: 0)
    }

    func startPlayback(from seconds: TimeInterval? = nil) {
        guard !lines.isEmpty else {
            statusMessage = "Hãy tìm và chọn 1 bài hát trước."
            return
        }

        // Tắt Spotify Premium polling để tránh đè trạng thái Dynamic Island
        if SpotifyLyricsManager.shared.isSyncing {
            SpotifyLyricsManager.shared.stopSyncing()
        }

        let startSec = min(max(seconds ?? currentTime, 0), duration)
        anchorElapsed = startSec
        currentTime = startSec
        anchorDate = Date()
        isPlaying = true

        SilentBackgroundKeeper.shared.setActive(keepAliveInBackground)
        updateActiveLine(for: startSec)
        Task { await pushToDynamicIsland(force: true) }

        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.tick()
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
        }
    }

    func pausePlayback() {
        guard isPlaying else { return }
        let nowElapsed = min(anchorElapsed + Date().timeIntervalSince(anchorDate), duration)
        anchorElapsed = nowElapsed
        currentTime = nowElapsed
        isPlaying = false
        tickTask?.cancel()
        tickTask = nil
        SilentBackgroundKeeper.shared.setActive(false)
        Task { await pushToDynamicIsland(force: true) }
    }

    func togglePlayPause() {
        if isPlaying {
            pausePlayback()
        } else {
            startPlayback()
        }
    }

    func seek(to seconds: TimeInterval) {
        let clamped = min(max(seconds, 0), duration)
        anchorElapsed = clamped
        currentTime = clamped
        anchorDate = Date()
        updateActiveLine(for: clamped)
        Task { await pushToDynamicIsland(force: true) }
    }

    func jumpToLine(_ line: LyricLine) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if isPlaying {
            seek(to: line.time)
        } else {
            startPlayback(from: line.time)
        }
    }

    func nudge(by delta: TimeInterval) {
        let base = isPlaying ? anchorElapsed + Date().timeIntervalSince(anchorDate) : currentTime
        seek(to: base + delta)
        let sign = delta >= 0 ? "+" : ""
        statusMessage = "Đã căn nhịp \(sign)\(String(format: "%.1f", delta))s (mốc \(Self.formatTime(currentTime)))."
    }

    func stopLiveActivity() {
        pausePlayback()
        Task {
            for act in Activity<PixelLiveAttributes>.activities {
                await act.end(nil, dismissalPolicy: .immediate)
            }
            statusMessage = "Đã tắt Live Activity Lyric."
        }
    }

    func openExternalApp(scheme: String, fallbackWeb: String) {
        if let url = URL(string: scheme), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else if let web = URL(string: fallbackWeb) {
            UIApplication.shared.open(web)
        }
    }

    // MARK: - Xử lý nút bấm từ Dynamic Island & Màn hình khóa

    private func handleExternalControl(_ action: String) {
        switch action {
        case "rewind":
            nudge(by: -1.0)
        case "forward":
            nudge(by: 1.0)
        case "playPause":
            togglePlayPause()
        default:
            break
        }
    }

    // MARK: - Vòng lặp cập nhật từng câu lyric

    private func tick() async {
        guard isPlaying else { return }
        let elapsed = anchorElapsed + Date().timeIntervalSince(anchorDate)
        if elapsed >= duration {
            currentTime = duration
            pausePlayback()
            return
        }
        currentTime = elapsed
        let changed = updateActiveLine(for: elapsed)
        if changed {
            await pushToDynamicIsland(force: false)
        }
    }

    @discardableResult
    private func updateActiveLine(for elapsed: TimeInterval) -> Bool {
        guard !lines.isEmpty else { return false }
        var idx = 0
        for (i, line) in lines.enumerated() {
            if line.time <= elapsed + 0.25 {
                idx = i
            } else {
                break
            }
        }
        activeLineIndex = idx
        let newCurrent = lines[idx].text
        let newNext = (idx + 1 < lines.count) ? lines[idx + 1].text : "♪ • RIO (@Rioysl)"
        let changed = (newCurrent != currentLyric)
        currentLyric = newCurrent
        nextLyric = newNext
        return changed
    }

    private func pushToDynamicIsland(force: Bool) async {
        if !force && currentLyric == lastPushedLine { return }
        lastPushedLine = currentLyric

        let now = Date()
        let clockRange = SharedStore.todayClockRange(from: now)
        let trackStart = now.addingTimeInterval(-max(currentTime, 0))
        let trackEnd = max(trackStart.addingTimeInterval(max(duration, 10)), now.addingTimeInterval(1))
        let existing = Activity<PixelLiveAttributes>.activities

        if let first = existing.first {
            var next = first.content.state
            next.mode = .spotifyLyrics
            next.trackTitle = trackTitle
            next.artistName = artistName
            next.currentLyric = currentLyric
            next.nextLyric = nextLyric
            next.isPlaying = isPlaying
            next.trackStart = trackStart
            next.trackEnd = trackEnd
            next.hasAlbumArt = (coverImage != nil)
            next.clockStart = clockRange.start
            next.clockEnd = clockRange.end

            for act in existing {
                await act.update(ActivityContent(state: next, staleDate: nil))
            }
        } else {
            let state = PixelLiveAttributes.ContentState(
                mode: .spotifyLyrics,
                eyeCombo: .sasukeDual,
                mood: .glare,
                gazeX: 0,
                gazeY: 0,
                blinkAmount: 0,
                stepCounter: 0,
                title: "RIO",
                subtitle: "@Rioysl",
                showSecondsClock: true,
                showColorPhoto: false,
                compactMode: .dualEyes,
                theme: .crimson,
                clockStart: clockRange.start,
                clockEnd: clockRange.end,
                trackTitle: trackTitle,
                artistName: artistName,
                currentLyric: currentLyric,
                nextLyric: nextLyric,
                isPlaying: isPlaying,
                trackStart: trackStart,
                trackEnd: trackEnd,
                hasAlbumArt: (coverImage != nil)
            )
            do {
                _ = try Activity.request(
                    attributes: PixelLiveAttributes(createdAt: now),
                    content: ActivityContent(state: state, staleDate: nil),
                    pushType: nil
                )
            } catch {
                statusMessage = "Lỗi bật Live Activity: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - API LRCLIB, oEmbed (YouTube & Spotify Free) & iTunes Artwork

    private func searchLRCLIB(query: String, preloadedThumbURL: URL?) async {
        var components = URLComponents(string: "https://lrclib.net/api/search")!
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        guard let url = components.url else { return }

        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let rawList = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                statusMessage = "Không tìm thấy bài hát trên LRCLIB. Thử rút gọn tên bài hát nhé."
                return
            }

            var parsed: [LyricSearchCandidate] = []
            for entry in rawList {
                let id = entry["id"] as? Int ?? Int.random(in: 1...999_999)
                let name = entry["trackName"] as? String ?? ""
                let artist = entry["artistName"] as? String ?? ""
                let album = entry["albumName"] as? String ?? ""
                let dur = entry["duration"] as? Double ?? 180
                let synced = entry["syncedLyrics"] as? String ?? ""
                let plain = entry["plainLyrics"] as? String ?? ""
                guard !name.isEmpty, (!synced.isEmpty || !plain.isEmpty) else { continue }
                parsed.append(
                    LyricSearchCandidate(
                        id: id,
                        trackName: name,
                        artistName: artist,
                        albumName: album,
                        duration: dur,
                        syncedLyrics: synced,
                        plainLyrics: plain
                    )
                )
            }

            // Ưu tiên bản có timestamp đồng bộ từng giây lên đầu
            parsed.sort { lhs, rhs in
                if lhs.hasSyncedTimestamps != rhs.hasSyncedTimestamps {
                    return lhs.hasSyncedTimestamps
                }
                return lhs.duration > 0 && rhs.duration <= 0
            }

            searchResults = Array(parsed.prefix(15))
            if searchResults.isEmpty {
                statusMessage = "Chưa tìm thấy lời cho \"\(query)\". Hãy thử gõ tên bài + tên ca sĩ."
            } else {
                statusMessage = "Tìm thấy \(searchResults.count) kết quả cho \"\(query)\"."
                // Nếu dán từ link Spotify/YouTube, tự chọn ngay kết quả khớp nhất đầu tiên
                if preloadedThumbURL != nil, let best = searchResults.first {
                    selectCandidate(best, customThumbURL: preloadedThumbURL)
                }
            }
        } catch {
            statusMessage = "Lỗi mạng khi tìm lời: \(error.localizedDescription)"
        }
    }

    private func resolveLinkMetadata(url: URL) async -> (query: String, thumbnailURL: URL?)? {
        let host = (url.host ?? "").lowercased()

        // 1. Liên kết YouTube / YouTube Music
        if host.contains("youtube.com") || host.contains("youtu.be") {
            var comp = URLComponents(string: "https://www.youtube.com/oembed")!
            comp.queryItems = [
                URLQueryItem(name: "url", value: url.absoluteString),
                URLQueryItem(name: "format", value: "json")
            ]
            guard let apiURL = comp.url else { return nil }
            do {
                let (data, _) = try await URLSession.shared.data(from: apiURL)
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let rawTitle = json["title"] as? String {
                    let rawAuthor = json["author_name"] as? String ?? ""
                    let cleanTitle = Self.cleanSongTitle(rawTitle)
                    let cleanAuthor = Self.cleanArtistName(rawAuthor)
                    let thumb = (json["thumbnail_url"] as? String).flatMap(URL.init(string:))
                    let query = cleanTitle.lowercased().contains(cleanAuthor.lowercased()) || cleanAuthor.isEmpty
                        ? cleanTitle
                        : "\(cleanTitle) \(cleanAuthor)"
                    return (query, thumb)
                }
            } catch {}
            return nil
        }

        // 2. Liên kết Spotify Free (open.spotify.com hoặc spotify.link rút gọn)
        if host.contains("spotify.com") || host.contains("spotify.link") {
            var targetURL = url
            if host.contains("spotify.link") {
                if let (_, resp) = try? await URLSession.shared.data(from: url),
                   let finalURL = resp.url {
                    targetURL = finalURL
                }
            }

            var comp = URLComponents(string: "https://open.spotify.com/oembed")!
            comp.queryItems = [URLQueryItem(name: "url", value: targetURL.absoluteString)]
            guard let apiURL = comp.url else { return nil }
            do {
                let (data, _) = try await URLSession.shared.data(from: apiURL)
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let rawTitle = json["title"] as? String {
                    let thumb = (json["thumbnail_url"] as? String).flatMap(URL.init(string:))
                    let clean = Self.cleanSongTitle(rawTitle)
                    return (clean, thumb)
                }
            } catch {}
        }

        return nil
    }

    private func fetchITunesArtwork(track: String, artist: String) async {
        var comp = URLComponents(string: "https://itunes.apple.com/search")!
        comp.queryItems = [
            URLQueryItem(name: "term", value: "\(track) \(artist)"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = comp.url else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]],
               let art100 = results.first?["artworkUrl100"] as? String {
                let art300 = art100.replacingOccurrences(of: "100x100", with: "300x300")
                if let imgURL = URL(string: art300) {
                    await downloadCover(from: imgURL)
                }
            }
        } catch {}
    }

    private func downloadCover(from url: URL) async {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let img = UIImage(data: data) {
                coverImage = img
                SharedStore.saveSpotifyCover(img)
                await pushToDynamicIsland(force: true)
            }
        } catch {}
    }

    // MARK: - Helpers

    private func extractFirstURL(from text: String) -> URL? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return detector.firstMatch(in: text, options: [], range: range)?.url
    }

    private static func cleanSongTitle(_ raw: String) -> String {
        var s = raw
        let patterns = [
            #"\([^)]*(official|video|audio|lyric|lyrics|mv|hd|4k|visualizer|live|ver\.?)[^)]*\)"#,
            #"\[[^\]]*(official|video|audio|lyric|lyrics|mv|hd|4k|visualizer|live)[^\]]*\]"#,
            #"\|\s*official.*$"#,
            #"-\s*official.*$"#
        ]
        for pat in patterns {
            if let regex = try? NSRegularExpression(pattern: pat, options: [.caseInsensitive]) {
                let range = NSRange(location: 0, length: (s as NSString).length)
                s = regex.stringByReplacingMatches(in: s, options: [], range: range, withTemplate: "")
            }
        }
        return s
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func cleanArtistName(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: " - Topic", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "VEVO", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "Official", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func parseLRC(_ text: String) -> [LyricLine] {
        var result: [LyricLine] = []
        let rawLines = text.components(separatedBy: .newlines)
        let pattern = #"\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        for rawLine in rawLines {
            let nsLine = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: nsLine.length))
            guard !matches.isEmpty else { continue }

            let lyricPart = regex.stringByReplacingMatches(
                in: rawLine,
                range: NSRange(location: 0, length: nsLine.length),
                withTemplate: ""
            ).trimmingCharacters(in: .whitespacesAndNewlines)

            let cleanText = lyricPart.isEmpty ? "♪ • • •" : lyricPart

            for match in matches {
                let minStr = nsLine.substring(with: match.range(at: 1))
                let secStr = nsLine.substring(with: match.range(at: 2))
                var ms: Double = 0
                if match.range(at: 3).location != NSNotFound {
                    let fracStr = nsLine.substring(with: match.range(at: 3))
                    ms = (Double(fracStr) ?? 0) / pow(10.0, Double(fracStr.count))
                }
                let total = (Double(minStr) ?? 0) * 60.0 + (Double(secStr) ?? 0) + ms
                result.append(LyricLine(time: total, text: cleanText))
            }
        }
        return result.sorted { $0.time < $1.time }
    }

    private static func buildEstimatedLines(from plain: String, duration: TimeInterval) -> [LyricLine] {
        let nonEmpty = plain
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !nonEmpty.isEmpty else { return [] }
        let usable = max(duration - 8.0, Double(nonEmpty.count) * 2.0)
        let step = usable / Double(nonEmpty.count)
        return nonEmpty.enumerated().map { idx, text in
            LyricLine(time: 4.0 + Double(idx) * step, text: text)
        }
    }

    static func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded()), 0)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}