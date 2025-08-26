//
//  Home + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 23.06.25.
//

import CoreData

// MARK: - Fetched Properties
extension SensorEntity {
    static func installFetchedProperties(_ objectModel: NSManagedObjectModel) {
        installTemperatureDataFetchedPoperty(objectModel)
        installLastTemperatureFetchedPoperty(objectModel)
        installHumidityDataFetchedPoperty(objectModel)
        installLastHumidityFetchedPoperty(objectModel)
    }
    
    static func installTemperatureDataFetchedPoperty(_ objectModel: NSManagedObjectModel) {
        guard let sensorEntity = objectModel.entitiesByName["SensorEntity"],
              let sensorDataEntity = objectModel.entitiesByName["SensorDataEntity"] else { return }
        
        let rawValue = SensorDataEntity.Kind.temperature.rawValue
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>()
        fetchRequest.entity = sensorDataEntity
        fetchRequest.predicate = NSPredicate(format: "sensor == $FETCH_SOURCE AND kind_ == %d", rawValue)
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: true)]
        
        let fetchedProperty = NSFetchedPropertyDescription()
        fetchedProperty.name = "temperatureData"
        sensorEntity.properties.append(fetchedProperty)
        fetchedProperty.fetchRequest = fetchRequest
    }
    
    static func installLastTemperatureFetchedPoperty(_ objectModel: NSManagedObjectModel) {
        guard let sensorEntity = objectModel.entitiesByName["SensorEntity"],
              let sensorDataEntity = objectModel.entitiesByName["SensorDataEntity"] else { return }
        
        let rawValue = SensorDataEntity.Kind.temperature.rawValue
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>()
        fetchRequest.entity = sensorDataEntity
        fetchRequest.predicate = NSPredicate(format: "sensor == $FETCH_SOURCE AND kind_ == %d", rawValue)
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        fetchRequest.fetchLimit = 1
        
        let fetchedProperty = NSFetchedPropertyDescription()
        fetchedProperty.name = "lastTemperature"
        sensorEntity.properties.append(fetchedProperty)
        fetchedProperty.fetchRequest = fetchRequest
    }
    
    static func installHumidityDataFetchedPoperty(_ objectModel: NSManagedObjectModel) {
        guard let sensorEntity = objectModel.entitiesByName["SensorEntity"],
              let sensorDataEntity = objectModel.entitiesByName["SensorDataEntity"] else { return }
        
        let rawValue = SensorDataEntity.Kind.humidity.rawValue
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>()
        fetchRequest.entity = sensorDataEntity
        fetchRequest.predicate = NSPredicate(format: "sensor == $FETCH_SOURCE AND kind_ == %d", rawValue)
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: true)]
        
        let fetchedProperty = NSFetchedPropertyDescription()
        fetchedProperty.name = "humidityData"
        sensorEntity.properties.append(fetchedProperty)
        fetchedProperty.fetchRequest = fetchRequest
    }
    
    static func installLastHumidityFetchedPoperty(_ objectModel: NSManagedObjectModel) {
        guard let sensorEntity = objectModel.entitiesByName["SensorEntity"],
              let sensorDataEntity = objectModel.entitiesByName["SensorDataEntity"] else { return }
        
        let rawValue = SensorDataEntity.Kind.humidity.rawValue
        let fetchRequest = NSFetchRequest<NSFetchRequestResult>()
        fetchRequest.entity = sensorDataEntity
        fetchRequest.predicate = NSPredicate(format: "sensor == $FETCH_SOURCE AND kind_ == %d", rawValue)
        fetchRequest.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        fetchRequest.fetchLimit = 1
        
        let fetchedProperty = NSFetchedPropertyDescription()
        fetchedProperty.name = "lastHumidity"
        sensorEntity.properties.append(fetchedProperty)
        fetchedProperty.fetchRequest = fetchRequest
    }
}

extension SensorEntity {
    var displayName: String {
        var nameString = ""
        if let name {
            nameString += name
        }
        if let room {
            nameString += " - \(room)"
        }
        return nameString
    }
    
    var roomIcon: String {
        switch(room?.lowercased() ?? "") {
        case "bedroom", "bed":                                          "bed.double.fill"
        case "living room", "living-room", "livingroom":                "sofa.fill"
        case "office", "home office", "home-office", "homeoffice":      "desktopcomputer"
        case "kitchen":                                                 "cooktop.fill"
        case "bathroom", "bath":                                        "toilet.fill"
        case "entrance", "hallway":                                     "door.left.hand.closed"
        case "outside":                                                 "sun.rain.fill"
        default: ""
        }
    }
    
    /*var detailedDescription: String {
        var detailedString = ""
        if let room {
            detailedString += room
        }
        if !timeString.isEmpty {
            detailedString += " - \(timeString)"
        }
        return detailedString
    }*/
    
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
    
    var humidityData: [SensorDataEntity] {
        self.value(forKey: "humidityData") as? [SensorDataEntity] ?? []
    }
    
    var temperatureData: [SensorDataEntity] {
        self.value(forKey: "temperatureData") as? [SensorDataEntity] ?? []
    }
    
    var lastTemperatureData: SensorDataEntity? {
        (self.value(forKey: "lastTemperature") as? [SensorDataEntity])?.first
    }
    
    var lastHumidityData: SensorDataEntity? {
        (self.value(forKey: "lastHumidity") as? [SensorDataEntity])?.first
    }
}
