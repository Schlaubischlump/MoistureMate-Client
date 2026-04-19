//
//  UserDefaults + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//

import Foundation

extension UUID: @retroactive RawRepresentable {
    public var rawValue: String {
        self.uuidString
    }

    public typealias RawValue = String

    public init?(rawValue: RawValue) {
        self.init(uuidString: rawValue)
    }
}

extension UserDefaults {
    func uuid(forKey: String) -> UUID? {
        if let idString = string(forKey: Keys.selectedHomeID) {
            return UUID(uuidString: idString)
        }
        return nil
    }
}

extension UserDefaults {    
    enum Keys {
        static let selectedHomeID = "homeID"
        static let serverURL = "serverURL"
        static let deviceToken = "deviceToken"
        static let setupCompleted = "setupCompleted"
        static let selectedTab = "selectedTab"
    }
    
    var selectedTab: Int {
        get { integer(forKey: Keys.selectedTab) }
        set { set(newValue, forKey: Keys.selectedTab) }
    }
    
    var setupCompleted: Bool {
        get { bool(forKey: Keys.setupCompleted) }
        set { set(newValue, forKey: Keys.setupCompleted) }
    }
    
    var serverURL: URL? {
        get { url(forKey: Keys.serverURL) }
        set { set(newValue, forKey: Keys.serverURL) }
    }
    
    var homeID: UUID? {
        get { uuid(forKey: Keys.selectedHomeID) }
        set { set(newValue?.uuidString, forKey: Keys.selectedHomeID) }
    }
    
    var deviceToken: String? {
        get { string(forKey: Keys.deviceToken) }
        set { set(newValue, forKey: Keys.deviceToken) }
    }
}
