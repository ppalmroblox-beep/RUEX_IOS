//  RUEX TEAM — ContentView.swift
//  หน้าแอป (WebView) + เมนูลัดแบบ native ที่เปิดด้วยการแตะ 3 นิ้ว 2 ครั้ง
//  © 2026 RECO STUDIO

import SwiftUI
import WebKit

final class AppState: ObservableObject {
    @Published var firstLoadDone = false
    @Published var failed = false
    @Published var menuOpen = false
    /// ข้อมูลคีย์/การตั้งค่าที่หน้าเว็บส่งมา (มีเมื่อใส่คีย์แล้วเท่านั้น)
    @Published var info: [String: Any] = [:]
    @Published var cfg: [String: Any] = [:]
    /// UDID จริงของเครื่อง (ได้จากการดาวน์โหลด UUID บนเว็บ)
    @Published var udid: String = UserDefaults.standard.string(forKey: "rx_udid") ?? ""
    weak var webView: WKWebView?

    var hasKey: Bool { !info.isEmpty }

    func reload() {
        failed = false
        if let w = webView { if w.url == nil { w.load(URLRequest(url: RX.startURL)) } else { w.reload() } }
    }

    /// เรียกฟังก์ชันในหน้าเว็บ (window.RX)
    func js(_ code: String, _ done: ((Any?) -> Void)? = nil) {
        webView?.evaluateJavaScript(code) { r, _ in done?(r) }
    }
    func refreshCfg() {
        js("window.RX ? JSON.stringify(RX.cfg()) : ''") { [weak self] r in
            guard let s = r as? String, let d = s.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
            DispatchQueue.main.async { self?.cfg = o }
        }
    }
    func set(_ name: String, _ value: Any) {
        let v: String
        if let b = value as? Bool { v = b ? "true" : "false" } else { v = "'\(value)'" }
        js("window.RX && RX.set('\(name)', \(v))") { [weak self] _ in self?.refreshCfg() }
    }
}

struct ContentView: View {
    @StateObject private var state = AppState()
    @AppStorage("rx_haptic") private var haptic = true

