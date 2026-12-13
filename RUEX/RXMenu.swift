//  RUEX TEAM — RXMenu.swift
//  เมนูลัด (แตะ 3 นิ้ว 2 ครั้ง) · การ์ดกระจกฝ้า + แท็บไอคอน + ไทล์เปิด/ปิด
//  © 2026 RECO STUDIO

import SwiftUI
import UIKit

enum RXTab: Int, CaseIterable, Identifiable {
    case boost, dns, test, info, setting
    var id: Int { rawValue }
    var title: String { ["บูส", "DNS", "ทดสอบ", "ข้อมูล", "ตั้งค่า"][rawValue] }
    var icon: String { ["bolt.fill", "globe.asia.australia.fill", "waveform.path.ecg", "person.text.rectangle.fill", "slider.horizontal.3"][rawValue] }
}

struct RXMenu: View {
    @ObservedObject var state: AppState
    var close: () -> Void

    @State private var tab: RXTab = .boost
    @Namespace private var tabNS
    @AppStorage("rx_accent") private var accentIdx = 0
    @AppStorage("rx_opacity") private var panelOpacity = 0.9
    @AppStorage("rx_scale") private var panelScale = 1.0
    @AppStorage("rx_haptic") private var haptic = true
    @State private var toast = ""
    @State private var glow = false

    private var accent: Color { RX.accents[min(max(accentIdx, 0), RX.accents.count - 1)].1 }
    private var accent2: Color { accent.opacity(0.55) }

