//
//  ContenView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI
import OSLog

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
        case .dashboard:        "gauge.open.with.lines.needle.33percent"
        case .sensors:          "sensor"
        case .notifications:    "app.badge"
        case .settings:         "gear"
        }
    }
    
    var view: AnyView {
        switch(self) {
        case .dashboard:        AnyView(DashboardScreen())
        case .sensors:          AnyView(SensorScreen())
        case .notifications:    AnyView(NotificationScreen())
        case .settings:         AnyView(SettingsScreen())
        }
    }
}

struct MainScreen: View {
    @AppStorage(UserDefaults.Keys.serverURL)      private var serverURL: URL?
    @AppStorage(UserDefaults.Keys.selectedHomeID) private var homeID: UUID?
    @AppStorage(UserDefaults.Keys.deviceToken)    private var token: String?
    @AppStorage(UserDefaults.Keys.setupCompleted) private var setupCompleted: Bool?
    
    var needsSetup: Binding<Bool> {
        Binding(
            get: { !(setupCompleted ?? false) || (homeID == nil) || (serverURL == nil) },
            set: { _ in }
        )
    }
    
    @AppStorage(UserDefaults.Keys.selectedTab) private var selectedTab: TabItem = .dashboard
    
    @StateObject private var apiService = APIService()
    @Environment(\.managedObjectContext) private var context
    
    @StateObject private var homeViewModel: HomeViewModel = HomeViewModel()
    @StateObject private var sensorViewModel: SensorViewModel = SensorViewModel()
    @StateObject private var notificationViewModel: NotificationViewModel = NotificationViewModel()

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
                        tab.view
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
            sensorViewModel.homeID = homeID
            notificationViewModel.token = token
        }
        .adaptivePresentation(isPresented: needsSetup) {
            SetupScreen(serverURL: $serverURL, homeID: $homeID) {
                setupCompleted = true
            }
            .interactiveDismissDisabled()
            .environmentObject(homeViewModel)
            .environmentObject(sensorViewModel)
            .environmentObject(notificationViewModel)
        }
        .onChange(of: serverURL) { newURL in
            apiService.serverURL = newURL
        }
        .onChange(of: sensorViewModel.homeID) { newHome in
            homeID = newHome
        }
        .onChange(of: homeID) { newHomeID in
            sensorViewModel.apiClient = apiService.client
            sensorViewModel.context = context
            sensorViewModel.homeID = newHomeID
        }
        .onChange(of: token) { newToken in
            notificationViewModel.token = newToken
        }
        .onChange(of: apiService.client) { newClient in
            sensorViewModel.apiClient = newClient
            sensorViewModel.context = context
            sensorViewModel.homeID = homeID
            homeViewModel.apiClient = newClient
            homeViewModel.context = context
            notificationViewModel.apiClient = newClient
        }
        .onChange(of: context) { newContext in
            sensorViewModel.apiClient = apiService.client
            sensorViewModel.context = newContext
            sensorViewModel.homeID = homeID
            homeViewModel.apiClient = apiService.client
            homeViewModel.context = newContext
        }
    }
}

