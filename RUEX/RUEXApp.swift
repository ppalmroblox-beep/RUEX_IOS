//  RUEX TEAM — RUEXApp.swift
//  © 2026 RECO STUDIO · https://ruexteam.x-reco.xyz

import SwiftUI

@main
struct RUEXApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

enum RX {
    /// หน้าแอปบนเว็บ (แก้ตรงนี้ถ้าย้ายโดเมน)
    static let startURL = URL(string: "https://ruexteam.x-reco.xyz/")!
    static let pingURL = URL(string: "https://ruexteam.x-reco.xyz/ping")!
    /// โดเมนที่เปิดในแอป (x-reco.xyz ใช้ตอนล็อกอินตัวแทน) ที่เหลือเปิดด้วย Safari/แอปภายนอก
    static let allowedHosts: Set<String> = ["ruexteam.x-reco.xyz", "x-reco.xyz", "www.x-reco.xyz"]
    static let userAgentSuffix = "RUEXApp/2.0 (iOS)"

    // สีธีม Lunar
    static let bg = Color(hex: 0x080510)
    static let panel = Color(hex: 0x0E0A18)
    static let panel2 = Color(hex: 0x150F24)
    static let line = Color(hex: 0xC19BFF).opacity(0.18)
    static let ink = Color(hex: 0xF7F2FF)
    static let sub = Color(hex: 0xA99BC4)
    static let faint = Color(hex: 0x6F6388)
    static let accents: [(String, Color)] = [
        ("ม่วง", Color(hex: 0xA855F7)), ("ฟ้า", Color(hex: 0x3B82F6)),
        ("ชมพู", Color(hex: 0xEC4899)), ("เขียว", Color(hex: 0x22C55E)), ("ส้ม", Color(hex: 0xF97316))
    ]
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
