//
//  AppGroup.swift
//  MoistureMate
//
//  Created by David Klopp on 26.08.25.
//
import Foundation

public enum AppGroup: String {
    case main = "group.de.schlaubi.MoistureMate"
    
    public var containerURL: URL {
        let fileManager = FileManager.default
        return switch self {
        case .main: fileManager.containerURL(forSecurityApplicationGroupIdentifier: self.rawValue)!
        }
    }
    
    public var userDefaults: UserDefaults {
        UserDefaults(suiteName: self.rawValue)!
    }
}
