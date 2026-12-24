import SwiftUI
import WebKit
import LocalAuthentication
import Security

@main
struct SakooApp: App {
    @StateObject private var model = Journal()
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .bottom) {
                Browser(journal: model).ignoresSafeArea(.container)
                if model.index >= 0 {
                    NavigationDock(model: model)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)
                        .transition(.opacity)
                }
                if model.launching || phase != .active {
                    Cover().transition(.opacity).zIndex(3)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .preferredColorScheme(model.theme)
            .sheet(isPresented: $model.menu) {
                MoreSheet(model: model)
                    .presentationDetents([.height(448), .large])
                    .presentationDragIndicator(.visible)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.23), value: model.launching)
            .onChange(of: phase) { value in
                if value == .background {
                    model.menu = false
                    model.needsAuthentication = true
                }
                if value == .active { model.authenticateIfReady() }
            }
        }
    }
}

private struct Cover: View {
    var body: some View {
        ZStack {
            Color(red: 0.067, green: 0.066, blue: 0.076).ignoresSafeArea()
            VStack(spacing: 14) {
                if let mark = UIImage(contentsOfFile: Bundle.main.bundleURL.appendingPathComponent("Icon180.png").path) {
                    Image(uiImage: mark).resizable().frame(width: 88,height: 88)
                        .clipShape(RoundedRectangle(cornerRadius: 21,style: .continuous))
                        .accessibilityHidden(true)
                }
                Text("Sakoo").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(.white)
                if let build = Bundle.main.object(forInfoDictionaryKey:"SakooBuild") as? String {
                    Text(build).font(.footnote).foregroundStyle(.white.opacity(0.78))
                }
            }
        }.frame(maxWidth: .infinity,maxHeight: .infinity)
    }
}

private extension View {
    @ViewBuilder func sakooGlass<S: Shape>(_ shape: S, opaque: Bool, interactive: Bool = false) -> some View {
        if opaque {
            background(Color(uiColor: .secondarySystemGroupedBackground), in: shape)
        } else if #available(iOS 26.0, *) {
            #if compiler(>=6.2)
            glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
            #else
            background(.regularMaterial, in: shape)
            #endif
        } else {
            background(.regularMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.22), lineWidth: 0.8).allowsHitTesting(false))
        }
    }
}

private func sakooAccent(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color(red:0.91,green:0.78,blue:0.55) : Color(red:0.50,green:0.36,blue:0.15)
}

struct NavigationDock: View {
    @ObservedObject var model: Journal
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @GestureState private var finger: CGFloat?
    @State private var selectionFeedback = UISelectionFeedbackGenerator()
    private let destinations = [0,1,3]
    private let icons = ["chart.bar.fill","book.closed.fill","calendar"]
    private let labels = ["Ringkasan","Riwayat","Rencana"]
    private var tint: Color { sakooAccent(scheme) }

