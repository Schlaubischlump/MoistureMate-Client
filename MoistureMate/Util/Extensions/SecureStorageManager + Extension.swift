//
//  SecureStorageManager + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 28.08.25.
//

extension SecureStorageManager {
    enum Keys {
        static let base64LoginToken = "base64LoginToken"
    }
    
    var base64LoginToken: String? {
        get { string(forKey: Keys.base64LoginToken) }
        set {
            if let newValue = newValue {
                set(newValue, forKey: Keys.base64LoginToken)
            } else {
                remove(key: Keys.base64LoginToken)
            }
        }
    }
}