    var body: some View {
        GeometryReader { geo in
            let w = min(geo.size.width - 28, 420)
            let h = min(geo.size.height * 0.80, 680)
            VStack(spacing: 0) {
                header
                tabBar.padding(.horizontal, 14).padding(.top, 4)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) { content }
                        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 20)
                }
            }
            .frame(width: w, height: h)
            .background(
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    RX.panel.opacity(panelOpacity)
                    RadialGradient(colors: [accent.opacity(0.35), .clear], center: .topLeading, startRadius: 0, endRadius: 320)
                    RadialGradient(colors: [Color(hex: 0xE9D5FF).opacity(0.10), .clear], center: .topTrailing, startRadius: 0, endRadius: 260)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(LinearGradient(colors: [accent.opacity(0.85), Color.white.opacity(0.08), accent.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.2))
            .overlay(alignment: .bottom) { toastView }
            .shadow(color: accent.opacity(glow ? 0.45 : 0.25), radius: glow ? 46 : 30)
            .shadow(color: .black.opacity(0.6), radius: 24, y: 16)
            .scaleEffect(panelScale)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .tint(accent)
        .onAppear { withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { glow = true } }
    }

    // MARK: header
    private var header: some View {
        HStack(spacing: 12) {
            Image("Logo").resizable().scaledToFit().frame(width: 48, height: 48)
                .shadow(color: accent.opacity(0.7), radius: 10)
            VStack(alignment: .leading, spacing: 4) {
                Text("RUEX TEAM").font(.system(size: 18, weight: .heavy)).foregroundColor(.white)
                HStack(spacing: 6) {
                    Circle().fill(state.hasKey ? Color(hex: 0x4ADE80) : Color(hex: 0xFBBF24)).frame(width: 7, height: 7)
                        .shadow(color: state.hasKey ? Color(hex: 0x4ADE80) : .clear, radius: 4)
                    Text(state.hasKey ? "เหลือ \(str("left")) · \(str("node"))" : "ยังไม่ใส่คีย์")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(RX.sub).lineLimit(1)
                }
            }
            Spacer()
            Button(action: close) {
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.8))
                    .frame(width: 34, height: 34).background(Color.white.opacity(0.08)).clipShape(Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.1)))
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 10)
    }

    // MARK: tab bar
    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(RXTab.allCases) { t in
                Button {
                    if haptic { UISelectionFeedbackGenerator().selectionChanged() }
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { tab = t }
                    if t == .boost || t == .dns { state.refreshCfg() }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon).font(.system(size: 16, weight: .semibold))
                        Text(t.title).font(.system(size: 10.5, weight: .bold))
                    }
                    .foregroundColor(tab == t ? .white : RX.sub)
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background {
                        if tab == t {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .shadow(color: accent.opacity(0.6), radius: 10, y: 4)
                                .matchedGeometryEffect(id: "tab", in: tabNS)
                        }
                    }
                }.buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Color.black.opacity(0.28))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.06)))
    }

    // MARK: content
    @ViewBuilder private var content: some View {
        switch tab {
        case .boost: boostTab
        case .dns: dnsTab
        case .test: card { RXTestView(accent: accent) }
        case .info: infoTab
        case .setting: settingTab
        }
    }

    private var route: String { state.cfg["route"] as? String ?? "all" }
    private func flag(_ k: String) -> Bool { state.cfg[k] as? Bool ?? false }

    @ViewBuilder private var boostTab: some View {
        if !state.hasKey { needKey() } else {
            label("เส้นทางเน็ต", "point.topleft.down.curvedto.point.bottomright.up")
            HStack(spacing: 8) {
                routeTile("ทั้งเครื่อง", "globe", "all")
                routeTile("อัจฉริยะ", "sparkles", "smart")
                routeTile("เฉพาะเกม", "gamecontroller.fill", "game")
            }
            label("ปรับแต่ง", "slider.horizontal.3").padding(.top, 4)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                toggleTile("บล็อกโฆษณา", "shield.fill", "ads")
                toggleTile("โหมดเร็ว", "hare.fill", "fast")
                toggleTile("FakeDNS", "bolt.horizontal.fill", "fakedns")
                toggleTile("ในบ้านวิ่งตรง", "house.fill", "lan")
            }
            primary("ใช้เลย · ส่งเข้า Happ", "paperplane.fill") {
                state.js("window.RX && RX.save()"); flash("ส่งการตั้งค่าเข้า Happ แล้ว")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { close() }
            }.padding(.top, 6)
            ghost("นำเข้าโหนดเข้า Happ", "square.and.arrow.down.fill") { state.js("window.RX && RX.importSub()"); close() }
        }
    }

    @ViewBuilder private var dnsTab: some View {
        if !state.hasKey { needKey() } else {
            let cur = state.cfg["dns"] as? String ?? "cloudflare"
            label("เลือก DNS", "globe.asia.australia.fill")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                dnsTile("Cloudflare", "1.1.1.1", "bolt.fill", "cloudflare", cur)
                dnsTile("Google", "8.8.8.8", "magnifyingglass", "google", cur)
                dnsTile("AdGuard", "บล็อกโฆษณา", "shield.fill", "adguard", cur)
                dnsTile("Quad9", "ปลอดภัย", "lock.fill", "quad9", cur)
            }
            primary("บันทึกและส่งเข้า Happ", "paperplane.fill") { state.js("window.RX && RX.save()"); close() }.padding(.top, 6)
        }
    }

    @ViewBuilder private var infoTab: some View {
        if state.hasKey {
            label("คีย์", "key.fill")
            card {
                VStack(spacing: 0) {
                    row("key.fill", "คีย์", str("key"))
                    row("shippingbox.fill", "แพ็กเกจ", str("plan"))
                    row("hourglass", "เหลือเวลา", str("left"), hi: true)
                    row("calendar", "หมดอายุ", str("exp"))
                    row("server.rack", "เซิร์ฟเวอร์", str("node"), last: true)
                }
            }
        }
        label("เครื่องนี้", "iphone").padding(.top, 2)
        card {
            VStack(spacing: 0) {
                row("iphone", "รุ่น", DeviceID.modelName)
                row("gear", "iOS", UIDevice.current.systemVersion)
                row("touchid", "UDID", state.udid.isEmpty ? "ยังไม่เชื่อมต่อ" : mask(state.udid), hi: !state.udid.isEmpty)
                row("app.badge.fill", "เวอร์ชันแอป", (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "-", last: true)
            }
        }
        primary(state.udid.isEmpty ? "ดาวน์โหลด UUID · เชื่อมต่อเครื่อง" : "เชื่อมต่อเครื่องใหม่", "arrow.down.circle.fill") {
            var c = URLComponents(url: RX.startURL.appendingPathComponent("udid"), resolvingAgainstBaseURL: false)!
            c.queryItems = [URLQueryItem(name: "hw", value: DeviceID.value)]
            if let u = c.url { UIApplication.shared.open(u) }
        }.padding(.top, 4)
        Text("รีเซ็ตคีย์ (HWID) ทำได้ที่เว็บ ruexteam.x-reco.xyz").font(.system(size: 11.5)).foregroundColor(RX.faint)
    }

    @ViewBuilder private var settingTab: some View {
        label("สีธีม", "paintpalette.fill")
        card {
            HStack(spacing: 0) {
                ForEach(RX.accents.indices, id: \.self) { i in
                    Button { withAnimation { accentIdx = i } } label: {
                        Circle().fill(RX.accents[i].1).frame(width: 32, height: 32)
                            .overlay(Circle().stroke(.white, lineWidth: accentIdx == i ? 2.5 : 0).padding(-3))
                            .shadow(color: RX.accents[i].1.opacity(0.8), radius: accentIdx == i ? 10 : 0)
                            .frame(maxWidth: .infinity)
                    }.buttonStyle(.plain)
                }
            }.padding(.vertical, 4)
        }
        label("หน้าตาเมนู", "rectangle.on.rectangle").padding(.top, 2)
        card {
            VStack(spacing: 14) {
                slider("ความทึบ", "circle.lefthalf.filled", value: $panelOpacity, range: 0.55...1, fmt: { "\(Int($0 * 100))%" })
                slider("ขนาด", "arrow.up.left.and.arrow.down.right", value: $panelScale, range: 0.85...1.1, fmt: { String(format: "%.2fx", $0) })
                Toggle(isOn: $haptic) {
                    HStack(spacing: 10) { iconBubble("iphone.radiowaves.left.and.right", on: haptic); Text("สั่นเมื่อแตะ").font(.system(size: 14, weight: .semibold)).foregroundColor(RX.ink) }
                }.tint(accent)
            }
        }
        HStack(spacing: 8) {
            ghost("รีโหลด", "arrow.clockwise") { state.reload(); close() }
            ghost("เปิด Happ", "arrow.up.forward.app.fill") { if let u = URL(string: "happ://") { UIApplication.shared.open(u) } }
        }.padding(.top, 4)
        HStack(spacing: 6) {
            Image(systemName: "hand.tap.fill").foregroundColor(accent)
            Text("แตะ 3 นิ้ว 2 ครั้งในแอปนี้ เพื่อเปิด/ปิดเมนู").font(.system(size: 11.5)).foregroundColor(RX.faint)
        }.frame(maxWidth: .infinity).padding(.top, 6)
    }

    // MARK: building blocks
    private func str(_ k: String) -> String { (state.info[k] as? String) ?? "-" }
    private func mask(_ s: String) -> String { s.count > 14 ? String(s.prefix(8)) + "••••" + String(s.suffix(6)) : s }
    private func flash(_ t: String) {
        withAnimation { toast = t }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { withAnimation { if toast == t { toast = "" } } }
    }
    private var toastView: some View {
        Group {
            if !toast.isEmpty {
                Label(toast, systemImage: "checkmark.circle.fill").font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(.ultraThinMaterial).clipShape(Capsule()).overlay(Capsule().stroke(accent.opacity(0.6)))
                    .padding(.bottom, 16).transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func needKey() -> some View {
        card {
            VStack(spacing: 10) {
                iconBubble("key.fill", on: true, size: 54)
                Text("ใส่คีย์ในแอปก่อน").font(.system(size: 16, weight: .bold)).foregroundColor(RX.ink)
                Text("ปลดล็อกด้วยคีย์แล้วจะปรับค่าได้ทันที").font(.system(size: 12.5)).foregroundColor(RX.sub)
            }.frame(maxWidth: .infinity).padding(.vertical, 22)
        }
    }

    private func card<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().padding(14)
            .background(Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.07)))
    }

    private func label(_ t: String, _ icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold))
            Text(t).font(.system(size: 12, weight: .bold)).tracking(0.4)
        }.foregroundColor(RX.faint)
    }

    private func iconBubble(_ icon: String, on: Bool, size: CGFloat = 36) -> some View {
        Image(systemName: icon).font(.system(size: size * 0.42, weight: .semibold))
            .foregroundColor(on ? .white : RX.sub)
            .frame(width: size, height: size)
            .background(on ? AnyView(LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyView(Color.white.opacity(0.06)))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .shadow(color: on ? accent.opacity(0.6) : .clear, radius: 8)
    }

    private func routeTile(_ t: String, _ icon: String, _ v: String) -> some View {
        let on = route == v
        return Button { if haptic { UIImpactFeedbackGenerator(style: .light).impactOccurred() }; state.set("route", v) } label: {
            VStack(spacing: 8) {
                iconBubble(icon, on: on, size: 40)
                Text(t).font(.system(size: 12.5, weight: .bold)).foregroundColor(on ? .white : RX.sub)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(on ? accent.opacity(0.14) : Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? accent.opacity(0.75) : Color.white.opacity(0.07), lineWidth: on ? 1.4 : 1))
        }.buttonStyle(.plain)
    }

    private func toggleTile(_ t: String, _ icon: String, _ key: String) -> some View {
        let on = flag(key)
        return Button { if haptic { UIImpactFeedbackGenerator(style: .light).impactOccurred() }; state.set(key, !on) } label: {
            HStack(spacing: 10) {
                iconBubble(icon, on: on, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.system(size: 13, weight: .bold)).foregroundColor(RX.ink).lineLimit(1).minimumScaleFactor(0.8)
                    Text(on ? "เปิดอยู่" : "ปิดอยู่").font(.system(size: 11, weight: .semibold)).foregroundColor(on ? accent : RX.faint)
                }
                Spacer(minLength: 0)
            }
            .padding(11)
            .background(on ? accent.opacity(0.12) : Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? accent.opacity(0.6) : Color.white.opacity(0.07)))
        }.buttonStyle(.plain)
    }

    private func dnsTile(_ t: String, _ sub: String, _ icon: String, _ v: String, _ cur: String) -> some View {
        let on = cur == v
        return Button { if haptic { UISelectionFeedbackGenerator().selectionChanged() }; state.set("dns", v) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack { iconBubble(icon, on: on, size: 34); Spacer()
                    Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 18)).foregroundColor(on ? accent : RX.faint) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.system(size: 14, weight: .bold)).foregroundColor(RX.ink)
                    Text(sub).font(.system(size: 11)).foregroundColor(RX.faint)
                }
            }
            .padding(12)
            .background(on ? accent.opacity(0.12) : Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? accent.opacity(0.6) : Color.white.opacity(0.07)))
        }.buttonStyle(.plain)
    }

    private func slider(_ t: String, _ icon: String, value: Binding<Double>, range: ClosedRange<Double>, fmt: @escaping (Double) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                iconBubble(icon, on: false, size: 30)
                Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(RX.ink)
                Spacer()
                Text(fmt(value.wrappedValue)).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(accent)
            }
            Slider(value: value, in: range)
        }
    }

    private func row(_ icon: String, _ k: String, _ v: String, hi: Bool = false, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundColor(accent).frame(width: 22)
                Text(k).font(.system(size: 13.5)).foregroundColor(RX.sub)
                Spacer()
                Text(v).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundColor(hi ? accent : RX.ink).lineLimit(1)
            }.frame(height: 40)
            if !last { Divider().background(Color.white.opacity(0.06)) }
        }
    }

    private func primary(_ t: String, _ icon: String, _ tap: @escaping () -> Void) -> some View {
        Button { if haptic { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }; tap() } label: {
            Label(t, systemImage: icon).font(.system(size: 14.5, weight: .bold)).foregroundColor(.white)
                .frame(maxWidth: .infinity).frame(height: 50)
                .background(LinearGradient(colors: [accent, accent2], startPoint: .leading, endPoint: .trailing))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: accent.opacity(0.55), radius: 14, y: 6)
        }.buttonStyle(.plain)
    }

    private func ghost(_ t: String, _ icon: String, _ tap: @escaping () -> Void) -> some View {
        Button { if haptic { UIImpactFeedbackGenerator(style: .light).impactOccurred() }; tap() } label: {
            Label(t, systemImage: icon).font(.system(size: 13.5, weight: .bold)).foregroundColor(RX.ink)
                .frame(maxWidth: .infinity).frame(height: 46)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.08)))
        }.buttonStyle(.plain)
    }
}

