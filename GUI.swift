import SwiftUI
import AppKit

func arguments(_ server: Bool, _ host: String, _ port: String, _ seconds: String, _ streams: Int, _ reverse: Bool, _ udp: Bool, _ rate: String, _ bindIP: String = "") -> [String]? {
    guard let p = UInt16(port), p > 0 else { return nil }
    var a = ["-p", port, "-i", "1", "--forceflush"]
    let address = bindIP.trimmingCharacters(in: .whitespacesAndNewlines)
    if !address.isEmpty {
        var v4 = in_addr()
        var v6 = in6_addr()
        guard inet_pton(AF_INET, address, &v4) == 1 ||
              inet_pton(AF_INET6, address, &v6) == 1 else { return nil }
        a += ["-B", address]
    }
    if server { return ["-s"] + a }
    guard !host.isEmpty, !host.hasPrefix("-"), !host.contains(where: { $0.isWhitespace }),
          let t = Int(seconds), (1...86400).contains(t) else { return nil }
    a += ["-c",host,"-t",seconds,"-P",String(streams)]
    if reverse { a += ["-R"] }
    if udp {
        guard let r = UInt32(rate), r > 0 else { return nil }
        a += ["-u","-b",rate+"M"]
    }
    return a
}

final class Runner: ObservableObject {
    @Published var log = ""
    @Published var status = "就绪"
    @Published var running = false
    private var task: Process?
    private var stopping = false
    func stop() {
        guard let p = task, p.isRunning else { return }
        stopping = true
        status = "正在停止"
        p.interrupt()
        DispatchQueue.main.asyncAfter(deadline: .now()+2) {
            if p.isRunning { p.terminate() }
        }
    }
    func start(_ path: String, _ args: [String]) {
        guard !running else { return }
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = pipe
        p.standardError = pipe
        log = "iperf3 " + args.joined(separator:" ") + "\n\n"
        do { try p.run() } catch {
            status = "启动失败"
            log += error.localizedDescription
            return
        }
        task = p
        running = true
        stopping = false
        status = args.contains("-s") ? "服务端运行中" : "测速中"
        DispatchQueue.global().async {
            while true {
                let data = pipe.fileHandleForReading.availableData
                if data.isEmpty { break }
                let chunk = String(decoding:data, as:UTF8.self)
                DispatchQueue.main.async {
                    self.log += chunk
                    if self.log.utf8.count > 100000 { self.log = String(self.log.suffix(80000)) }
                }
            }
            p.waitUntilExit()
            DispatchQueue.main.async {
                self.status = self.stopping ? "已停止" : (p.terminationStatus == 0 ? "已完成" : "运行失败")
                self.running = false
                self.task = nil
            }
        }
    }
}

