import SwiftUI
import AppKit
import ApplicationServices

struct NeoApp: App {
    var body: some Scene {
        Window("Neo Play", id:"settings") { SettingsPanel() }
            .windowResizability(.contentSize)
            .windowStyle(.hiddenTitleBar)
    }
}

struct SettingsPanel: View {
    @State private var model = (try? JSONDecoder().decode(Settings.self, from: Data(contentsOf:config)))
        ?? Settings(host:"",target:"Desktop",privateOnly:true)
    @State private var section = 0
    @State private var notice = ""
    @State private var confirm = false
    @State private var saved = false
    private let pages = ["Connect","Video","Audio","Input","Privacy"]
    private let symbols = ["desktopcomputer","display","speaker.wave.2","gamecontroller","lock.shield"]
    func field<T>(_ path: WritableKeyPath<Settings,T?>, _ fallback:T) -> Binding<T> {
        Binding(get:{model[keyPath:path] ?? fallback},set:{model[keyPath:path] = $0})
    }
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:14) {
                Image(nsImage:NSApplication.shared.applicationIconImage).resizable().frame(width:54,height:54)
                VStack(alignment:.leading, spacing:4) {
                    Text("Neo Play").font(.title.bold())
                    Text("Game streaming • \(model.resolution ?? "1080") · \(model.fps ?? 60) fps · \(model.codec ?? "H.264")")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Label(model.privateAddress ? "Private range" : "Verify host", systemImage:model.privateAddress ? "shield" : "exclamationmark.triangle")
                    .font(.caption.weight(.medium)).foregroundColor(model.privateAddress ? .green : .orange)
                    .padding(8).background(.quaternary,in:Capsule())
            }.padding(.horizontal,24).padding(.top,30).padding(.bottom,18)
            Picker("Section", selection:$section) {
                ForEach(0..<pages.count,id:\.self) { index in
                    Label(pages[index],systemImage:symbols[index]).tag(index)
                }
            }.pickerStyle(.segmented).labelsHidden().padding(.horizontal,24).padding(.bottom,16)
            Divider()
            Form {
                switch section {
                case 0:
                    Section("Paired computer") {
                        TextField("Host", text:$model.host, prompt:Text("Address of your PC"))
                        TextField("Application", text:$model.target, prompt:Text("Desktop"))
                        Text("Pair in Moonlight first, then enter the exact app title. Quit Moonlight before starting a different stream.")
                            .foregroundStyle(.secondary)
                    }
                    Section("Window") {
                        Toggle("Fill usable screen",isOn:field(\.fill,false))
                        Text(AXIsProcessTrusted() ? "Resizes the stream window on the main display. Menu bar and Dock stay accessible." : "No Accessibility access. Fill falls back to a normal window. Double-click its title bar to zoom if enabled in macOS.")
                            .foregroundStyle(.secondary)
                    }
                case 1:
                    Section("Picture") {
                        Picker("Resolution",selection:field(\.resolution,"1080")) {
                            ForEach(["720","1080","1440","4K"],id:\.self) { Text($0 == "4K" ? $0 : $0+"p") }
                        }
                        Picker("Frame rate",selection:field(\.fps,60)) {
                            ForEach([30,60,90,120],id:\.self) { Text("\($0) fps") }
                        }
                        Picker("Hardware codec",selection:field(\.codec,"H.264")) {
                            ForEach(["H.264","HEVC","auto"],id:\.self) { Text($0) }
                        }
                        Stepper("Bitrate: \(model.bitrateKbps ?? 20000) kbps",value:field(\.bitrateKbps,20000),in:1000...100000,step:1000)
                    }
                    Section("Timing") {
                        Toggle("Smooth motion with V-Sync and frame pacing",isOn:field(\.smooth,false))
                        Toggle("Show stream performance",isOn:field(\.stats,false))
                        Text("Leave smoothing off for lower latency. Higher frame rates require compatible hardware.").foregroundStyle(.secondary)
                    }
                case 2:
                    Section("Playback") {
                        Picker("Speaker layout",selection:field(\.audio,"stereo")) {
                            Text("Stereo").tag("stereo")
                            Text("5.1 surround").tag("5.1-surround")
                            Text("7.1 surround").tag("7.1-surround")
                        }
                        Toggle("Also play sound on the host",isOn:field(\.audioOnHost,false))
                        Toggle("Mute when stream loses focus",isOn:field(\.muteWhenInactive,false))
                        Text("Use stereo for headphones. Only enable host audio if people near the computer can hear your game.").foregroundStyle(.secondary)
                    }
                case 3:
                    Section("Mac controls") {
                        Label("Windowed · Free pointer · Mac system shortcuts",systemImage:"cursorarrow")
                        Toggle("Reverse scrolling",isOn:field(\.reverseScroll,false))
                        Text("The window can still receive typing and clicks. Avoid switching Moonlight to fullscreen; it can confine the pointer.").foregroundStyle(.secondary)
                    }
                    Section("One controller") {
                        Toggle("Wired Xbox compatibility",isOn:field(\.wiredXbox,false))
                        Toggle("Swap A/B and X/Y",isOn:field(\.swapButtons,false))
                        Toggle("Send controller input while in other apps",isOn:field(\.backgroundGamepad,false))
                    }
                default:
                    Section("Host policy") {
                        Toggle("Restrict to private or shared-range IPv4 addresses",isOn:field(\.privateOnly,false))
                        Text("Includes private LAN addresses and shared carrier or VPN ranges. An address is not proof of identity. Other destinations require confirmation at launch.").foregroundStyle(.secondary)
                    }
                    Section("Local data") {
                        Label("No launcher telemetry or microphone access",systemImage:"mic.slash")
                        Text("Saved locally, readable by your account. Host and app names can appear in process listings and Moonlight logs. Moonlight handles pairing. Never enter a password or PIN here.").foregroundStyle(.secondary)
                        Button("Show configuration in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([config])
                        }.disabled(!FileManager.default.fileExists(atPath:config.path))
                    }
                }
            }.formStyle(.grouped)
            Divider()
            HStack {
                Text(saved ? "Settings saved locally" : "Changes apply to the next stream").foregroundStyle(.secondary).font(.callout)
                Spacer()
                Button("Save") { submit(false) }.keyboardShortcut("s")
                Button("Start stream") { submit(true) }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }.padding(20)
        }.frame(width:605,height:590)
        .onChange(of: model) { _ in saved = false }
        .alert("Neo Play",isPresented:Binding(get:{!notice.isEmpty},set:{if !$0 { notice = "" }})) {
            Button("OK") { notice = "" }
        } message: { Text(notice) }
        .confirmationDialog("This destination is not a verified private address. Connect only to a host you trust.",isPresented:$confirm,titleVisibility:.visible) {
            Button("Connect to \(model.host)") { launch() }
            Button("Cancel",role:.cancel) {}
        }
    }
    func submit(_ connect: Bool) {
        if model.privateOnly == true && !model.privateAddress {
            notice = "Use a private IPv4 address, or review the host restriction under Privacy before using a DNS name or public address."
            return
        }
        do {
            try save(model,to:config)
            saved = true
            if connect {
                if model.privateAddress { launch() } else { confirm = true }
            }
        } catch Failure.settings { notice = "Check the host, application title and streaming options." }
        catch { notice = "Could not save your local settings." }
    }
    func launch() {
        do { try start(model) }
        catch Failure.missing { notice = "Install Moonlight in Applications first." }
        catch { notice = "Could not start Moonlight. Verify your settings and pairing." }
    }
}
