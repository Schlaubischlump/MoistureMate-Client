//
//  ContenView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI
import OSLog
import CoreData

enum TabItem: Int, CaseIterable {
    case dashboard
    case sensors
    case notifications
    case settings
    
    var title: String {
        switch(self) {
        case .dashboard:        "Dashboard"
        case .sensors:          "Sensors"
        case .notifications:    "Notifications"
        case .settings:         "Settings"
        }
    }
    
    var systemImage: String {
        switch(self) {
        case .dashboard:        "chart.bar.fill"
        case .sensors:          "sensor"
        case .notifications:    "app.badge"
        case .settings:         "gear"
        }
    }
    
    func view(homes: FetchedResults<HomeEntity>, sensors: FetchedResults<SensorEntity>) -> AnyView {
        switch(self) {
        case .dashboard:        AnyView(DashboardScreen(sensors: sensors))
        case .sensors:          AnyView(SensorScreen(sensors: sensors))
        case .notifications:    AnyView(NotificationScreen(sensors: sensors))
        case .settings:         AnyView(SettingsScreen(homes: homes))
        }
    }
}

struct MainScreen: View {
    @AppStorage(UserDefaults.Keys.serverURL, store: AppGroup.main.userDefaults)      private var serverURL: URL?
    @AppStorage(UserDefaults.Keys.selectedHomeID, store: AppGroup.main.userDefaults) private var homeID: UUID?
    @AppStorage(UserDefaults.Keys.deviceToken, store: AppGroup.main.userDefaults)    private var token: String?
    @AppStorage(UserDefaults.Keys.setupCompleted, store: AppGroup.main.userDefaults) private var setupCompleted: Bool?
    @SecureStorage(SecureStorageManager.Keys.base64LoginToken) private var basic64LoginToken: String?
    
    var needsSetup: Binding<Bool> {
        Binding(
            get: { !(setupCompleted ?? false) || (homeID == nil) || (serverURL == nil) },
            set: { _ in }
        )
    }
    
    @AppStorage(UserDefaults.Keys.selectedTab) private var selectedTab: TabItem = .dashboard
    
    @StateObject private var apiService = APIService()
    @Environment(\.managedObjectContext) private var context
    
    @StateObject private var homeViewModel: HomeViewModel
    @StateObject private var sensorViewModel: SensorViewModel
    @StateObject private var notificationViewModel: NotificationViewModel = NotificationViewModel()

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \HomeEntity.name, ascending: true)],
        predicate: NSPredicate(value: false),
        animation: .none,
    ) private var homes: FetchedResults<HomeEntity>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \SensorEntity.name, ascending: true)],
        predicate: NSPredicate(value: false),
        animation: .none
    ) private var sensors: FetchedResults<SensorEntity>
    
    init(container: NSPersistentContainer) {
        _homeViewModel = StateObject(wrappedValue: HomeViewModel(container: container))
        _sensorViewModel = StateObject(wrappedValue: SensorViewModel(container: container))
    }
    
    func updateHomeFetchRequest(serverURL: URL?) {
        homes.nsPredicate = NSPredicate(value: serverURL != nil)
    }
    
    func updateSensorFetchRequest(homeID: UUID?) {
        if let homeID {
            sensors.nsPredicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
        } else {
            sensors.nsPredicate = NSPredicate(value: false)
        }
    }

    
    func newTab<Content: View>(_ tabItem: TabItem, @ViewBuilder content: () -> Content) -> some View {
        content()
            .tabItem {
                Label(tabItem.title, systemImage: tabItem.systemImage)
            }
            .tag(tabItem)
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(TabItem.allCases, id: \.rawValue) { tab in
                newTab(tab) {
                    NavigationStack {
                        tab.view(homes: homes, sensors: sensors)
                            .navigationTitle(tab.title)
                            .environmentObject(homeViewModel)
                            .environmentObject(sensorViewModel)
                            .environmentObject(notificationViewModel)
                    }
                }
            }
        }
        .sidebarAdaptableTabViewStyle()
        .onAppear {
            // trigger initial load on app start
            apiService.serverURL = serverURL
            apiService.basic64LoginToken = basic64LoginToken
            updateHomeFetchRequest(serverURL: serverURL)
            
            sensorViewModel.homeID = homeID
            notificationViewModel.token = token
        }
        .adaptivePresentation(isPresented: needsSetup) {
            SetupScreen(serverURL: $serverURL, base64LoginToken: $basic64LoginToken, homeID: $homeID, homes: homes, sensors: sensors) {
                setupCompleted = true
            }
            .interactiveDismissDisabled()
            .environmentObject(homeViewModel)
            .environmentObject(sensorViewModel)
            .environmentObject(notificationViewModel)
        }
        .onChange(of: serverURL) { newURL in
            apiService.serverURL = newURL
            apiService.basic64LoginToken = basic64LoginToken
            updateHomeFetchRequest(serverURL: newURL)
        }
        .onChange(of: basic64LoginToken) { newToken in
            apiService.serverURL = serverURL
            apiService.basic64LoginToken = newToken
        }
        .onChange(of: sensorViewModel.homeID) { newHomeID in
            homeID = newHomeID
            updateSensorFetchRequest(homeID: newHomeID)
        }
        .onChange(of: homeID) { newHomeID in
            sensorViewModel.apiClient = apiService.client
            //sensorViewModel.context = context
            sensorViewModel.homeID = newHomeID
            updateSensorFetchRequest(homeID: newHomeID)
        }
        .onChange(of: token) { newToken in
            notificationViewModel.token = newToken
        }
        .onChange(of: apiService.client) { newClient in
            sensorViewModel.apiClient = newClient
            //sensorViewModel.context = context
            sensorViewModel.homeID = homeID
            homeViewModel.apiClient = newClient
            //homeViewModel.context = context
            notificationViewModel.apiClient = newClient
        }
        .onChange(of: context) { newContext in
            sensorViewModel.apiClient = apiService.client
            //sensorViewModel.context = newContext
            sensorViewModel.homeID = homeID
            homeViewModel.apiClient = apiService.client
            //homeViewModel.context = newContext
        }
    }
}

