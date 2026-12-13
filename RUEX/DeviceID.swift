//  RUEX TEAM — DeviceID.swift
//  © 2026 RECO STUDIO
//  รหัสเครื่องที่คงที่ (เก็บใน Keychain) ใช้เป็น HWID ของคีย์ 1 คีย์ 1 เครื่อง

import Foundation
import Security
import UIKit

enum DeviceID {
    private static let service = "xyz.xreco.boost.hwid"
    private static let account = "device"

    static var value: String {
        if let saved = read() { return saved }
        let base = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        let id = "RA" + base.replacingOccurrences(of: "-", with: "").uppercased()
        save(id)
        return id
    }

    private static func read() -> String? {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data, let s = String(data: data, encoding: .utf8), !s.isEmpty else { return nil }
        return s
    }

    private static func save(_ v: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = Data(v.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static var modelName: String {
        var sys = utsname(); uname(&sys)
        let code = withUnsafePointer(to: &sys.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        return UIDevice.current.model + " (" + code + ")"
    }
}
