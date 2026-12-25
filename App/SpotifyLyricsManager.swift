import Foundation
import SwiftUI
import CryptoKit
import ActivityKit
import UIKit

struct LyricLine: Identifiable, Hashable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}

@MainActor
final class SpotifyLyricsManager: ObservableObject {
    static let shared = SpotifyLyricsManager()

    let redirectURI = "riolock://spotify-callback"
    private let scopes = "user-read-currently-playing user-read-playback-state"

    @Published var clientID: String {
        didSet {
            UserDefaults.standard.set(clientID.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "rio_spotify_client_id")
        }
    }
    @Published var isAuthorized: Bool = false
    @Published var isSyncing: Bool = false
    @Published var keepAliveInBackground: Bool = true {
        didSet {
            UserDefaults.standard.set(keepAliveInBackground, forKey: "rio_spotify_bg_keepalive")
            if isSyncing {
                SilentBackgroundKeeper.shared.setActive(keepAliveInBackground)
            }
        }
    }

    @Published var trackTitle: String = "Chưa phát nhạc"
    @Published var artistName: String = "Mở Spotify và bấm Play 1 bài hát"
    @Published var currentLyric: String = "♪ Chờ tín hiệu từ Spotify..."
    @Published var nextLyric: String = "RIO OS • @Rioysl"
    @Published var isPlaying: Bool = false
    @Published var coverImage: UIImage? = SharedStore.loadSpotifyCover()
    @Published var statusText: String = "Sẵn sàng kết nối Spotify."
    @Published var debugLogs: [String] = []

