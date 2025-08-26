//
//  NS.swift
//  MoistureMate
//
//  Created by David Klopp on 11.08.25.
//
import CoreData

extension NSManagedObjectContext {
    func saveIfNeeded() throws {
        if hasChanges {
            try save()
        }
    }
}
