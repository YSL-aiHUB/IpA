import Foundation
import SwiftUI
import UIKit
import Network
import JavaScriptCore
import WidgetKit
import Darwin

struct SystemMetrics {
    var ramUsedGB: Double = 0
    var ramTotalGB: Double = 0
    var ramRatio: Double = 0
    var storageFreeGB: Double = 0
    var storageTotalGB: Double = 0
    var storageRatio: Double = 0
    var cpuCores: Int = ProcessInfo.processInfo.processorCount
    var thermalText: String = "Mát mẻ"
    var thermalColor: Color = CyberPalette.neonGreen
    var batteryPercent: Int = 100
    var batteryStateText: String = "Ổn định"
    var lowPowerMode: Bool = false
    var uptimeText: String = "0h 0m"
    var networkType: String = "Đang dò..."
    var localIP: String = "—"
    var iosVersion: String = UIDevice.current.systemVersion
    var deviceModel: String = UIDevice.current.model
}

@MainActor
final class SystemCoreManager: ObservableObject {
    static let shared = SystemCoreManager()

    @Published var metrics = SystemMetrics()
    @Published var terminalOutput: [String] = [
        "RIO OS KERNEL v5.0 // Author: RIO (@Rioysl)",
        "JavaScriptCore Engine READY. Gõ lệnh 'help' hoặc chạy code JS bên dưới."
    ]
    @Published var codeInput: String = """
// Chạy code JS trực tiếp trên iPhone (JavaScriptCore)
const app = "RIO OS v5.0";
const author = "@Rioysl";
let sum = 0;
for (let i = 1; i <= 100; i++) sum += i;
console.log(app + " by " + author);
console.log("Tổng 1..100 =", sum);
new Date().toLocaleTimeString();
"""

    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.rio.netmonitor")

