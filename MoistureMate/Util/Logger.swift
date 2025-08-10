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
    static var api: Logger?
    static var homeViewModel: Logger?
    static var sensorViewModel: Logger?
    static var apn: Logger?
    
    enum Kind {
        case api
        case homeViewModel
        case sensorViewModel
        case apn
        
        var name: String {
            switch(self) {
            case .api:              "API"
            case .homeViewModel:    "HomeViewModel"
            case .sensorViewModel:  "SensorViewModel"
            case .apn:              "APN"
            }
        }
    }
    
    static func enable(_ logger: Kind) {
        switch(logger) {
        case .api:              Log.api = Logger(subsystem: subsystem, category: logger.name)
        case .homeViewModel:    Log.homeViewModel = Logger(subsystem: subsystem, category: logger.name)
        case .sensorViewModel:  Log.sensorViewModel = Logger(subsystem: subsystem, category: logger.name)
        case .apn:              Log.apn = Logger(subsystem: subsystem, category: logger.name)
        }
    }
    
    static func disable(_ logger: Kind) {
        switch(logger) {
        case .api:              Log.api = nil
        case .homeViewModel:    Log.homeViewModel = nil
        case .sensorViewModel:  Log.sensorViewModel = nil
        case .apn:              Log.apn = nil
        }
    }
}