struct Panel: View {
    @ObservedObject var runner: Runner
    let setTitle: (String) -> Void
    @AppStorage("binary") var binary = ""
    @State var host = UserDefaults.standard.string(forKey: "host") ?? "127.0.0.1"
    @State var port = UserDefaults.standard.string(forKey: "port") ?? "5201"
    @State var bindIP = ""
    @State var server = false
    @State var seconds = "10"
    @State var streams = 1
    @State var reverse = false
    @State var udp = false
    @State var rate = "100"
    var path: String? {
        [binary,"/usr/local/bin/iperf3","/opt/homebrew/bin/iperf3","/opt/local/bin/iperf3"].first {
            !$0.isEmpty && FileManager.default.isExecutableFile(atPath:$0)
        }
    }
    var args: [String]? { arguments(server,host,port,seconds,streams,reverse,udp,rate,bindIP) }
    var body: some View {
        VStack(alignment:.leading, spacing:16) {
            HStack {
                Image(systemName:"speedometer").foregroundColor(.teal)
                Text("iPerf3").bold()
                Spacer()
                Circle().fill(runner.running ? Color.green : .secondary).frame(width:9,height:9)
                Text(runner.status).font(.body)
            }.font(.title)
            VStack(alignment:.leading,spacing:14) {
                Picker("",selection:$server) {
                    Text("客户端").tag(false)
                    Text("服务端").tag(true)
                }.labelsHidden().pickerStyle(.segmented)
                HStack {
                    if !server { Text("服务器"); TextField("IP 或域名",text:$host) }
                    Text("端口"); TextField("",text:$port).frame(width:72)
                }
                HStack {
                    Text(server ? "本地监听 IP" : "本地源 IP")
                    TextField(server ? "留空监听所有接口" : "留空由系统选择源地址", text:$bindIP)
                        .help("输入本机网卡的 IPv4 或 IPv6 地址（iperf3 -B）")
                    Button("清空") { bindIP = "" }.disabled(bindIP.isEmpty)
                }
                if server {
                    Text("请仅在可信网络中开启监听。")
                } else {
                    HStack {
                        Picker("",selection:$udp) {
                            Text("TCP").tag(false)
                            Text("UDP").tag(true)
                        }.labelsHidden().pickerStyle(.segmented).frame(width:140)
                        Spacer()
                        Text("时长"); TextField("",text:$seconds).frame(width:60); Text("秒")
                        Spacer()
                        Stepper("并发流  \(streams)",value:$streams,in:1...64)
                    }
                    HStack {
                        Toggle("反向测速（下载）",isOn:$reverse)
                        Spacer()
                        if udp {
                            Text("每流带宽"); TextField("",text:$rate).frame(width:75); Text("Mbps")
                        }
                    }
                }
                HStack {
                    Text(path ?? "缺少 iperf3，请在终端运行 brew install iperf3")
                        .foregroundColor(path == nil ? .orange : .secondary).textSelection(.enabled)
                    Spacer()
                    Button("选择程序…") {
                        let dialog = NSOpenPanel()
                        if dialog.runModal() == .OK, let url = dialog.url { binary = url.path }
                    }
                }.font(.callout)
            }.disabled(runner.running).textFieldStyle(.roundedBorder)
            HStack {
                Button(server ? "启动监听" : "开始测速") {
                    if let file = path, let a = args {
                        if !server { UserDefaults.standard.set(host, forKey: "host") }
                        UserDefaults.standard.set(port, forKey: "port")
                        runner.start(file,a)
                    }
                }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                    .disabled(runner.running || args == nil || path == nil)
                Button("停止") { runner.stop() }.disabled(!runner.running)
                if args == nil { Text("请检查服务器、本地 IP、端口及数值范围").foregroundColor(.orange) }
                Spacer()
                Button("复制日志") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(runner.log,forType:.string)
                }.disabled(runner.log.isEmpty)
            }
            ScrollViewReader { proxy in
                ScrollView([.vertical,.horizontal]) {
                    VStack(alignment:.leading) {
                        Text(runner.log.isEmpty ? "等待运行…" : runner.log)
                            .font(.system(.callout,design:.monospaced)).textSelection(.enabled)
                        Color.clear.frame(width:1,height:1).id("end")
                    }.padding(14)
                }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
                    .background(Color(red:0.06,green:0.1,blue:0.15)).foregroundColor(.mint)
                .cornerRadius(10)
                .onChange(of:runner.log) { _ in proxy.scrollTo("end",anchor:.bottomLeading) }
            }
        }.padding(22).frame(minWidth:660,minHeight:540)
        .onAppear { setTitle(sessionTitle) }
        .onChange(of: sessionTitle) { setTitle($0) }
    }

    private var sessionTitle: String {
        let endpoint = server ? "监听 " + (bindIP.isEmpty ? "*" : bindIP) : host
        return "\(endpoint):\(port) · \(runner.status)"
    }
}

final class TestWindow: NSWindow, NSWindowDelegate {
    let runner = Runner()

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 820, height: 600),
                   styleMask: [.titled, .closable, .miniaturizable, .resizable],
                   backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        tabbingIdentifier = "iPerf3"
        tabbingMode = .preferred
        title = "iPerf3"
        delegate = self
        contentView = NSHostingView(rootView: Panel(runner: runner) { [weak self] title in
            self?.title = title
        })
        setContentSize(NSSize(width: 820, height: 600))
        contentMinSize = NSSize(width: 660, height: 540)
    }

    override func newWindowForTab(_ sender: Any?) {
        WindowStore.shared.open(after: self)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard runner.running else { return true }
        let alert = NSAlert()
        alert.messageText = "停止当前任务并关闭标签页？"
        alert.informativeText = title
        alert.addButton(withTitle: "取消")
        alert.addButton(withTitle: "停止并关闭")
        return alert.runModal() == .alertSecondButtonReturn
    }

    func windowWillClose(_ notification: Notification) {
        runner.stop()
        WindowStore.shared.windows.removeAll { $0 === self }
    }
}

@MainActor final class WindowStore {
    static let shared = WindowStore()
    var windows: [TestWindow] = []

    func open(after parent: TestWindow? = nil) {
        let window = TestWindow()
        windows.append(window)
        if let parent = parent {
            window.setFrame(parent.frame, display: false)
            parent.addTabbedWindow(window, ordered: .above)
        } else {
            window.center()
        }
        window.makeKeyAndOrderFront(nil)
        if window.tabGroup?.isTabBarVisible != true {
            window.toggleTabBar(nil)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        WindowStore.shared.open()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if WindowStore.shared.windows.isEmpty { WindowStore.shared.open() }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        for window in WindowStore.shared.windows { window.runner.stop() }
    }
}

@main struct IperfGUI: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .newItem) {
                    Button("新建标签页") {
                        WindowStore.shared.open(after: NSApp.mainWindow as? TestWindow)
                    }.keyboardShortcut("t", modifiers: .command)
                }
            }
    }
}
