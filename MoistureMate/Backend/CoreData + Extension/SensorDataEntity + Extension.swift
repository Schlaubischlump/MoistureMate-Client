//
//  Reading + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 24.06.25.
//

import CoreData

extension SensorDataEntity {
    enum Kind: Int16, RawRepresentable, Identifiable {
        var id: Int16 { rawValue }
    
        static var cases: [Kind] {
            return [.temperature, .humidity]
        }
        
        case unknown = -1
        case temperature = 0
        case humidity = 1
        
        init(rawString: String) {
            switch (rawString) {
            case "temperature": self = .temperature
            case "humidity": self = .humidity
            default: self = .unknown
            }
        }
        
        var label: String {
            switch(self) {
            case .temperature: "Temperature"
            case .humidity: "Humidity"
            default: "Unknown"
            }
        }
        
        var systemImage: String {
            switch(self) {
            case .temperature: return "thermometer.medium"
            case .humidity: return "humidity.fill"
            default: return ""
            }
        }
    }
    
    /*static func findReadings(
        context: NSManagedObjectContext,
        between startDate: Date,
        and endDate: Date? = nil
    ) throws -> [SensorDataEntity] {
        let request: NSFetchRequest<SensorDataEntity> = SensorDataEntity.fetchRequest()
        
        if let endDate = endDate {
            request.predicate = NSPredicate(format: "timestamp >= %@ AND timestamp <= %@", startDate as NSDate, endDate as NSDate)
        } else {
            request.predicate = NSPredicate(format: "timestamp >= %@", startDate as NSDate)
        }
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \SensorDataEntity.timestamp, ascending: true)
        ]
        return try context.fetch(request)
    }*/
    
    var kind: Kind {
        get { Kind(rawValue: kind_) ?? .unknown }
        set { kind_ = newValue.rawValue }
    }
    
    convenience init(
        context: NSManagedObjectContext,
        sensor: SensorEntity,
        kind: Kind,
        value: Double,
        timestamp: Date? = nil
    ) {
        self.init(context: context)
        self.id = UUID()
        self.timestamp = timestamp ?? Date()
        self.kind_ = kind.rawValue
        self.value = value
        self.sensor = sensor
    }
}