    private init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let type: String
            if path.status != .satisfied {
                type = "Không có mạng"
            } else if path.usesInterfaceType(.wifi) {
                type = "Wi-Fi"
            } else if path.usesInterfaceType(.cellular) {
                type = "Di động (4G/5G)"
            } else {
                type = "Khác"
            }
            Task { @MainActor in
                self?.metrics.networkType = type
                self?.metrics.localIP = Self.getLocalIPAddress()
            }
        }
        pathMonitor.start(queue: monitorQueue)
        refreshMetrics()
    }

    func refreshMetrics() {
        let ram = Self.readRAMUsage()
        let disk = Self.readStorageUsage()
        let proc = ProcessInfo.processInfo

        let thermal: (String, Color)
        switch proc.thermalState {
        case .nominal: thermal = ("Mát mẻ", CyberPalette.neonGreen)
        case .fair: thermal = ("Ấm nhẹ", Color.yellow)
        case .serious: thermal = ("Nóng", Color.orange)
        case .critical: thermal = ("Quá nhiệt", CyberPalette.crimson)
        @unknown default: thermal = ("Ổn định", CyberPalette.cyan)
        }

        let rawBat = UIDevice.current.batteryLevel
        let batPct = rawBat < 0 ? 100 : Int((rawBat * 100).rounded())
        let batState: String
        switch UIDevice.current.batteryState {
        case .charging: batState = "Đang sạc"
        case .full: batState = "Đầy pin"
        case .unplugged: batState = "Dùng pin"
        default: batState = "Không rõ"
        }

        let up = Int(proc.systemUptime)
        let days = up / 86400
        let hours = (up % 86400) / 3600
        let mins = (up % 3600) / 60
        let uptimeStr = days > 0 ? "\(days)d \(hours)h \(mins)m" : "\(hours)h \(mins)m"

        metrics.ramUsedGB = ram.usedGB
        metrics.ramTotalGB = ram.totalGB
        metrics.ramRatio = ram.ratio
        metrics.storageFreeGB = disk.freeGB
        metrics.storageTotalGB = disk.totalGB
        metrics.storageRatio = disk.ratio
        metrics.cpuCores = proc.processorCount
        metrics.thermalText = thermal.0
        metrics.thermalColor = thermal.1
        metrics.batteryPercent = batPct
        metrics.batteryStateText = batState
        metrics.lowPowerMode = proc.isLowPowerModeEnabled
        metrics.uptimeText = uptimeStr
        metrics.localIP = Self.getLocalIPAddress()
    }

    func flushSystemCache() {
        let beforeURL = URLCache.shared.currentDiskUsage + URLCache.shared.currentMemoryUsage
        URLCache.shared.removeAllCachedResponses()

        var removedFiles = 0
        let tmpDir = FileManager.default.temporaryDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: tmpDir, includingPropertiesForKeys: nil) {
            for file in files {
                if (try? FileManager.default.removeItem(at: file)) != nil {
                    removedFiles += 1
                }
            }
        }

        WidgetCenter.shared.reloadAllTimelines()
        refreshMetrics()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        let kb = Double(beforeURL) / 1024.0
        appendLog(String(format: "[BOOST] Đã giải phóng %.1f KB cache, xóa %d file tạm & nạp lại Widgets.", kb, removedFiles))
    }

    func executeInput(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let lower = trimmed.lowercased()
        switch lower {
        case "help":
            appendLog("> help")
            appendLog("Lệnh nhanh: sysinfo | net | flush | spotify | bench | clear")
            appendLog("Hoặc viết trực tiếp code JavaScript rồi bấm CHẠY CODE.")
            return
        case "clear":
            terminalOutput = ["RIO OS TERMINAL CLEARED // @Rioysl"]
            return
        case "sysinfo":
            refreshMetrics()
            appendLog("> sysinfo")
            appendLog(String(format: "RAM: %.2f / %.2f GB (%.0f%%) | CPU: %d nhân | Nhiệt: %@", metrics.ramUsedGB, metrics.ramTotalGB, metrics.ramRatio * 100, metrics.cpuCores, metrics.thermalText))
            appendLog(String(format: "Ổ đĩa trống: %.1f / %.1f GB | Uptime: %@ | iOS %@", metrics.storageFreeGB, metrics.storageTotalGB, metrics.uptimeText, metrics.iosVersion))
            return
        case "net":
            refreshMetrics()
            appendLog("> net")
            appendLog("Kết nối: \(metrics.networkType) | IP nội bộ: \(metrics.localIP)")
            return
        case "flush":
            flushSystemCache()
            return
        case "spotify":
            let sp = SpotifyLyricsManager.shared
            appendLog("> spotify")
            appendLog("Auth: \(sp.isAuthorized ? "OK" : "Chưa") | Sync: \(sp.isSyncing ? "ON" : "OFF") | Track: \(sp.trackTitle)")
            appendLog("Log cuối: \(sp.statusText)")
            return
        case "bench":
            let start = CFAbsoluteTimeGetCurrent()
            var acc = 0
            for i in 1...500_000 { acc = acc &+ i }
            let ms = (CFAbsoluteTimeGetCurrent() - start) * 1000.0
            appendLog(String(format: "> bench: 500k vòng lặp hoàn thành trong %.2f ms (checksum %d)", ms, acc))
            return
        default:
            runJavaScript(trimmed)
        }
    }

    private func runJavaScript(_ script: String) {
        appendLog("> [JS RUN]")
        guard let ctx = JSContext() else {
            appendLog("[ERR] Không khởi tạo được JavaScriptCore.")
            return
        }

        var logs: [String] = []
        let logClosure: @convention(block) (String) -> Void = { line in
            logs.append(line)
        }
        ctx.setObject(logClosure, forKeyedSubscript: "__rioPrint" as NSString)
        ctx.evaluateScript("""
        var console = {
            log: function() {
                var parts = [];
                for (var i = 0; i < arguments.length; i++) {
                    var item = arguments[i];
                    parts.push(typeof item === 'object' ? JSON.stringify(item) : String(item));
                }
                __rioPrint(parts.join(' '));
            }
        };
        """)

        ctx.exceptionHandler = { _, exception in
            if let err = exception?.toString() {
                logs.append("[JS ERROR] \(err)")
            }
        }

        let start = CFAbsoluteTimeGetCurrent()
        let result = ctx.evaluateScript(script)
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - start) * 1000.0

        for line in logs {
            appendLog("  \(line)")
        }
        if let result, !result.isUndefined, !result.isNull {
            let text = result.toString() ?? ""
            if !text.isEmpty {
                appendLog("=> \(text)")
            }
        }
        appendLog(String(format: "[DONE %.2f ms]", elapsedMs))
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func appendLog(_ text: String) {
        terminalOutput.append(text)
        if terminalOutput.count > 60 {
            terminalOutput.removeFirst(terminalOutput.count - 60)
        }
    }

    // MARK: - Low-level Darwin / Mach Telemetry

    private static func readRAMUsage() -> (usedGB: Double, totalGB: Double, ratio: Double) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let kr: kern_return_t = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }

        let totalGB = totalBytes / 1_073_741_824.0
        guard kr == KERN_SUCCESS else {
            return (0, totalGB, 0)
        }

        let pageSize = Double(getpagesize())
        let active = Double(stats.active_count) * pageSize
        let wired = Double(stats.wire_count) * pageSize
        let compressed = Double(stats.compressor_page_count) * pageSize
        let usedBytes = active + wired + compressed
        let usedGB = usedBytes / 1_073_741_824.0
        let ratio = min(max(usedBytes / max(totalBytes, 1), 0), 1)
        return (usedGB, totalGB, ratio)
    }

    private static func readStorageUsage() -> (freeGB: Double, totalGB: Double, ratio: Double) {
        let homeURL = URL(fileURLWithPath: NSHomeDirectory())
        guard let values = try? homeURL.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
              let total = values.volumeTotalCapacity,
              let free = values.volumeAvailableCapacityForImportantUsage else {
            return (0, 0, 0)
        }
        let totalGB = Double(total) / 1_000_000_000.0
        let freeGB = Double(free) / 1_000_000_000.0
        let usedRatio = min(max((totalGB - freeGB) / max(totalGB, 1), 0), 1)
        return (freeGB, totalGB, usedRatio)
    }

    private static func getLocalIPAddress() -> String {
        var address = "Offline"
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return address }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            if (flags & (IFF_UP | IFF_RUNNING | IFF_LOOPBACK)) == (IFF_UP | IFF_RUNNING),
               let sa = current.pointee.ifa_addr,
               sa.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: current.pointee.ifa_name)
                if name == "en0" || name == "pdp_ip0" {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(
                        sa,
                        socklen_t(sa.pointee.sa_len),
                        &hostname,
                        socklen_t(hostname.count),
                        nil,
                        0,
                        NI_NUMERICHOST
                    )
                    address = String(cString: hostname)
                    if name == "en0" { break }
                }
            }
            ptr = current.pointee.ifa_next
        }
        return address
    }
}