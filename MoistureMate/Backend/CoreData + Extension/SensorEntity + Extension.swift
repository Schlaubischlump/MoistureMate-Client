//
//  Home + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 23.06.25.
//

import CoreData

extension SensorEntity {
    var displayName: String {
        var nameString = ""
        if let name {
            nameString += name
        }
        if let room {
            nameString += "- \(room)"
        }
        return nameString
    }
    
    var roomIcon: String {
        switch(room?.lowercased() ?? "") {
        case "bedroom": "bed.double.fill"
        case "living room", "living-room", "livingroom": "sofa.fill"
        case "office", "home office", "home-office", "homeoffice": "desktopcomputer"
        case "kitchen": "cooktop.fill"
        case "bathroom", "bath": "toilet.fill"
        case "entrance", "hallway": "door.left.hand.closed"
        default: ""
        }
    }
    
    var detailedDescription: String {
        var detailedString = ""
        if let room {
            detailedString += room
        }
        if !timeString.isEmpty {
            detailedString += "- \(timeString)"
        }
        return detailedString
    }
    
    var data: [SensorDataEntity] {
        data_?.allObjects.map { $0 as! SensorDataEntity } ?? []
    }
    
    var timeString: String {
        guard let date = lastSynced else {
            return ""
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy, HH:mm"
        return formatter.string(from: date)
    }
    
    var lastHumidity: Double? {
        data.filter { $0.kind == .humidity }
            .max(by: { $0.timestamp ?? .distantPast < $1.timestamp ?? .distantPast })?
            .value
    }
    
    var lastTemperature: Double? {
        data.filter { $0.kind == .temperature }
            .max(by: { $0.timestamp ?? .distantPast < $1.timestamp ?? .distantPast })?
            .value
    }
}
