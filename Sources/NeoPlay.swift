import AppKit
import Foundation
import SwiftUI
import ApplicationServices

struct Settings: Codable, Equatable {
    var host: String
    var target: String
    var codec: String?
    var bitrateKbps: Int?
    var audioOnHost: Bool?
    var muteWhenInactive: Bool?
    var wiredXbox: Bool?
    var backgroundGamepad: Bool?

    var resolution: String?
    var fps: Int?
    var audio: String?
    var fill: Bool?
    var privateOnly: Bool?
    var stats: Bool?
    var smooth: Bool?
    var reverseScroll: Bool?
    var swapButtons: Bool?

    var privateAddress: Bool {
        let pieces = host.split(separator: ".", omittingEmptySubsequences: false)
        let octets = pieces.compactMap { UInt8($0) }
        guard octets.count == 4, octets.map({ String($0) }).joined(separator: ".") == host else { return false }
        return octets[0] == 10 || (octets[0] == 172 && (16...31).contains(octets[1]))
            || (octets[0] == 192 && octets[1] == 168)
            || (octets[0] == 100 && (64...127).contains(octets[1]))
    }

    func arguments() throws -> [String] {
        let rate = bitrateKbps ?? 20000
        let format = codec ?? "H.264"
        guard (privateOnly != true || privateAddress),
              ["720","1080","1440","4K"].contains(resolution ?? "1080"),
              [30,60,90,120].contains(fps ?? 60),
              ["stereo","5.1-surround","7.1-surround"].contains(audio ?? "stereo"),
              host.range(of: #"^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$"#, options: .regularExpression) != nil,
              !host.contains(".."), !host.hasSuffix("-"),
              !target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !target.hasPrefix("-"), target.count <= 128,
              (host + target).rangeOfCharacter(from: .controlCharacters) == nil,
              (1000...100000).contains(rate), ["H.264","HEVC","auto"].contains(format)
        else { throw Failure.settings }
        return ["stream",host,target,"--" + (resolution ?? "1080"),"--fps",String(fps ?? 60),"--bitrate",String(rate),
                "--packet-size","1100","--video-codec",format,"--video-decoder","hardware",
                "--display-mode","windowed","--absolute-mouse","--capture-system-keys","never",
                backgroundGamepad == true ? "--background-gamepad" : "--no-background-gamepad",
                audioOnHost == true ? "--audio-on-host" : "--no-audio-on-host",
                muteWhenInactive == true ? "--mute-on-focus-loss" : "--no-mute-on-focus-loss",
                "--audio-config",audio ?? "stereo",
                smooth == true ? "--vsync" : "--no-vsync",
                smooth == true ? "--frame-pacing" : "--no-frame-pacing",
                reverseScroll == true ? "--reverse-scroll-direction" : "--no-reverse-scroll-direction",
                swapButtons == true ? "--swap-gamepad-buttons" : "--no-swap-gamepad-buttons",
                "--no-multi-controller","--no-quit-after",
                "--no-game-optimization","--no-hdr",stats == true ? "--performance-overlay" : "--no-performance-overlay","--keep-awake"]
    }

    var overrides: [String:String] {
        guard wiredXbox == true else { return [:] }
        return ["SDL_JOYSTICK_HIDAPI":"1","SDL_JOYSTICK_HIDAPI_XBOX":"1",
                "SDL_JOYSTICK_HIDAPI_XBOX_360":"1","SDL_JOYSTICK_MFI":"0"]
    }
}

enum Failure: Error { case settings, missing, launch }
let home = FileManager.default.homeDirectoryForCurrentUser
let config = home.appendingPathComponent("Library/Application Support/Neo Play/config.json")

func fillVisibleArea(_ pid: pid_t, attempt: Int = 0) {
    guard AXIsProcessTrusted(), let screen = NSScreen.screens.first,
          let app = NSRunningApplication(processIdentifier: pid),
          app.executableURL?.lastPathComponent == "Moonlight" else { return }
    let area = screen.visibleFrame
    var pos = CGPoint(x: area.minX, y: screen.frame.maxY - area.maxY)
    var size = area.size
    let client = AXUIElementCreateApplication(pid)
    var result: CFTypeRef?
    AXUIElementCopyAttributeValue(client, kAXWindowsAttribute as CFString, &result)
    if let windows = result as? [AXUIElement] {
        for window in windows {
            var value: CFTypeRef?
            AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &value)
            var current = CGSize.zero
            guard let value, CFGetTypeID(value) == AXValueGetTypeID(),
                  AXValueGetValue(value as! AXValue, .cgSize, &current),
                  current.width > 540, current.height > 300,
                  let point = AXValueCreate(.cgPoint, &pos),
                  let extent = AXValueCreate(.cgSize, &size) else { continue }
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, point)
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, extent)
            return
        }
    }
    if attempt < 18 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { fillVisibleArea(pid, attempt: attempt + 1) }
    }
}

