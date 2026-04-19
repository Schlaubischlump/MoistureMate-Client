//
//  NSPersistentContainer + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 27.08.25.
//
import Foundation
import CoreData

extension NSPersistentContainer {
    static func loadContainer() -> NSPersistentContainer {
        guard let modelURL = Bundle.main.url(forResource: "MoistureMate", withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: modelURL) else {
            fatalError("Failed to load model")
        }
        
        SensorEntity.installFetchedProperties(model)
        
        let persistentContainer = NSPersistentContainer(name: "MoistureMate", managedObjectModel: model)
        
        let storeURL = AppGroup.main.containerURL.appendingPathComponent("MoistureMate.sqlite")
        let storeDescription = NSPersistentStoreDescription(url: storeURL)
        persistentContainer.persistentStoreDescriptions = [storeDescription]
        
        persistentContainer.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load Core Data: \(error)")
            }
        }
        //persistentContainer.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        return persistentContainer
    }
}