    private func slot(_ x: CGFloat, _ w: CGFloat) -> Int {
        min(2,max(0,Int(x/w)))
    }
    private func select(_ i: Int) {
        model.navigate(destinations[i])
    }
    private func scrub(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .updating($finger) { drag, position, _ in
                position = drag.location.x
            }
            .onEnded { drag in
                if abs(drag.translation.height) < 55 { select(slot(drag.location.x,width)) }
            }
    }
    private func strip(_ w: CGFloat, active: Int?, color: Color? = nil) -> some View {
        HStack(spacing:0) {
            ForEach(0..<3,id:\.self) { i in
                VStack(spacing:2) {
                    Image(systemName:icons[i]).font(.system(size:19,weight:.medium)).frame(height:23)
                    Text(labels[i]).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.78)
                }
                .frame(width:w,height:50)
                .foregroundStyle(color ?? (active == i ? tint : Color.primary))
                .accessibilityElement(children:.ignore)
                .accessibilityLabel(labels[i])
                .accessibilityAddTraits(.isButton)
                .accessibilityAddTraits(model.index == destinations[i] ? .isSelected : [])
                .accessibilityAction { select(i) }
            }
        }
    }

    // Magnify around the finger, keeping the stationary strip in the same coordinates.
    // Only the rim separates colours so the caption under the finger stays sharp.
    private func lens(_ w: CGFloat, center: CGFloat) -> some View {
        let anchor = UnitPoint(x:center/(3*w),y:0.5)
        let rim = LinearGradient(colors:[.white,.clear,.clear,.white],
                                 startPoint:.leading,endPoint:.trailing)
        func magnified(_ color: Color? = nil) -> some View {
            strip(w,active:nil,color:color)
                .scaleEffect(1.21,anchor:anchor)
                .offset(x:1.5*w-center)
                .frame(width:w+16,height:68)
        }
        return ZStack {
            ZStack {
                magnified(.cyan).offset(x:-1.8)
                magnified(.orange).offset(x:1.8)
            }.mask(rim).opacity(0.74)
            magnified()
        }
        .clipShape(Capsule())
        .background {
            if #available(iOS 26.0, *) {
                #if compiler(>=6.2)
                Capsule().fill(.white.opacity(0.045)).glassEffect(.clear,in:Capsule())
                #else
                Capsule().fill(.ultraThinMaterial)
                #endif
            } else {
                Capsule().fill(.ultraThinMaterial)
            }
        }
        .overlay {
            Capsule().strokeBorder(
                LinearGradient(colors:[.white.opacity(0.92),.cyan.opacity(0.26),.clear,
                                       .orange.opacity(0.32),.white.opacity(0.8)],
                               startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.1)
        }
        .shadow(color:.black.opacity(0.12),radius:5,y:3)
        .allowsHitTesting(false).accessibilityHidden(true)
    }

    private func track(_ w: CGFloat) -> some View {
        let current = destinations.firstIndex(of:model.index)
        let active = finger.map { slot($0,w) } ?? current
        let x = finger.map { min(2*w,max(0,$0-w/2)) } ?? CGFloat(current ?? 0)*w
        let lifted = finger != nil && !reduceMotion && !opaque
        return strip(w,active:active)
            .mask {
                Rectangle().overlay(alignment:.leading) {
                    if lifted {
                        Capsule().frame(width:w+16,height:68).offset(x:x-8)
                            .blendMode(.destinationOut)
                    }
                }.compositingGroup()
            }
            .background(alignment:.leading) {
                if active != nil {
                    Capsule().fill(tint.opacity(lifted ? 0 : 0.15))
                        .frame(width:w,height:50).offset(x:x)
                        .animation(finger != nil || reduceMotion ? nil : .spring(response:0.3,dampingFraction:0.79),value:x)
                }
            }
            .overlay(alignment:.leading) {
                if lifted {
                    lens(w,center:x+w/2).offset(x:x-8)
                        .transition(.scale(scale:0.84).combined(with:.opacity))
                }
            }
            .animation(reduceMotion ? nil : .spring(response:0.22,dampingFraction:0.9),value:lifted)
            .contentShape(Rectangle())
            .gesture(scrub(width:w))
            .onChange(of: active) { _ in
                if finger != nil {
                    selectionFeedback.selectionChanged()
                    selectionFeedback.prepare()
                }
            }
    }
    var body: some View {
        HStack(spacing:12) {
            GeometryReader { proxy in track(max(1,proxy.size.width/3)) }
                .frame(height:50).padding(5)
                .sakooGlass(Capsule(),opaque:opaque,interactive:true)
            Button { model.navigate(2) } label: {
                Image(systemName:"plus").font(.system(size:25,weight:.medium))
                    .foregroundStyle(tint).frame(width:58,height:58).contentShape(Circle())
            }
            .buttonStyle(.plain).sakooGlass(Circle(),opaque:opaque,interactive:true)
            .accessibilityLabel("Catat transaksi")
        }
        .frame(maxWidth:490)
        .shadow(color:.black.opacity(0.09),radius:12,y:5)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

private struct MenuRowStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return configuration.label.padding(.horizontal, 12)
            .background(sakooAccent(scheme).opacity(configuration.isPressed ? 0.16 : 0), in:shape)
            .contentShape(shape)
    }
}

