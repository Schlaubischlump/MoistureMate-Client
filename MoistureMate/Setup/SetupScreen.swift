//
//  SetupScreen.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

struct SetupScreen: View {
    @Binding var serverURL: URL?
    @Binding var base64LoginToken: String?
    @Binding var homeID: UUID?
    let homes: FetchedResults<HomeEntity>
    let sensors: FetchedResults<SensorEntity>
    var onSetupComplete: (() -> Void)?
    
    @EnvironmentObject private var homeViewModel: HomeViewModel
    @EnvironmentObject private var sensorViewModel: SensorViewModel
    @EnvironmentObject private var notificationViewModel: NotificationViewModel
    
    @Environment(\.isPresentedInSheet) private var isPresentedInSheet
    
    enum SetupRoute: Hashable {
        case serverURL
        case home
        case notification
    }
    
    @State private var setupPath: [SetupRoute] = []
    
    func pushNextScreen(animated: Bool = true) {
        guard let last = self.setupPath.last else {
            self.setupPath = [.serverURL]
            return
        }
        
        func goTo(next: SetupRoute) {
            guard last != next else { return }
            if (animated) {
                withAnimation { self.setupPath.append(next) }
            } else {
                self.setupPath.append(next)
            }
        }

        switch(last) {
        case .serverURL:    goTo(next: .home)
        case .home:         goTo(next: .notification)
        case .notification: onSetupComplete?()
        }
    }
    
    var body: some View {
        NavigationStack(path: $setupPath) {
            EmptyView()
                .navigationDestination(for: SetupRoute.self) { route in
                    switch route {
                    case .serverURL:
                        ServerSetupView(serverURL: $serverURL, base64LoginToken: $base64LoginToken) {
                            pushNextScreen()
                        }
                        .navigationBarBackButtonHidden(true)
                        .navigationBarTitleDisplayMode(isPresentedInSheet ? .inline : .large)
                    case .home:
                        HomeSetupView(homeID: $homeID, homes: homes) {
                            pushNextScreen()
                        }
                        .environmentObject(homeViewModel)
                        .navigationBarBackButtonHidden(false)
                        .navigationBarTitleDisplayMode(isPresentedInSheet ? .inline : .large)
                    case .notification:
                        NotificationSetupView(sensors: sensors) {
                            pushNextScreen()
                        }
                        .environmentObject(sensorViewModel)
                        .environmentObject(notificationViewModel)
                        .navigationBarBackButtonHidden(false)
                        .navigationBarTitleDisplayMode(isPresentedInSheet ? .inline : .large)
                        .toolbar {
                            ToolbarItem(placement: .navigation) {
                                SkipToolbarButton {
                                    pushNextScreen()
                                }
                            }
                        }
                    }
                }
                .onAppear {
                    if serverURL == nil {
                        // We don't have a configured URL
                        setupPath = [.serverURL]
                    } else {
                        setupPath = [.serverURL, .home]
                    }
                    if homeID != nil {
                        setupPath = [.serverURL, .home, .notification]
                    }
                }
        }
    }
}