func start(_ settings: Settings) throws {
    let args = try settings.arguments()
    let locations = [home.appendingPathComponent("Applications"),URL(fileURLWithPath:"/Applications")]
    guard let binary = locations.map({ $0.appendingPathComponent("Moonlight.app/Contents/MacOS/Moonlight") })
        .first(where: { FileManager.default.isExecutableFile(atPath: $0.path) })
    else { throw Failure.missing }
    if let existing = NSWorkspace.shared.runningApplications.first(where: {
        $0.executableURL?.standardizedFileURL == binary.standardizedFileURL
    }) {
        existing.activate(options: [.activateAllWindows])
        return
    }
    let child = Process()
    child.executableURL = binary
    child.arguments = args
    child.environment = ProcessInfo.processInfo.environment.merging(settings.overrides) { _, value in value }
    child.terminationHandler = { process in
        DispatchQueue.main.async {
            NSApp.unhide(nil)
            if process.terminationStatus != 0 {
                let alert = NSAlert()
                alert.messageText = "Stream ended"
                alert.informativeText = "Check the host, pairing and game title in Moonlight."
                alert.runModal()
            }
        }
    }
    do { try child.run() } catch { throw Failure.launch }
    NSApp.hide(nil)
    if settings.fill == true {
        let pid = child.processIdentifier
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { fillVisibleArea(pid) }
    }
}

func save(_ settings: Settings, to url: URL) throws {
    _ = try settings.arguments()
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700])
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(settings)
    let temporary = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
    guard FileManager.default.createFile(atPath: temporary.path, contents: nil, attributes:[.posixPermissions:0o600])
        else { throw Failure.settings }
    defer { try? FileManager.default.removeItem(at: temporary) }
    let handle = try FileHandle(forWritingTo: temporary)
    try handle.write(contentsOf: data)
    try handle.close()
    guard rename(temporary.path, url.path) == 0 else { throw Failure.settings }
}

@main
struct Launcher {
    static func main() {
        let args = CommandLine.arguments
        if args.count > 1 && args[1] == "--check" {
            do {
                let path = args.count >= 3 ? URL(fileURLWithPath:args[2]) : config
                let settings = try JSONDecoder().decode(Settings.self, from:Data(contentsOf:path))
                let options = try settings.arguments()
                print(options.dropFirst(3).joined(separator:" "))
                print("Wired Xbox overrides:", !settings.overrides.isEmpty)
                if args.count == 4 && args[3] == "--roundtrip" {
                    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                    defer { try? FileManager.default.removeItem(at: folder) }
                    let file = folder.appendingPathComponent("settings.json")
                    try save(settings, to: file)
                    let copy = try JSONDecoder().decode(Settings.self, from:Data(contentsOf:file))
                    let attributes = try FileManager.default.attributesOfItem(atPath:file.path)
                    guard try copy.arguments() == options, attributes[.posixPermissions] as? Int == 0o600
                    else { throw Failure.settings }
                }
                return
            } catch { fputs("Invalid configuration.\n",stderr); exit(1) }
        }
        NeoApp.main()
    }
}