private struct MoreSheet: View {
    @ObservedObject var model: Journal
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.scenePhase) private var phase
    @Environment(\.colorScheme) private var scheme
    let routes = [10,11,12,13,15,16]
    let symbols = ["wallet.bifold","chart.pie","arrow.left.arrow.right","gearshape","externaldrive","questionmark.circle"]
    let titles = ["Dompet","Laporan","Utang & piutang","Pengaturan","Data & cadangan","Cara pakai Sakoo"]
    var panel: some View {
        VStack(spacing:8) {
            HStack {
                Text("Sakoo").font(.title.bold())
                Spacer()
                Button { model.menu = false } label: {
                    Image(systemName:"xmark").font(.system(size:17,weight:.semibold))
                        .foregroundStyle(.primary).frame(width:44,height:44)
                        .contentShape(Circle()).sakooGlass(Circle(),opaque:opaque,interactive:true)
                }
                .buttonStyle(.plain).accessibilityLabel("Tutup")
            }.padding(.horizontal,20).padding(.top,24)
            ScrollView {
                VStack(spacing:0) {
                    ForEach(routes.indices,id: \.self) { i in
                        Button {
                            model.menu = false
                            model.navigate(routes[i])
                        } label: {
                            HStack(spacing:14) {
                                Image(systemName:symbols[i]).frame(width:26).foregroundStyle(sakooAccent(scheme))
                                Text(titles[i]).font(.body.weight(.medium))
                                Spacer()
                                Image(systemName:"chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
                            }.frame(minHeight:53)
                        }.buttonStyle(MenuRowStyle())
                        if i < routes.count-1 { Divider().padding(.leading,52).padding(.trailing,12) }
                    }
                }.padding(4)
                    .background(Color.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:24))
                    .padding(.horizontal,16)
            }
        }.opacity(phase == .active ? 1 : 0)
    }
    @ViewBuilder var body: some View {
        if #available(iOS 26.0, *) {
            panel
        } else if #available(iOS 16.4, *) {
            panel.presentationBackground(.regularMaterial)
        } else { panel }
    }
}
struct Browser: UIViewRepresentable {
    let journal: Journal
    func makeUIView(context: Context) -> WKWebView { journal.view }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

// Status bar height can change after navigation, e.g. during a call.
private final class JournalWebView: WKWebView {
    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        if window != nil && !isLoading { syncInsets() }
    }

    func syncInsets() {
        let insets = window?.safeAreaInsets ?? safeAreaInsets
        let css = """
        document.documentElement.style.setProperty('--window-top','\(insets.top)px');
        document.documentElement.style.setProperty('--window-bottom','\(insets.bottom)px');
        """
        evaluateJavaScript(css,completionHandler:nil)
    }
}

@MainActor final class Journal: NSObject, ObservableObject, WKScriptMessageHandlerWithReply, WKNavigationDelegate, WKUIDelegate {
    private let drive = Drive()
    @Published var index = -1
    @Published var menu = false
    @Published var theme: ColorScheme?
    @Published var launching = true
    var needsAuthentication = true

