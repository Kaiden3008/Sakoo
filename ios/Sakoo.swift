import SwiftUI
import WebKit
import LocalAuthentication
import Security

@main
struct SakooApp: App {
    @StateObject private var model = Journal()
    @Environment(\.scenePhase) var phase
    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .bottom) {
                Browser(journal: model)
                if model.index >= 0 {
                    NavigationDock(model: model).padding(.horizontal, 10).padding(.bottom, 5)
                }
                if phase != .active {
                    Color.black.ignoresSafeArea()
                    Text("Sakoo").font(.title.bold()).foregroundStyle(.yellow).frame(maxWidth:.infinity,maxHeight:.infinity)
                }
            }
        }
    }
}
struct NavigationDock: View {
    @ObservedObject var model: Journal
    let icons = ["chart.bar.fill","book.closed","plus.circle.fill","calendar","ellipsis.circle"]
    let labels = ["Ringkasan","Riwayat","Catat","Rencana","Lainnya"]
    let gold = Color(red: 0.92, green: 0.78, blue: 0.52)
    var controls: some View {
        HStack(spacing: 0) {
            ForEach(0..<5,id: \.self) { i in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    model.view.evaluateJavaScript("window.sakTab(\(i))",completionHandler:nil)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: icons[i]).font(.system(size:i == 2 ? 25 : 19)).frame(height:26)
                        Text(labels[i]).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth:.infinity,minHeight:52)
                    .foregroundColor(model.index == i || i == 2 ? gold : .white)
                    .background(model.index == i ? gold.opacity(0.16) : Color.clear, in: Capsule())
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }.padding(5).environment(\.colorScheme,.dark)
    }
    var body: some View {
        if #available(iOS 26.0, *) {
            controls.glassEffect(.regular.tint(.black.opacity(0.68)), in: Capsule())
        } else {
            controls.background(.ultraThinMaterial,in:Capsule()).background(Color.black.opacity(0.84),in:Capsule())
        }
    }
}
struct Browser: UIViewRepresentable {
    let journal: Journal
    func makeUIView(context: Context) -> WKWebView { journal.view }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

@MainActor final class Journal: NSObject, ObservableObject, WKScriptMessageHandlerWithReply, WKNavigationDelegate, WKUIDelegate {
    @Published var index = -1
    private var root: UIViewController? { view.window?.rootViewController }
    lazy var view: WKWebView = {
        let config = WKWebViewConfiguration()
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name:"sakoo")
        let browser = WKWebView(frame:.zero, configuration:config)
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
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?)->Void) {
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
              let info = message.body as? [String:Any], let action = info["action"] as? String else {replyHandler(false,nil);return}
        if action == "tab" {
            index = info["tab"] as? Int ?? -1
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
