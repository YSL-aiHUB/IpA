import SwiftUI
import AVFoundation
import UIKit

struct VideoBackgroundView: View {
    var dimOpacity: Double = 0.52

    var body: some View {
        ZStack {
            if VideoBackgroundView.bundledVideoURL != nil {
                LoopingVideoLayerView(url: VideoBackgroundView.bundledVideoURL!)
                    .ignoresSafeArea()
            } else {
                // Nền dự phòng nếu bạn chưa kịp tải file bg.mp4 lên GitHub
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.02, blue: 0.06),
                        Color(red: 0.12, green: 0.02, blue: 0.05),
                        Color(red: 0.03, green: 0.02, blue: 0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }

            Color.black.opacity(dimOpacity)
                .ignoresSafeArea()
        }
    }

    static var bundledVideoURL: URL? {
        if let exact = Bundle.main.url(forResource: "bg", withExtension: "mp4") {
            return exact
        }
        return Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil)?.first
    }
}

private struct LoopingVideoLayerView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PlayerContainerView {
        PlayerContainerView(url: url)
    }

    func updateUIView(_ uiView: PlayerContainerView, context: Context) {}
}

private final class PlayerContainerView: UIView {
    private let playerLayer = AVPlayerLayer()
    private var queuePlayer: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var observer: NSObjectProtocol?

    init(url: URL) {
        super.init(frame: .zero)
        backgroundColor = .black

        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])

        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true
        player.automaticallyWaitsToMinimizeStalling = false
        player.actionAtItemEnd = .none

        looper = AVPlayerLooper(player: player, templateItem: item)
        queuePlayer = player

        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)

        player.play()

        observer = NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak player] _ in
            player?.play()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}

/// Giữ app sống nhẹ nhàng ở nền để đồng bộ câu lyric Spotify lên Dynamic Island mà không làm dừng nhạc
final class SilentBackgroundKeeper {
    static let shared = SilentBackgroundKeeper()
    private var audioPlayer: AVAudioPlayer?

    func setActive(_ active: Bool) {
        if active {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        if audioPlayer?.isPlaying == true { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let wavData = Self.makeSilentWAV(durationSeconds: 1)
            let player = try AVAudioPlayer(data: wavData)
            player.numberOfLoops = -1
            player.volume = 0.0
            player.prepareToPlay()
            player.play()
            audioPlayer = player
        } catch {
            // Không gián đoạn nếu thiết bị từ chối audio session
        }
    }

    private func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    }

    private static func makeSilentWAV(durationSeconds: Int) -> Data {
        let sampleRate: UInt32 = 8000
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let dataSize = sampleRate * UInt32(durationSeconds) * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let chunkSize = 36 + dataSize

        var data = Data()
        data.append(contentsOf: "RIFF".utf8)
        data.append(withUnsafeBytes(of: chunkSize.littleEndian) { Data($0) })
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        data.append(withUnsafeBytes(of: UInt32(16).littleEndian) { Data($0) })
        data.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        data.append(withUnsafeBytes(of: numChannels.littleEndian) { Data($0) })
        data.append(withUnsafeBytes(of: sampleRate.littleEndian) { Data($0) })
        let byteRate = sampleRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        data.append(withUnsafeBytes(of: byteRate.littleEndian) { Data($0) })
        let blockAlign = numChannels * (bitsPerSample / 8)
        data.append(withUnsafeBytes(of: blockAlign.littleEndian) { Data($0) })
        data.append(withUnsafeBytes(of: bitsPerSample.littleEndian) { Data($0) })
        data.append(contentsOf: "data".utf8)
        data.append(withUnsafeBytes(of: dataSize.littleEndian) { Data($0) })
        data.append(Data(count: Int(dataSize)))
        return data
    }
}