// MARK: - แบตเตอรี่ (ข้อมูลเครื่อง)
struct RXBatteryRow: View {
    @State private var level: Float = -1
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "battery.75").font(.system(size: 13, weight: .semibold)).foregroundColor(Color(hex: 0x4ADE80)).frame(width: 22)
            Text("แบตเตอรี่").font(.system(size: 13.5)).foregroundColor(RX.sub)
            Spacer()
            Text(level < 0 ? "-" : "\(Int(level * 100))%").font(.system(size: 13.5, weight: .bold, design: .monospaced)).foregroundColor(RX.ink)
        }
        .padding(.horizontal, 12).frame(height: 40)
        .background(Color.white.opacity(0.025)).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true; level = UIDevice.current.batteryLevel }
    }
}

// MARK: - TEST: วัดปิงจริงไปยังเซิร์ฟเวอร์
struct RXTestView: View {
    let accent: Color
    @State private var samples: [Double] = []
    @State private var lost = 0
    @State private var running = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                stat("ปิงเฉลี่ย", samples.isEmpty ? "-" : "\(Int(avg)) ms")
                stat("กระตุก", samples.count < 2 ? "-" : "\(Int(jitter)) ms")
                stat("หลุด", running || !samples.isEmpty ? "\(lost)" : "-")
            }
            graph.frame(height: 110)
            Button { Task { await run() } } label: {
                Label(running ? "กำลังวัด..." : "เริ่มวัดปิง 20 ครั้ง", systemImage: running ? "hourglass" : "play.fill")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 46)
                    .background(LinearGradient(colors: [accent, accent.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }.buttonStyle(.plain).disabled(running)
            Text("วัดการเชื่อมต่อจริงจากเครื่องคุณไปเซิร์ฟเวอร์ ลองวัดตอนเปิดและปิด Happ เพื่อเทียบกัน")
                .font(.system(size: 11.5)).foregroundColor(RX.faint)
        }
    }

    private var avg: Double { samples.reduce(0, +) / Double(max(samples.count, 1)) }
    private var jitter: Double {
        guard samples.count > 1 else { return 0 }
        return zip(samples.dropFirst(), samples).map { abs($0 - $1) }.reduce(0, +) / Double(samples.count - 1)
    }

    private func stat(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(k).font(.system(size: 11)).foregroundColor(RX.faint)
            Text(v).font(.system(size: 17, weight: .heavy, design: .monospaced)).foregroundColor(RX.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
        .background(Color.white.opacity(0.03)).clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var graph: some View {
        GeometryReader { g in
            let mx = max(samples.max() ?? 100, 60)
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.025))
                if samples.count > 1 {
                    Path { p in
                        for (i, v) in samples.enumerated() {
                            let x = g.size.width * CGFloat(i) / CGFloat(19)
                            let y = g.size.height - g.size.height * CGFloat(v / mx) * 0.85 - 6
                            if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                        }
                    }
                    .stroke(accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .shadow(color: accent.opacity(0.7), radius: 6)
                } else {
                    Text("กดเริ่มเพื่อดูกราฟ").font(.system(size: 12)).foregroundColor(RX.faint)
                }
            }
        }
    }

    private func run() async {
        running = true; samples = []; lost = 0
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 3
        cfg.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        let s = URLSession(configuration: cfg)
        for _ in 0..<20 {
            let t0 = Date()
            do {
                _ = try await s.data(from: RX.pingURL)
                let ms = Date().timeIntervalSince(t0) * 1000
                await MainActor.run { samples.append(ms) }
            } catch { await MainActor.run { lost += 1 } }
            try? await Task.sleep(nanoseconds: 150_000_000)
        }
        running = false
    }
}
