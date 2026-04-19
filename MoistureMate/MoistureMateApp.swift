//
//  MoistureMateApp.swift
//  MoistureMate
//
//  Created by David Klopp on 23.06.25.
//

import SwiftUI
import CoreData

struct TitlebarConfiguration: UIViewRepresentable {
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
    
    let persistentContainer: NSPersistentContainer
    
    init() {
        // Comment in to enable logging
        //Log.enable(.api)
        //Log.enable(.apn)
        //Log.enable(.homeViewModel)
        //Log.enable(.sensorViewModel)
        //Log.enable(.secureStorage)
        
        persistentContainer = NSPersistentContainer.loadContainer()
        
        // You can use this to reset the setup process
        //AppGroup.main.userDefaults.removeObject(forKey: UserDefaults.Keys.setupCompleted)
        //AppGroup.main.userDefaults.removeObject(forKey: UserDefaults.Keys.serverURL)
        //AppGroup.main.userDefaults.removeObject(forKey: UserDefaults.Keys.selectedHomeID)
    }
    
    var body: some Scene {
        WindowGroup {
            MainScreen(container: persistentContainer)
                .environment(\.managedObjectContext, persistentContainer.viewContext)
                .background(TitlebarConfiguration())
        }

    }
}
