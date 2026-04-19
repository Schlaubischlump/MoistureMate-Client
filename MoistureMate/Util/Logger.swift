//
//  Logger.swift
//  MoistureMate
//
//  Created by David Klopp on 10.08.25.
//
import OSLog

fileprivate let subsystem = "de.schlaubi.MoistureMate"

// You can disable logging by setting a logger to nil
struct Log {
    static private(set) var api: Logger?
    static private(set) var homeViewModel: Logger?
    static private(set) var sensorViewModel: Logger?
    static private(set) var apn: Logger?
    static private(set) var secureStorage: Logger?
    
    enum Kind {
        case api
        case homeViewModel
        case sensorViewModel
        case apn
        case secureStorage
        
        var name: String {
            switch(self) {
            case .api:              "API"
            case .homeViewModel:    "HomeViewModel"
            case .sensorViewModel:  "SensorViewModel"
            case .apn:              "APN"
            case .secureStorage:    "SecureStorage"
            }
        }
    }
    
    static func enable(_ logger: Kind) {
        switch(logger) {
        case .api:              Log.api = Logger(subsystem: subsystem, category: logger.name)
        case .homeViewModel:    Log.homeViewModel = Logger(subsystem: subsystem, category: logger.name)
        case .sensorViewModel:  Log.sensorViewModel = Logger(subsystem: subsystem, category: logger.name)
        case .apn:              Log.apn = Logger(subsystem: subsystem, category: logger.name)
        case .secureStorage:    Log.secureStorage = Logger(subsystem: subsystem, category: logger.name)
        }
    }
    
    static func disable(_ logger: Kind) {
        switch(logger) {
        case .api:              Log.api = nil
        case .homeViewModel:    Log.homeViewModel = nil
        case .sensorViewModel:  Log.sensorViewModel = nil
        case .apn:              Log.apn = nil
        case .secureStorage:    Log.secureStorage = nil
        }
    }
}
