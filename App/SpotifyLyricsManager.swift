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
    private let scopes = "user-read-currently-playing user-read-playback-state user-read-email user-read-private"

    @Published var clientID: String {
        didSet {
            let cleaned = clientID
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "\"", with: "")
            UserDefaults.standard.set(cleaned, forKey: "rio_spotify_client_id")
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

    // Thông tin tài khoản Spotify thực tế đang đăng nhập
    @Published var accountName: String = "Chưa kiểm tra"
    @Published var accountEmail: String = "—"
    @Published var accountProduct: String = "—"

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
        accountName = UserDefaults.standard.string(forKey: "rio_spotify_acc_name") ?? "Chưa kiểm tra"
        accountEmail = UserDefaults.standard.string(forKey: "rio_spotify_acc_email") ?? "—"
        accountProduct = UserDefaults.standard.string(forKey: "rio_spotify_acc_prod") ?? "—"
        isAuthorized = (accessToken != nil && !(accessToken ?? "").isEmpty)
        log("Spotify Engine v5.1 • Auth: \(isAuthorized ? "Đã có token" : "Chưa đăng nhập")")
    }

    func log(_ message: String) {
        let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        debugLogs.insert("[\(time)] \(message)", at: 0)
        if debugLogs.count > 35 {
            debugLogs.removeLast()
        }
        statusText = message
    }

    func copyLogsToClipboard() {
        let header = "RIO OS Spotify Log | ClientID len: \(cleanedClientID.count) | Acc: \(accountEmail) (\(accountProduct))\n"
        UIPasteboard.general.string = header + debugLogs.joined(separator: "\n")
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        log("Đã sao chép toàn bộ log vào bộ nhớ tạm.")
    }

    private var cleanedClientID: String {
        clientID
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\"", with: "")
    }

    func openSpotifyApp() {
        if let url = URL(string: "spotify://"), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
            log("Đã chuyển sang ứng dụng Spotify.")
        } else if let web = URL(string: "https://open.spotify.com") {
            UIApplication.shared.open(web)
        }
    }

    // MARK: - Ủy quyền qua Safari bên ngoài (ép chọn/kiểm tra đúng tài khoản)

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
        let cid = cleanedClientID
        guard cid.count >= 20 else {
            log("Client ID chưa hợp lệ (trống hoặc quá ngắn). Hãy dán đúng 32 ký tự từ Spotify Dashboard.")
            isSyncing = false
            return
        }

        // Xóa token cũ trước khi cấp mới để tránh giữ quyền cũ
        accessToken = nil
        refreshToken = nil
        tokenExpiry = .distantPast
        isAuthorized = false

        let verifier = Self.generateCodeVerifier()
        pendingVerifier = verifier
        let challenge = Self.generateCodeChallenge(from: verifier)

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: cid),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "show_dialog", value: "true")
        ]

        guard let authURL = components.url else { return }
        log("Mở Safari ủy quyền (show_dialog=true). Kiểm tra đúng tên nick Spotify rồi bấm Đồng ý.")
        UIApplication.shared.open(authURL)
    }

    func handleCallbackURL(_ url: URL) {
        guard url.scheme?.lowercased() == "riolock" else { return }
        log("Nhận callback từ Safari: \(url.host ?? "spotify-callback")")

        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else {
            log("Callback rỗng, không có tham số.")
            return
        }

        if let err = items.first(where: { $0.name == "error" })?.value {
            log("Spotify trả về lỗi ủy quyền: \(err)")
            isSyncing = false
            return
        }

        guard let code = items.first(where: { $0.name == "code" })?.value else {
            log("Không tìm thấy authorization code trong callback.")
            return
        }

        guard let verifier = pendingVerifier, !verifier.isEmpty else {
            log("Thiếu PKCE verifier (do app bị đóng). Hãy bấm Ủy quyền lại 1 lần.")
            return
        }

        Task {
            await exchangeCodeForToken(code: code, verifier: verifier, clientID: cleanedClientID)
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
        accountName = "Chưa kiểm tra"
        accountEmail = "—"
        accountProduct = "—"
        UserDefaults.standard.removeObject(forKey: "rio_spotify_acc_name")
        UserDefaults.standard.removeObject(forKey: "rio_spotify_acc_email")
        UserDefaults.standard.removeObject(forKey: "rio_spotify_acc_prod")
        log("Đã xóa sạch phiên & token Spotify cũ.")
    }

    // MARK: - Chẩn đoán 3 bước chi tiết

    func runFullDiagnostic() async {
        log("━━ BẮT ĐẦU CHẨN ĐOÁN 3 BƯỚC ━━")
        guard let token = await ensureValidToken(), !token.isEmpty else {
            log("[1/3] ❌ Chưa có Token. Hãy bấm 'Ủy quyền qua Safari'.")
            return
        }
        log("[1/3] ✓ Token sẵn sàng (hết hạn sau \(max(Int(tokenExpiry.timeIntervalSinceNow / 60), 0)) phút).")

        let profileOK = await fetchUserProfile(token: token)
        if !profileOK {
            return
        }

        await fetchCurrentlyPlaying(verbose: true)
    }

    @discardableResult
    func fetchUserProfile(token: String) async -> Bool {
        var req = URLRequest(url: URL(string: "https://api.spotify.com/v1/me")!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0

            if code == 200,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let name = json["display_name"] as? String ?? "Spotify User"
                let email = json["email"] as? String ?? "Không hiện email"
                let prod = json["product"] as? String ?? "free"

                accountName = name
                accountEmail = email
                accountProduct = prod.uppercased()
                UserDefaults.standard.set(name, forKey: "rio_spotify_acc_name")
                UserDefaults.standard.set(email, forKey: "rio_spotify_acc_email")
                UserDefaults.standard.set(prod.uppercased(), forKey: "rio_spotify_acc_prod")

                log("[2/3] ✓ Tài khoản: \(name) | Email: \(email) (\(prod.uppercased()))")
                return true
            } else {
                let detail = Self.extractErrorDetail(from: data)
                log("[2/3] ❌ /v1/me HTTP \(code): \(detail)")
                if code == 403 {
                    log("👉 Kiểm tra lại: 1) Đúng tài khoản đang đăng nhập Safari chưa? 2) Đã tích 'Web API' và bấm Save trên Dashboard chưa?")
                }
                return false
            }
        } catch {
            log("[2/3] ❌ Lỗi mạng /v1/me: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - Vòng lặp đồng bộ

    func startSyncing() {
        demoTask?.cancel()
        guard isAuthorized else {
            authorizeExternally()
            return
        }
        isSyncing = true
        log("Bật vòng lặp đồng bộ Spotify Lyric...")
        SilentBackgroundKeeper.shared.setActive(keepAliveInBackground)

        pollTask?.cancel()
        tickTask?.cancel()

        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.fetchCurrentlyPlaying(verbose: false)
                try? await Task.sleep(nanoseconds: 2_800_000_000)
            }
        }

        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.updateCurrentLyricAndPush()
                try? await Task.sleep(nanoseconds: 800_000_000)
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
        log("Đã dừng đồng bộ Spotify Lyric.")
    }

    func startDemoLyric() {
        stopSyncing()
        let demoLines = [
            ("RIO OS Live Lyric", "♪ Dynamic Island Lyric đang hoạt động"),
            ("RIO OS Live Lyric", "♪ Đồng bộ mượt mà theo từng câu hát"),
            ("RIO OS Live Lyric", "♪ Created by RIO • @Rioysl"),
            ("RIO OS Live Lyric", "♪ Bật nhạc Spotify để chạy lời thật!")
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
                try? await Task.sleep(nanoseconds: 2_400_000_000)
            }
        }
    }

    // MARK: - OAuth Token Exchange & Refresh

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
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["access_token"] as? String {
                accessToken = token
                if let refresh = json["refresh_token"] as? String {
                    refreshToken = refresh
                }
                let expiresIn = json["expires_in"] as? Double ?? 3600
                tokenExpiry = Date().addingTimeInterval(expiresIn - 60)
                pendingVerifier = nil
                isAuthorized = true
                log("HTTP \(codeHTTP): Nhận Access Token thành công!")

                // Tự kiểm tra ngay tài khoản thực tế + bài đang phát
                let ok = await fetchUserProfile(token: token)
                if ok {
                    startSyncing()
                }
            } else {
                let detail = Self.extractErrorDetail(from: data)
                log("HTTP \(codeHTTP) lỗi đổi token: \(detail)")
                isSyncing = false
            }
        } catch {
            log("Lỗi mạng đổi token: \(error.localizedDescription)")
            isSyncing = false
        }
    }

    private func ensureValidToken() async -> String? {
        if let token = accessToken, !token.isEmpty, Date() < tokenExpiry {
            return token
        }
        guard let refresh = refreshToken, !refresh.isEmpty, !cleanedClientID.isEmpty else {
            return accessToken
        }

        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Self.formEncode([
            "client_id": cleanedClientID,
            "grant_type": "refresh_token",
            "refresh_token": refresh
        ])

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            let codeHTTP = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if codeHTTP == 200,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let token = json["access_token"] as? String {
                accessToken = token
                if let newRefresh = json["refresh_token"] as? String {
                    refreshToken = newRefresh
                }
                let expiresIn = json["expires_in"] as? Double ?? 3600
                tokenExpiry = Date().addingTimeInterval(expiresIn - 60)
                return token
            } else {
                log("Refresh token thất bại HTTP \(codeHTTP): \(Self.extractErrorDetail(from: data))")
            }
        } catch {}
        return accessToken
    }

    // MARK: - Fetch Track (có fallback /v1/me/player) & Synced Lyrics

    func fetchCurrentlyPlaying(verbose: Bool = false) async {
        guard let token = await ensureValidToken(), !token.isEmpty else {
            if verbose { log("Chưa có Access Token hợp lệ.") }
            return
        }

        let primaryURL = URL(string: "https://api.spotify.com/v1/me/player/currently-playing?additional_types=track,episode")!
        let fallbackURL = URL(string: "https://api.spotify.com/v1/me/player?additional_types=track,episode")!

        let primaryResult = await requestPlayback(url: primaryURL, token: token)

        switch primaryResult {
        case .success(let json):
            await applyPlaybackJSON(json, verbose: verbose)

        case .noContent:
            // Thử dự phòng /v1/me/player
            let fallbackResult = await requestPlayback(url: fallbackURL, token: token)
            switch fallbackResult {
            case .success(let json):
                await applyPlaybackJSON(json, verbose: verbose)
            case .noContent:
                isPlaying = false
                if verbose || currentTrackID.isEmpty {
                    log("[3/3] HTTP 204: Spotify đang không phát nhạc (hãy mở Spotify bấm Play & tắt Private Session).")
                }
            case .error(let code, let detail):
                handlePlaybackError(code: code, detail: detail)
            }

        case .error(let code, let detail):
            handlePlaybackError(code: code, detail: detail)
        }
    }

    private enum PlaybackFetchResult {
        case success([String: Any])
        case noContent
        case error(Int, String)
    }

    private func requestPlayback(url: URL, token: String) async -> PlaybackFetchResult {
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 204 || data.isEmpty {
                return .noContent
            }
            if code == 200,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return .success(json)
            }
            return .error(code, Self.extractErrorDetail(from: data))
        } catch {
            return .error(-1, error.localizedDescription)
        }
    }

    private func handlePlaybackError(code: Int, detail: String) {
        if code == 401 {
            tokenExpiry = .distantPast
            log("HTTP 401 (Hết hạn token): \(detail)")
        } else if code == 403 {
            log("HTTP 403 (Spotify từ chối): \(detail)")
            if accountEmail == "—" {
                log("👉 Bấm 'Chẩn đoán 3 bước' để xem đúng email đang đăng nhập trên Safari.")
            } else {
                log("👉 Nick đang đăng nhập là: \(accountEmail) (\(accountProduct)). Kiểm tra đúng email này trong User Management & đã tích Web API.")
            }
        } else {
            log("HTTP \(code): \(detail)")
        }
    }

    private func applyPlaybackJSON(_ json: [String: Any], verbose: Bool) async {
        let playingType = json["currently_playing_type"] as? String ?? "track"
        guard let item = json["item"] as? [String: Any] else {
            if verbose {
                log("[3/3] Spotify đang phát loại '\(playingType)' (quảng cáo/file nội bộ) nên chưa có thông tin bài hát.")
            }
            return
        }

        let trackID = item["id"] as? String ?? (item["uri"] as? String ?? "")
        let name = item["name"] as? String ?? "Đang phát"
        let durationMs = item["duration_ms"] as? Double ?? 180_000
        let progressMs = json["progress_ms"] as? Double ?? 0
        let playing = json["is_playing"] as? Bool ?? false

        let artists = (item["artists"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
        let showName = (item["show"] as? [String: Any])?["name"] as? String
        let artistString = !artists.isEmpty ? artists.joined(separator: ", ") : (showName ?? "Spotify")

        trackTitle = name
        artistName = artistString
        isPlaying = playing
        baseProgress = progressMs / 1000.0
        baseDuration = max(durationMs / 1000.0, 1.0)
        lastFetchDate = Date()

        let isNewTrack = (trackID != currentTrackID && !trackID.isEmpty)
        if isNewTrack {
            currentTrackID = trackID
            syncedLines = []
            currentLyric = "♪ \(name)"
            nextLyric = artistString
            log("[3/3] ✓ Đang phát: \"\(name)\" — \(artistString)")

            if let album = item["album"] as? [String: Any],
               let images = album["images"] as? [[String: Any]],
               let urlStr = (images.dropFirst().first ?? images.first)?["url"] as? String,
               let imgURL = URL(string: urlStr) {
                Task { await self.downloadCover(from: imgURL) }
            }

            // Đẩy ngay lên Dynamic Island trước khi chờ tải xong lyric
            let now = Date()
            let start = now.addingTimeInterval(-max(baseProgress, 0))
            await pushLiveActivity(trackStart: start, trackEnd: start.addingTimeInterval(baseDuration))

            await fetchSyncedLyrics(artist: artists.first ?? artistString, track: name, duration: baseDuration)
            await updateCurrentLyricAndPush(force: true)
        } else if verbose {
            log("[3/3] ✓ Đang đồng bộ: \"\(name)\" (\(playing ? "Đang phát" : "Tạm dừng")) • \(syncedLines.count) câu lyric.")
            await updateCurrentLyricAndPush(force: true)
        }
    }

    private func downloadCover(from url: URL) async {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let img = UIImage(data: data) {
                coverImage = img
                SharedStore.saveSpotifyCover(img)
                lastPushedTrackID = ""
                await updateCurrentLyricAndPush(force: true)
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
            log("LRCLIB: Tải thành công \(parsed.count) câu lyric đồng bộ.")
            return
        }

        var searchComp = URLComponents(string: "https://lrclib.net/api/search")!
        searchComp.queryItems = [URLQueryItem(name: "q", value: "\(track) \(artist)")]
        guard let searchURL = searchComp.url else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: searchURL)
            if let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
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
            log("LRCLIB: Chưa có lời đồng bộ cho bài này — hiển thị tên bài hát.")
        } catch {}
    }

    private func requestLrcLib(url: URL) async -> [LyricLine]? {
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let synced = json["syncedLyrics"] as? String, !synced.isEmpty else {
                return nil
            }
            return Self.parseLRC(synced)
        } catch {
            return nil
        }
    }

    private func updateCurrentLyricAndPush(force: Bool = false) async {
        guard (isSyncing || force), !currentTrackID.isEmpty else { return }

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

        let needsPush = force || (currentLyric != lastPushedLyric) || (currentTrackID != lastPushedTrackID)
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

    private static func extractErrorDetail(from data: Data) -> String {
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let errObj = json["error"] as? [String: Any], let msg = errObj["message"] as? String {
                return msg
            }
            if let desc = json["error_description"] as? String {
                return desc
            }
            if let errStr = json["error"] as? String {
                return errStr
            }
        }
        let raw = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "Phản hồi rỗng từ Spotify" : String(raw.prefix(180))
    }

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