    func navigate(_ index: Int) {
        UISelectionFeedbackGenerator().selectionChanged()
        view.evaluateJavaScript("window.sakTab(\(index))",completionHandler:nil)
    }
    func authenticateIfReady() {
        guard !launching, needsAuthentication, UIApplication.shared.applicationState == .active else { return }
        needsAuthentication = false
        view.evaluateJavaScript("window.sakAuthenticate?.()",completionHandler:nil)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        (webView as? JournalWebView)?.syncInsets()
        DispatchQueue.main.asyncAfter(deadline:.now()+0.65) {
            self.launching = false
            self.authenticateIfReady()
        }
    }
    private var root: UIViewController? { view.window?.rootViewController }
    lazy var view: WKWebView = {
        let config = WKWebViewConfiguration()
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name:"sakoo")
        let browser = JournalWebView(frame:.zero, configuration:config)
        browser.isOpaque = false
        browser.backgroundColor = .clear
        browser.scrollView.showsVerticalScrollIndicator = false
        browser.navigationDelegate = self
        browser.uiDelegate = self
        browser.scrollView.contentInsetAdjustmentBehavior = .never
        let folder = Bundle.main.bundleURL.appendingPathComponent("Web")
        browser.loadFileURL(folder.appendingPathComponent("index.html"), allowingReadAccessTo:folder)
        return browser
    }()
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy)->Void) {
        let url = action.request.url
        decisionHandler(url?.isFileURL == true && url?.lastPathComponent == "index.html" ? .allow : .cancel)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { launching = true; needsAuthentication = true; menu = false; webView.reload() }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?)->Void) {
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
              let info = message.body as? [String:Any], let action = info["action"] as? String else {replyHandler(false,nil);return}
        if action == "feedback" {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            replyHandler(true,nil)
        } else if action == "releases" {
            UIApplication.shared.open(URL(string:"https://github.com/Kaiden3008/Sakoo/releases/latest")!)
            replyHandler(true,nil)
        } else if action == "updates" {
            Task { @MainActor in
                do {
                    let url = URL(string:"https://api.github.com/repos/Kaiden3008/Sakoo/releases/latest")!
                    var request = URLRequest(url:url, timeoutInterval:10)
                    request.httpShouldHandleCookies = false
                    let (data, response) = try await URLSession.shared.data(for:request)
                    guard (response as? HTTPURLResponse)?.statusCode == 200,
                          let release = try JSONSerialization.jsonObject(with:data) as? [String:Any],
                          let tag = release["tag_name"] as? String,
                          tag.contains("-build."),
                          let number = Int(tag.components(separatedBy:"-build.").last?.components(separatedBy:".").first ?? ""),
                          let current = Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String
                    else { replyHandler(false,nil); return }
                    replyHandler(["build":number,"current":Int(current) ?? 0],nil)
                } catch { replyHandler(false,nil) }
            }
        } else if action == "google" {
            Task { @MainActor in
                do {
                    let result = try await self.drive.run(info,window:self.view.window)
                    replyHandler(result,nil)
                } catch {
                    replyHandler(["error":error.localizedDescription],nil)
                }
            }
        } else if action == "more" {
            menu = index >= 0
            replyHandler(menu,nil)
        } else if action == "theme" {
            let mode = info["mode"] as? String
            theme = mode == "Gelap" ? .dark : mode == "Terang" ? .light : nil
            replyHandler(true,nil)
        } else if action == "tab" {
            index = info["tab"] as? Int ?? -1
            if index < 0 { menu = false }
            replyHandler(true,nil)
        } else if action == "share", let name = info["name"] as? String,
                  name == (name as NSString).lastPathComponent, !name.hasPrefix("."),
                  let base64 = info["data"] as? String, let data = Data(base64Encoded:base64), let presenter = root {
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            do {
                try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
                let url = dir.appendingPathComponent(name)
                try data.write(to:url,options:[.atomic,.completeFileProtection])
                let sheet = UIActivityViewController(activityItems:[url],applicationActivities:nil)
                sheet.completionWithItemsHandler = { _,ok,_,_ in
                    try? FileManager.default.removeItem(at:dir)
                    replyHandler(ok,nil)
                }
                presenter.present(sheet,animated:true)
            } catch {replyHandler(false,nil)}
        } else if let id = info["id"] as? String, UUID(uuidString:id) != nil {
            DispatchQueue.global(qos:.userInitiated).async {
                let output = biometricKey(action,id)
                DispatchQueue.main.async { replyHandler(output,nil) }
            }
        } else {replyHandler(false,nil)}
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message:String, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping (Bool)->Void) {
        guard let root else {completionHandler(false);return}
        let alert = UIAlertController(title:"Sakoo",message:message,preferredStyle:.alert)
        alert.addAction(UIAlertAction(title:"Batal",style:.cancel){_ in completionHandler(false)})
        alert.addAction(UIAlertAction(title:"Lanjut",style:.default){_ in completionHandler(true)})
        root.present(alert,animated:true)
    }
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt:String, defaultText:String?, initiatedByFrame frame:WKFrameInfo, completionHandler:@escaping (String?)->Void) {
        guard let root else {completionHandler(nil);return}
        let alert = UIAlertController(title:"Sakoo",message:prompt,preferredStyle:.alert)
        alert.addTextField{$0.text=defaultText}
        alert.addAction(UIAlertAction(title:"Batal",style:.cancel){_ in completionHandler(nil)})
        alert.addAction(UIAlertAction(title:"Lanjut",style:.default){[weak alert] _ in completionHandler(alert?.textFields?.first?.text)})
        root.present(alert,animated:true)
    }
}

private func biometricKey(_ action:String,_ id:String) -> String? {
    var q:[String:Any] = [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"sakoo.local.v1",kSecAttrAccount as String:id]
    if action == "remove" {SecItemDelete(q as CFDictionary);return "OK"}
    let context = LAContext()
    context.localizedReason = "Buka jurnal Sakoo"
    context.localizedFallbackTitle = ""
    guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,error:nil) else {return nil}
    if action == "create" {
        guard let access = SecAccessControlCreateWithFlags(nil,kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,.biometryCurrentSet,nil) else {return nil}
        var key = [UInt8](repeating:0,count:32)
        guard SecRandomCopyBytes(kSecRandomDefault,32,&key) == errSecSuccess else {return nil}
        q[kSecAttrAccessControl as String] = access
        q[kSecValueData as String] = Data(key)
        return SecItemAdd(q as CFDictionary,nil) == errSecSuccess ? "OK" : nil
    }
    guard action == "read" else {return nil}
    q[kSecUseAuthenticationContext as String] = context
    q[kSecReturnData as String] = true
    var result:CFTypeRef?
    guard SecItemCopyMatching(q as CFDictionary,&result) == errSecSuccess else {return nil}
    return (result as? Data)?.base64EncodedString()
}
