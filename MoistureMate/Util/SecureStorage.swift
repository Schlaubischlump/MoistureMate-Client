//
//  SecureStorage.swift
//  MoistureMate
//
//  Created by David Klopp on 28.08.25.
//
import Foundation
import Security

import Foundation
import Security
import SwiftUI


extension Notification.Name {
    static let secureStorageDidChange = Notification.Name("de.schlaubi.secureStorageDidChange")
}

// MARK: - Manager

final class SecureStorageManager {
    static let shared = SecureStorageManager(service: Bundle.main.bundleIdentifier ?? "DefaultService")

    let service: String

    init(service: String) {
        self.service = service
    }

    // MARK: Public API

    func set<Value: Codable>(_ value: Value, forKey key: String) {
        guard let keyRef = Self.loadOrCreateKey(tag: key),
              let publicKey = SecKeyCopyPublicKey(keyRef) else { return }

        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(value) else { return }

        var error: Unmanaged<CFError>?
        guard let cipher = SecKeyCreateEncryptedData(publicKey,
            .eciesEncryptionStandardVariableIVX963SHA256AESGCM,
            data as CFData,
            &error
        ) else {
            if let error {
                Log.secureStorage?.error("Encryption error: \(error.takeRetainedValue())")
            } else {
                Log.secureStorage?.error("Unknown encryption error.")
            }
            return
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: cipher as Data
        ]

        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
        NotificationCenter.default.post(
            name: .secureStorageDidChange,
            object: self,
            userInfo: ["key": key, "service": service]
        )
    }

    func get<Value: Codable>(_ type: Value.Type, forKey key: String) -> Value? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true
        ]

        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let cipher = item as? Data,
              let keyRef = Self.loadOrCreateKey(tag: key) else { return nil }

        var error: Unmanaged<CFError>?
        guard let clear = SecKeyCreateDecryptedData(keyRef,
            .eciesEncryptionStandardVariableIVX963SHA256AESGCM,
            cipher as CFData,
            &error
        ) else {
            if let error {
                Log.secureStorage?.error("Decryption error: \(error.takeRetainedValue())")
            } else {
                Log.secureStorage?.error("Unknown decryption error.")
            }
            return nil
        }

        let decoder = JSONDecoder()
        return try? decoder.decode(Value.self, from: clear as Data)
    }

    func remove(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
        NotificationCenter.default.post(
            name: .secureStorageDidChange,
            object: self,
            userInfo: ["key": key, "service": service]
        )
    }

    // MARK: - Key Management

    fileprivate static func loadOrCreateKey(tag: String) -> SecKey? {
        let tagData = tag.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrApplicationTag as String: tagData,
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecReturnRef as String: true
        ]

        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess {
            return (item as! SecKey)
        }

        let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            .privateKeyUsage,
            nil
        )!

        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeECSECPrimeRandom,
            kSecAttrKeySizeInBits as String: 256,
            kSecAttrTokenID as String: kSecAttrTokenIDSecureEnclave,
            kSecPrivateKeyAttrs as String: [
                kSecAttrIsPermanent as String: true,
                kSecAttrApplicationTag as String: tagData,
                kSecAttrAccessControl as String: access
            ]
        ]

        return SecKeyCreateRandomKey(attributes as CFDictionary, nil)
    }
}

extension SecureStorageManager {
    func string(forKey key: String) -> String? {
        get(String.self, forKey: key)
    }
    
    func integer(forKey key: String) -> Int? {
        get(Int.self, forKey: key)
    }
    
    func double(forKey key: String) -> Double? {
        get(Double.self, forKey: key)
    }
    
    func float(forKey key: String) -> Float? {
        get(Float.self, forKey: key)
    }
    
    func bool(forKey key: String) -> Bool? {
        get(Bool.self, forKey: key)
    }
}

// MARK: - Property Wrapper

@propertyWrapper
final class SecureStorage<Value: Codable & Sendable>: ObservableObject {
    private let key: String
    private let service: String?
    private let secureStorageManager: SecureStorageManager

    @Published private var storedValue: Value?

    init(_ key: String, service: String? = nil) {
        self.key = key
        self.service = service

        // Select manager
        if let service {
            self.secureStorageManager = SecureStorageManager(service: service)
        } else {
            self.secureStorageManager = SecureStorageManager.shared
        }

        // Load initial value
        self.storedValue = secureStorageManager.get(Value.self, forKey: key)

        // Observe external changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleExternalChange(_:)),
            name: .secureStorageDidChange,
            object: nil
        )
    }

    var wrappedValue: Value? {
        get { storedValue }
        set {
            storedValue = newValue
            saveOrDelete(newValue)
            postChangeNotification()
        }
    }

    /// SwiftUI Binding support
    var projectedValue: Binding<Value?> {
        Binding<Value?>(
            get: { self.storedValue },
            set: { newValue in
                self.storedValue = newValue
                self.saveOrDelete(newValue)
                self.postChangeNotification()
            }
        )
    }

    private func saveOrDelete(_ value: Value?) {
        if let value = value {
            secureStorageManager.set(value, forKey: key)
        } else {
            secureStorageManager.remove(key: key)
        }
    }

    private func postChangeNotification() {
        NotificationCenter.default.post(
            name: .secureStorageDidChange,
            object: self,
            userInfo: ["key": key, "service": secureStorageManager.service]
        )
    }

    @objc private func handleExternalChange(_ notification: Notification) {
        guard let info = notification.userInfo,
              let changedKey = info["key"] as? String,
              changedKey == key,
              let changedService = info["service"] as? String?,
              changedService == service
        else { return }

        // Reload the value from SecureStorageManager
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.storedValue = self.secureStorageManager.get(Value.self, forKey: self.key)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}


