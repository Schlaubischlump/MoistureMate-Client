//
//  MoistureMateApp.swift
//  MoistureMate
//
//  Created by David Klopp on 23.06.25.
//

import SwiftUI
import CoreData

struct TilebarConfiguration: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        DispatchQueue.main.async {
            if let windowScene = view.window?.windowScene {
                #if targetEnvironment(macCatalyst)
                windowScene.titlebar?.titleVisibility = .hidden
                windowScene.titlebar?.toolbar?.isVisible = false
                windowScene.titlebar?.toolbarStyle = .unifiedCompact
                #endif
            }
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}


@main
struct MoistureMateApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    let persistentContainer = NSPersistentContainer(name: "MoistureMate")

    init() {
        /*Log.enable(.api)
        Log.enable(.apn)
        Log.enable(.homeViewModel)
        Log.enable(.sensorViewModel)*/
        
        persistentContainer.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load Core Data: \(error)")
            }
        }
        persistentContainer.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        persistentContainer.viewContext.automaticallyMergesChangesFromParent = true

        //UserDefaults.standard.removeObject(forKey: "setupCompleted")
        //UserDefaults.standard.removeObject(forKey: "serverURL")
        //UserDefaults.standard.removeObject(forKey: "homeID")
    }
    
    var body: some Scene {
        WindowGroup {
            MainScreen()
                .environment(\.managedObjectContext, persistentContainer.viewContext)
                .background(TilebarConfiguration())
        }

    }
}