    var body: some View {
        ZStack {
            LunarBackground()
            WebView(state: state)
                .ignoresSafeArea(.container, edges: .bottom)
                .opacity(state.firstLoadDone ? 1 : 0)

            if !state.firstLoadDone && !state.failed { SplashView().transition(.opacity) }
            if state.failed { OfflineView { state.reload() }.transition(.opacity) }

            if state.menuOpen {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture { close() }
                    .transition(.opacity)
                QuickPanel(state: state, close: close)
                    .frame(maxWidth: 430)
                    .padding(.horizontal, 6)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(2)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: state.menuOpen)
        // กลับมาจากหน้า "เชื่อมต่อเครื่อง" (ruexteam://udid) → โหลดหน้าใหม่ให้ UDID แสดง
        .onOpenURL { _ in state.webView?.reload() }
        .animation(.easeInOut(duration: 0.35), value: state.firstLoadDone)
    }

    private func close() { state.menuOpen = false }
}

// MARK: - Background / Splash / Offline

struct LunarBackground: View {
    var body: some View {
        ZStack {
            RX.bg
            RadialGradient(colors: [Color(hex: 0xA855F7).opacity(0.30), .clear], center: UnitPoint(x: 0.15, y: 0.05), startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color(hex: 0x7E22CE).opacity(0.25), .clear], center: UnitPoint(x: 0.9, y: 0.25), startRadius: 0, endRadius: 360)
            RadialGradient(colors: [Color(hex: 0xC084FC).opacity(0.14), .clear], center: UnitPoint(x: 0.5, y: 1.0), startRadius: 0, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct SplashView: View {
    @State private var pop = false
    var body: some View {
        ZStack {
            LunarBackground()
            VStack(spacing: 18) {
                Image("Logo").resizable().scaledToFit().frame(width: 230)
                    .shadow(color: Color(hex: 0xA855F7).opacity(0.55), radius: pop ? 30 : 14)
                    .scaleEffect(pop ? 1 : 0.85)
                ProgressView().tint(Color(hex: 0xE9D5FF))
            }
        }
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { pop = true } }
    }
}

struct OfflineView: View {
    var retry: () -> Void
    var body: some View {
        ZStack {
            LunarBackground()
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark").font(.system(size: 44, weight: .semibold)).foregroundColor(Color(hex: 0xE9D5FF))
                Text("เชื่อมต่อไม่ได้").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
                Text("ตรวจสอบอินเทอร์เน็ต แล้วลองใหม่อีกครั้ง").font(.system(size: 14)).foregroundColor(RX.sub)
                Button(action: retry) {
                    Label("ลองใหม่", systemImage: "arrow.clockwise")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                        .frame(width: 200, height: 52)
                        .background(LinearGradient(colors: [Color(hex: 0xC084FC), Color(hex: 0x7E22CE)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }.padding(.top, 8)
            }.padding(30)
        }
    }
}

// MARK: - WebView + bridge + three-finger double tap

struct WebView: UIViewRepresentable {
    @ObservedObject var state: AppState

    func makeCoordinator() -> Coordinator { Coordinator(state: state) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.allowsInlineMediaPlayback = true
        let hwid = DeviceID.value
        let model = DeviceID.modelName.replacingOccurrences(of: "'", with: "")
        let js = "window.RECO_HWID='\(hwid)';window.RECO_DEVICE='\(model)';window.RECO_APP=true;"
        cfg.userContentController.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        cfg.userContentController.add(context.coordinator, name: "rx")

        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.isOpaque = false
        wv.backgroundColor = .clear
        wv.scrollView.backgroundColor = .clear
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        wv.allowsBackForwardNavigationGestures = true
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        wv.evaluateJavaScript("navigator.userAgent") { ua, _ in
            if let ua = ua as? String { wv.customUserAgent = ua + " " + RX.userAgentSuffix }
            wv.load(URLRequest(url: RX.startURL))
        }

        // แตะ 3 นิ้ว 2 ครั้ง → เปิดเมนู (ไม่มีปุ่มลอย)
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.threeTap))
        tap.numberOfTouchesRequired = 3
        tap.numberOfTapsRequired = 2
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        wv.addGestureRecognizer(tap)

        let refresh = UIRefreshControl()
        refresh.tintColor = UIColor(red: 0.91, green: 0.84, blue: 1, alpha: 1)
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.pull(_:)), for: .valueChanged)
        wv.scrollView.refreshControl = refresh

        state.webView = wv
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, UIGestureRecognizerDelegate {
        let state: AppState
        init(state: AppState) { self.state = state }

        @objc func threeTap() {
            if UserDefaults.standard.object(forKey: "rx_haptic") as? Bool ?? true {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            state.refreshCfg()
            state.menuOpen.toggle()
        }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }

        @objc func pull(_ sender: UIRefreshControl) {
            state.webView?.reload()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { sender.endRefreshing() }
        }

        // ข้อมูลจากหน้าเว็บ
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let body = m.body as? [String: Any] else { return }
            DispatchQueue.main.async {
                if let i = body["info"] as? [String: Any] { self.state.info = i }
                if let c = body["cfg"] as? [String: Any] { self.state.cfg = c }
                if let u = body["udid"] as? String, !u.isEmpty { self.state.udid = u; UserDefaults.standard.set(u, forKey: "rx_udid") }
            }
        }

        private func openExternal(_ url: URL) {
            UIApplication.shared.open(url, options: [:]) { ok in
                if !ok, url.scheme?.lowercased() == "happ", let store = URL(string: "https://apps.apple.com/app/id6504287215") {
                    UIApplication.shared.open(store)
                }
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url, let scheme = url.scheme?.lowercased() else { return decisionHandler(.allow) }
            if ["about", "blob", "data"].contains(scheme) { return decisionHandler(.allow) }
            if scheme != "http" && scheme != "https" { openExternal(url); return decisionHandler(.cancel) }
            let host = url.host?.lowercased() ?? ""
            if action.targetFrame == nil || (!RX.allowedHosts.contains(host) && action.navigationType == .linkActivated) {
                openExternal(url); return decisionHandler(.cancel)
            }
            // หน้าเปลี่ยน → ล้างข้อมูลคีย์ เดี๋ยวหน้าใหม่ส่งมาเอง
            if action.targetFrame?.isMainFrame == true { DispatchQueue.main.async { self.state.info = [:] } }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            state.failed = false
            state.firstLoadDone = true
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { handle(error) }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { handle(error) }
        private func handle(_ error: Error) {
            let ns = error as NSError
            if ns.code == NSURLErrorCancelled || (ns.domain == "WebKitErrorDomain" && ns.code == 102) { return }
            if !state.firstLoadDone { state.failed = true }
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url { openExternal(url) }
            return nil
        }

        private func top() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes.first { $0.activationState == .foregroundActive } as? UIWindowScene
            var vc = scene?.windows.first { $0.isKeyWindow }?.rootViewController
            while let p = vc?.presentedViewController { vc = p }
            return vc
        }
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "ตกลง", style: .default) { _ in completionHandler() })
            if let t = top() { t.present(a, animated: true) } else { completionHandler() }
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "ยกเลิก", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "ยืนยัน", style: .default) { _ in completionHandler(true) })
            if let t = top() { t.present(a, animated: true) } else { completionHandler(false) }
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "ยกเลิก", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "ตกลง", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            if let t = top() { t.present(a, animated: true) } else { completionHandler(nil) }
        }
    }
}


// MARK: - แผงตั้งค่าด่วน (หน้าเว็บ /quick ใช้ session เดียวกับแอป) — แตะ 3 นิ้ว 2 ครั้ง
struct QuickPanel: View {
    @ObservedObject var state: AppState
    var close: () -> Void
    var body: some View {
        VStack {
            Spacer(minLength: 40)
            QuickWeb(close: close, reloadMain: { state.webView?.reload() })
                .frame(height: min(UIScreen.main.bounds.height * 0.86, 760))
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct QuickWeb: UIViewRepresentable {
    var close: () -> Void
    var reloadMain: () -> Void
    func makeCoordinator() -> C { C(self) }
    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.userContentController.add(context.coordinator, name: "rx")
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.isOpaque = false; wv.backgroundColor = .clear; wv.scrollView.backgroundColor = .clear
        wv.scrollView.bounces = false
        wv.navigationDelegate = context.coordinator
        wv.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 " + RX.userAgentSuffix
        var u = URLComponents(url: RX.startURL.appendingPathComponent("quick"), resolvingAgainstBaseURL: false)!
        u.queryItems = [URLQueryItem(name: "t", value: String(Int(Date().timeIntervalSince1970)))]
        wv.load(URLRequest(url: u.url!))
        return wv
    }
    func updateUIView(_ v: WKWebView, context: Context) {}
    final class C: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let p: QuickWeb
        init(_ p: QuickWeb) { self.p = p }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let b = m.body as? [String: Any], let t = b["type"] as? String else { return }
            DispatchQueue.main.async {
                switch t {
                case "close", "openApp": self.p.close()
                case "happ": self.p.reloadMain()
                default: break
                }
            }
        }
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = a.request.url, let sc = url.scheme?.lowercased(), sc != "http", sc != "https", sc != "about" {
                UIApplication.shared.open(url); return decisionHandler(.cancel)
            }
            decisionHandler(.allow)
        }
    }
}
