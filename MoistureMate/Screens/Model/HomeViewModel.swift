//
//  HomeModel.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import Foundation
import CoreData
import OSLog

typealias HomeCreateRequest = HomeDTO

enum HomeViewModelError: Error, LocalizedError {
    case missingApiClient
    case missingContext
    
    var errorDescription: String? {
        let prefix = "HomeViewModel not set up correctly"
        let msg = switch(self) {
        case .missingApiClient: "Missing API client"
        case .missingContext:   "Missing context"
        }
        return "\(prefix): \(msg)"
    }
}

final class HomeViewModel: ObservableObject {
    //@Published var context: NSManagedObjectContext?
    private var context: NSManagedObjectContext?

    init(container: NSPersistentContainer) {
        context = container.viewContext
        /*context = container.newBackgroundContext()
        context?.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        context?.automaticallyMergesChangesFromParent = true*/
    }
    
    @Published var apiClient: APIClient?

    //private var lastSyncedHomes: Date?
    
    // MARK: - Utility
    
    private func ensureApiClient() async throws -> APIClient {
        guard let apiClient else { throw HomeViewModelError.missingApiClient }
        return apiClient
    }
    
    private func ensureContext() async throws -> NSManagedObjectContext {
        guard let context else { throw HomeViewModelError.missingContext }
        return context
    }

    // MARK: - Sync

    private func dateChanged(_ lastUpdate: Date?) -> Bool {
        guard let lastUpdate else { return true }
        
        let now = Date()
        let calendar = Calendar.current
        let lastDay = calendar.dateComponents([.year, .month, .day], from: lastUpdate)
        let nowDay = calendar.dateComponents([.year, .month, .day], from: now)

        let lastHour = calendar.component(.hour, from: lastUpdate)
        let nowHour = calendar.component(.hour, from: now)

        let dayChanged = lastDay != nowDay
        let hourChanged = lastHour != nowHour

        if dayChanged || hourChanged {
            return true
        }
        return false
    }
    
    func syncFromServer(syncing: ((Bool) -> Void)? = nil) async throws {
        let client = try await ensureApiClient()
        let context = try await ensureContext()
        
        defer {
            DispatchQueue.main.async {
                syncing?(false)
            }
        }
        
        //guard dateChanged(lastSyncedHomes) else { return }
        //lastSyncedHomes = Date()
        
        await MainActor.run {
            syncing?(true)
        }
        
        do {
            let remoteHomes = try await client.getHomes()

            // Map remote IDs into a Set for fast lookup
            let remoteIDs = Set(remoteHomes.compactMap { $0.id })

            try await context.perform {
                // Fetch all current Core Data homes
                let request: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                request.includesPropertyValues = false
                let currentHomes = try context.fetch(request)

                // Delete homes no longer on the server
                for localHome in currentHomes {
                    if let id = localHome.id, !remoteIDs.contains(id) {
                        context.delete(localHome)
                        Log.homeViewModel?.info("Deleted stale home with ID: \(id)")
                    }
                }

                // Update or insert homes from server
                for remote in remoteHomes {
                    guard let id = remote.id else { continue }

                    let matchRequest: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                    matchRequest.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                    matchRequest.includesPropertyValues = false

                    let results = try context.fetch(matchRequest)
                    if let existing = results.first {
                        existing.name = remote.name
                    } else {
                        let newHome = HomeEntity(context: context)
                        newHome.id = id
                        newHome.name = remote.name
                    }
                }

                try context.saveIfNeeded()
                Log.homeViewModel?.info("Successfully synced homes from server.")
            }
        } catch {
            Log.homeViewModel?.error("Failed to sync from server: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }

    // MARK: - Create

    @discardableResult
    func createHome(_ home: HomeCreateRequest) async throws -> HomeEntity? {
        let client = try await ensureApiClient()
        let context = try await ensureContext()
        do {
            let created = try await client.createHome(home)
            return try await context.perform {
                let newEntity = HomeEntity(context: context)
                newEntity.id = created.id!
                newEntity.name = created.name
                try context.saveIfNeeded()
                Log.homeViewModel?.info("Home '\(created.name)' created and saved to Core Data.")
                return newEntity
            }
        } catch {
            Log.homeViewModel?.error("Failed to create home: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }

    // MARK: - Delete

    func deleteHome(id: UUID) async throws {
        let client = try await ensureApiClient()
        let context = try await ensureContext()
        do {
            // First delete from CoreData.
            // That way we can remove projects that have been deleted on the server.
            try await context.perform {
                let request: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                request.includesPropertyValues = false
                let results = try context.fetch(request)
                results.forEach { context.delete($0) }
                try context.saveIfNeeded()
                Log.homeViewModel?.info("Deleted home with ID: \(id) from Core Data.")
            }
            try await client.deleteHome(id: id)
        } catch {
            Log.homeViewModel?.error("Failed to delete home: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}