    private var accessToken: String? {
        get { UserDefaults.standard.string(forKey: "rio_spotify_access") }
        set { UserDefaults.standard.set(newValue, forKey: "rio_spotify_access") }
    }
    private var refreshToken: String? {
        get { UserDefaults.standard.string(forKey: "rio_spotify_refresh") }
        set { UserDefaults.standard.set(newValue, forKey: "rio_spotify_refresh") }
    }
    private var tokenExpiry: Date {
        get { Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: "rio_spotify_expiry")) }
        set { UserDefaults.standard.set(newValue.timeIntervalSince1970, forKey: "rio_spotify_expiry") }
    }
    private var pendingVerifier: String? {
        get { UserDefaults.standard.string(forKey: "rio_spotify_pkce_verifier") }
        set { UserDefaults.standard.set(newValue, forKey: "rio_spotify_pkce_verifier") }
    }

    private var pollTask: Task<Void, Never>?
    private var tickTask: Task<Void, Never>?
    private var demoTask: Task<Void, Never>?

    private var currentTrackID: String = ""
    private var syncedLines: [LyricLine] = []
    private var baseProgress: TimeInterval = 0
    private var baseDuration: TimeInterval = 180
    private var lastFetchDate: Date = Date()
    private var lastPushedLyric: String = ""
    private var lastPushedTrackID: String = ""

    private init() {
        clientID = UserDefaults.standard.string(forKey: "rio_spotify_client_id") ?? ""
        keepAliveInBackground = UserDefaults.standard.object(forKey: "rio_spotify_bg_keepalive") as? Bool ?? true
        isAuthorized = (accessToken != nil && !(accessToken ?? "").isEmpty)
        log("Khởi tạo Spotify Engine • Auth: \(isAuthorized ? "Đã ủy quyền" : "Chưa")")
    }

    func log(_ message: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        debugLogs.insert("[\(time)] \(message)", at: 0)
        if debugLogs.count > 25 {
            debugLogs.removeLast()
        }
        statusText = message
    }

    func openSpotifyApp() {
        if let url = URL(string: "spotify://"), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
            log("Đã chuyển sang ứng dụng Spotify.")
        } else if let web = URL(string: "https://open.spotify.com") {
            UIApplication.shared.open(web)
        }
    }

    // MARK: - Ủy quyền mở thẳng Safari / Spotify bên ngoài app

    func toggleLyricsMode(enabled: Bool) {
        if enabled {
            if isAuthorized {
                startSyncing()
            } else {
                authorizeExternally()
            }
        } else {
            stopSyncing()
        }
    }

    func authorizeExternally() {
        let trimmedID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            log("Thiếu Spotify Client ID! Hãy dán Client ID trước.")
            isSyncing = false
            return
        }

        let verifier = Self.generateCodeVerifier()
        pendingVerifier = verifier
        let challenge = Self.generateCodeChallenge(from: verifier)

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: trimmedID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "show_dialog", value: "true")
        ]

        guard let authURL = components.url else { return }
        log("Đang mở Safari/Spotify để ủy quyền... Hãy bấm Đồng ý rồi quay lại RIO Lock.")
        UIApplication.shared.open(authURL)
    }

    func handleCallbackURL(_ url: URL) {
        guard url.scheme?.lowercased() == "riolock" else { return }
        log("Nhận callback từ Spotify: \(url.host ?? "ok")")

        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            log("Callback không chứa tham số hợp lệ.")
            return
        }

        if let err = items.first(where: { $0.name == "error" })?.value {
            log("Spotify trả về lỗi ủy quyền: \(err)")
            isSyncing = false
            return
        }

        guard let code = items.first(where: { $0.name == "code" })?.value else {
            log("Không tìm thấy mã code trong callback.")
            return
        }

        guard let verifier = pendingVerifier, !verifier.isEmpty else {
            log("Mất mã PKCE verifier, hãy bấm Ủy quyền lại 1 lần.")
            return
        }

        let trimmedID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            await exchangeCodeForToken(code: code, verifier: verifier, clientID: trimmedID)
        }
    }

    func disconnectSpotify() {
        stopSyncing()
        accessToken = nil
        refreshToken = nil
        pendingVerifier = nil
        tokenExpiry = .distantPast
        isAuthorized = false
        currentTrackID = ""
        log("Đã ngắt kết nối tài khoản Spotify.")
    }

    // MARK: - Vòng lặp đồng bộ

    func startSyncing() {
        demoTask?.cancel()
        guard isAuthorized else {
            authorizeExternally()
            return
        }
        isSyncing = true
        log("Đang đồng bộ Spotify Lyric lên Dynamic Island...")
        SilentBackgroundKeeper.shared.setActive(keepAliveInBackground)

        pollTask?.cancel()
        tickTask?.cancel()

        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.fetchCurrentlyPlaying()
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
        }

        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.updateCurrentLyricAndPush()
                try? await Task.sleep(nanoseconds: 850_000_000)
            }
        }
    }

    func stopSyncing() {
        isSyncing = false
        pollTask?.cancel()
        tickTask?.cancel()
        demoTask?.cancel()
        pollTask = nil
        tickTask = nil
        demoTask = nil
        SilentBackgroundKeeper.shared.setActive(false)
        log("Đã tạm dừng chạy lyric Spotify.")
    }

    /// Chạy thử 1 đoạn lyric mẫu ngay lập tức lên Dynamic Island để kiểm tra hiển thị
    func startDemoLyric() {
        stopSyncing()
        let demoLines = [
            ("RIO OS Live Lyric", "♪ Hệ thống Lyric Dynamic Island hoạt động"),
            ("RIO OS Live Lyric", "♪ Đồng bộ mượt mà theo từng câu hát"),
            ("RIO OS Live Lyric", "♪ Created by RIO • @Rioysl"),
            ("RIO OS Live Lyric", "♪ Giờ chỉ cần phát nhạc trên Spotify!")
        ]
        log("Đang chạy Demo Lyric lên Dynamic Island...")

        demoTask = Task { [weak self] in
            guard let self else { return }
            let now = Date()
            for (idx, item) in demoLines.enumerated() {
                if Task.isCancelled { break }
                self.trackTitle = item.0
                self.artistName = "RIO • @Rioysl"
                self.currentLyric = item.1
                self.nextLyric = idx + 1 < demoLines.count ? demoLines[idx + 1].1 : "♪ Kết thúc Demo"
                self.isPlaying = true
                await self.pushLiveActivity(
                    trackStart: now,
                    trackEnd: now.addingTimeInterval(20)
                )
                try? await Task.sleep(nanoseconds: 2_500_000_000)
            }
        }
    }

    // MARK: - Spotify OAuth Token

    private func exchangeCodeForToken(code: String, verifier: String, clientID: String) async {
        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Self.formEncode([
            "client_id": clientID,
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": redirectURI,
            "code_verifier": verifier
        ])

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let codeHTTP = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["access_token"] as? String {
                accessToken = token
                if let refresh = json["refresh_token"] as? String {
                    refreshToken = refresh
                }
                let expiresIn = json["expires_in"] as? Double ?? 3600
                tokenExpiry = Date().addingTimeInterval(expiresIn - 60)
                pendingVerifier = nil
                isAuthorized = true
                log("HTTP \(codeHTTP): Ủy quyền Spotify thành công!")
                startSyncing()
            } else {
                let raw = String(data: data, encoding: .utf8) ?? ""
                log("HTTP \(codeHTTP) lỗi đổi token: \(raw)")
                isSyncing = false
            }
        } catch {
            log("Lỗi mạng đổi token: \(error.localizedDescription)")
            isSyncing = false
        }
    }

    private func ensureValidToken() async -> String? {
        if let token = accessToken, Date() < tokenExpiry {
            return token
        }
        guard let refresh = refreshToken, !clientID.isEmpty else {
            return accessToken
        }

        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Self.formEncode([
            "client_id": clientID.trimmingCharacters(in: .whitespacesAndNewlines),
            "grant_type": "refresh_token",
            "refresh_token": refresh
        ])

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["access_token"] as? String {
                accessToken = token
                if let newRefresh = json["refresh_token"] as? String {
                    refreshToken = newRefresh
                }
                let expiresIn = json["expires_in"] as? Double ?? 3600
                tokenExpiry = Date().addingTimeInterval(expiresIn - 60)
                return token
            }
        } catch {}
        return accessToken
    }

    // MARK: - Fetch Track & Synced Lyrics

    func fetchCurrentlyPlaying() async {
        guard let token = await ensureValidToken() else {
            log("Chưa có Access Token hợp lệ.")
            return
        }

        var req = URLRequest(url: URL(string: "https://api.spotify.com/v1/me/player/currently-playing?additional_types=track")!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse else { return }

            switch http.statusCode {
            case 204:
                isPlaying = false
                if currentTrackID.isEmpty {
                    log("HTTP 204: Spotify chưa phát nhạc (mở Spotify bấm Play & tắt Private Session).")
                }
                return
            case 401:
                tokenExpiry = .distantPast
                log("HTTP 401: Token hết hạn, đang tự làm mới...")
                return
            case 403:
                log("HTTP 403: Vào Spotify Dashboard → Settings → User Management → thêm email Spotify của bạn.")
                return
            case 200:
                break
            default:
                let body = String(data: data, encoding: .utf8) ?? ""
                log("HTTP \(http.statusCode): \(body.prefix(120))")
                return
            }

            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let item = json["item"] as? [String: Any] else {
                return
            }

            let trackID = item["id"] as? String ?? ""
            let name = item["name"] as? String ?? "Đang phát"
            let durationMs = item["duration_ms"] as? Double ?? 180_000
            let progressMs = json["progress_ms"] as? Double ?? 0
            let playing = json["is_playing"] as? Bool ?? false

            let artists = (item["artists"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
            let artistString = artists.joined(separator: ", ")

            trackTitle = name
            artistName = artistString
            isPlaying = playing
            baseProgress = progressMs / 1000.0
            baseDuration = max(durationMs / 1000.0, 1.0)
            lastFetchDate = Date()

            if trackID != currentTrackID && !trackID.isEmpty {
                currentTrackID = trackID
                syncedLines = []
                currentLyric = "♪ \(name)"
                nextLyric = artistString
                log("HTTP 200: Đang phát \"\(name)\" — \(artistString)")

                if let album = item["album"] as? [String: Any],
                   let images = album["images"] as? [[String: Any]],
                   let urlStr = (images.dropFirst().first ?? images.first)?["url"] as? String,
                   let imgURL = URL(string: urlStr) {
                    Task { await self.downloadCover(from: imgURL) }
                }

                await fetchSyncedLyrics(artist: artists.first ?? artistString, track: name, duration: baseDuration)
            }
        } catch {
            log("Lỗi kết nối Spotify API: \(error.localizedDescription)")
        }
    }

    private func downloadCover(from url: URL) async {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let img = UIImage(data: data) {
                coverImage = img
                SharedStore.saveSpotifyCover(img)
                lastPushedTrackID = ""
            }
        } catch {}
    }

    private func fetchSyncedLyrics(artist: String, track: String, duration: TimeInterval) async {
        var components = URLComponents(string: "https://lrclib.net/api/get")!
        components.queryItems = [
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "track_name", value: track),
            URLQueryItem(name: "duration", value: String(Int(duration.rounded())))
        ]

        if let url = components.url, let parsed = await requestLrcLib(url: url), !parsed.isEmpty {
            syncedLines = parsed
            log("LRCLIB: Đã tải \(parsed.count) câu lyric đồng bộ.")
            return
        }

        var searchComp = URLComponents(string: "https://lrclib.net/api/search")!
        searchComp.queryItems = [URLQueryItem(name: "q", value: "\(track) \(artist)")]
        guard let searchURL = searchComp.url else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: searchURL)
            if let list = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                for entry in list {
                    if let lrc = entry["syncedLyrics"] as? String, !lrc.isEmpty {
                        syncedLines = Self.parseLRC(lrc)
                        if !syncedLines.isEmpty {
                            log("LRCLIB Search: Khớp \(syncedLines.count) câu lyric.")
                            return
                        }
                    }
                }
            }
            log("LRCLIB: Bài này chưa có lyric đồng bộ, hiển thị tên bài hát.")
        } catch {}
    }

    private func requestLrcLib(url: URL) async -> [LyricLine]? {
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let synced = json["syncedLyrics"] as? String, !synced.isEmpty else {
                return nil
            }
            return Self.parseLRC(synced)
        } catch {
            return nil
        }
    }

    private func updateCurrentLyricAndPush() async {
        guard isSyncing, !currentTrackID.isEmpty else { return }

        let elapsed = isPlaying ? baseProgress + Date().timeIntervalSince(lastFetchDate) : baseProgress

        if !syncedLines.isEmpty {
            var currentIdx = 0
            for (idx, line) in syncedLines.enumerated() {
                if line.time <= elapsed + 0.35 {
                    currentIdx = idx
                } else {
                    break
                }
            }
            currentLyric = syncedLines[currentIdx].text
            nextLyric = (currentIdx + 1 < syncedLines.count) ? syncedLines[currentIdx + 1].text : "♪ • RIO"
        } else {
            currentLyric = "♪ \(trackTitle)"
            nextLyric = artistName
        }

        let needsPush = (currentLyric != lastPushedLyric) || (currentTrackID != lastPushedTrackID)
        guard needsPush else { return }

        lastPushedLyric = currentLyric
        lastPushedTrackID = currentTrackID

        let now = Date()
        let trackStart = now.addingTimeInterval(-max(elapsed, 0))
        let trackEnd = trackStart.addingTimeInterval(baseDuration)
        await pushLiveActivity(trackStart: trackStart, trackEnd: trackEnd)
    }

    private func pushLiveActivity(trackStart: Date, trackEnd: Date) async {
        let now = Date()
        let clockRange = SharedStore.todayClockRange(from: now)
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
                log("Lỗi bật Live Activity: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Helpers

    private static func parseLRC(_ text: String) -> [LyricLine] {
        var result: [LyricLine] = []
        let lines = text.components(separatedBy: .newlines)
        let pattern = #"\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        for rawLine in lines {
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

    private static func generateCodeVerifier() -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return String((0..<64).map { _ in chars.randomElement()! })
    }

    private static func generateCodeChallenge(from verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func formEncode(_ params: [String: String]) -> Data? {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        let body = params.map { key, value in
            let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(k)=\(v)"
        }.joined(separator: "&")
        return body.data(using: .utf8)
    }
}