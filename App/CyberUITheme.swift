import SwiftUI
import AVFoundation

enum CyberPalette {
    static let bgBase = Color(red: 0.03, green: 0.03, blue: 0.05)
    static let crimson = Color(red: 1.0, green: 0.18, blue: 0.26)
    static let cyan = Color(red: 0.14, green: 0.90, blue: 1.0)
    static let neonGreen = Color(red: 0.18, green: 0.96, blue: 0.56)
    static let violet = Color(red: 0.76, green: 0.44, blue: 1.0)
}

struct CyberBackgroundView: View {
    var accent: Color = CyberPalette.crimson
    @State private var animate = false

    var body: some View {
        ZStack {
            CyberPalette.bgBase.ignoresSafeArea()

            // Quầng năng lượng chuyển động chậm mượt mà bằng GPU
            Circle()
                .fill(accent.opacity(0.24))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: animate ? 95 : -95, y: animate ? -210 : -150)

            Circle()
                .fill(CyberPalette.violet.opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 95)
                .offset(x: animate ? -110 : 100, y: animate ? 260 : 170)

            // Lưới kỹ thuật công nghệ cao siêu nhẹ
            Canvas { context, size in
                let step: CGFloat = 34
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(path, with: .color(.white.opacity(0.035)), lineWidth: 0.6)
            }
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 9.0).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

struct CyberCard<Content: View>: View {
    var accent: Color = CyberPalette.cyan
    var padding: CGFloat = 14
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.black.opacity(0.45))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [accent.opacity(0.45), Color.white.opacity(0.08), accent.opacity(0.16)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
    }
}

struct CyberSectionHeader: View {
    let title: String
    let badge: String
    var accent: Color = CyberPalette.cyan

    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 3, height: 14)
            Text(title.uppercased())
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
                .tracking(1.2)
            Spacer()
            Text(badge)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(accent.opacity(0.15)))
        }
        .padding(.horizontal, 4)
    }
}

struct CyberPrimaryButtonStyle: ButtonStyle {
    var accent: Color = CyberPalette.crimson

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                LinearGradient(
                    colors: [accent, accent.opacity(0.72)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: accent.opacity(0.42), radius: configuration.isPressed ? 4 : 12, y: 4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

/// Giữ app sống nhẹ nhàng ở nền để đồng bộ câu lyric Spotify lên Dynamic Island mà không làm dừng nhạc
final class SilentBackgroundKeeper {
    static let shared = SilentBackgroundKeeper()
    private var audioPlayer: AVAudioPlayer?

    func setActive(_ active: Bool) {
        if active { start() } else { stop() }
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
        } catch {}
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