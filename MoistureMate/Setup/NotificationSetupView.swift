//
//  ServerSetupView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI
import OSLog

struct NotificationSetupView: View {
    var onFinish: (() -> Void)?

    @EnvironmentObject var sensorViewModel: SensorViewModel
    @EnvironmentObject var notificationViewModel: NotificationViewModel
    
    @StateObject private var notificationDetails: NotificationConfigurationDetails = .placeholder
    
    @State private var isSyncing: Bool = true
    @State private var isCreating: Bool = false
    
    @State private var toast: Toast? = nil

    var selectedSensorIDs: Set<UUID> {
        $notificationDetails.sensorIDs.wrappedValue
    }
    
    var currentValue: Double {
        $notificationDetails.value.wrappedValue
    }
    
    var selectedMetric: Metric {
        $notificationDetails.metric.wrappedValue
    }
    
    var selectedCondition: Condition {
        $notificationDetails.condition.wrappedValue
    }
        
    var canSubmit: Bool {
        sensorViewModel.homeID != nil &&
        !isCreating &&
        !isSyncing &&
        notificationDetails.isValid(for: .create)
    }
    
    var body: some View {
        VStack {
            HStack {
                Text("Set up your first notification")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding([.leading, .trailing])
                Spacer()
            }
            
            NotificationConfigurationDetailsView(
                sensors: $sensorViewModel.sensors,
                isSyncing: $isSyncing,
                details: notificationDetails,
            )
            .foregroundStyle(.primary)
            //.padding()
        
            
            if toast != nil {
                ToastView(toast: $toast)
            }
            
            Spacer()
            
            NextButton(title: "Done", isDisabled: !canSubmit, isLoading: isCreating) {
                Task { await createNotification() }
            }.padding()
        }
        .onAppear {
            Task.detached(priority: .background) {
                // we can not create a notification configuration without APN permission
                let hasPermission = await askForPushNotificationPermission()
                guard hasPermission else {
                    await MainActor.run {
                        onFinish?()
                    }
                    return
                }
                                
                await syncSensors()
                
                await MainActor.run {
                    // select all sensors as default
                    if (selectedSensorIDs.isEmpty) {
                        notificationDetails.sensorIDs = Set(sensorViewModel.sensors.compactMap(\.id))
                    }
                }
            }
        }
        .navigationTitle("Set Up Notification")
        .background(Color(.systemGroupedBackground))
        .scrollBounceBehavior(.basedOnSize)
    }
    
    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
    }
    
    func syncSensors() async {
        await MainActor.run {
            isSyncing = true
        }
        await executeWithErrorHandling {
            try await sensorViewModel.syncFromServer(includeSensorData: false)
        }
        
        await MainActor.run {
            isSyncing = false
        }
    }
    
    func askForPushNotificationPermission() async -> Bool {
        // we don't have a token... reset the APN permission
        let uiApp = UIApplication.shared
        if notificationViewModel.token == nil {
            await MainActor.run {
                uiApp.unregisterForRemoteNotifications()
            }
        }
        // check if we already registered for APN
        guard !uiApp.isRegisteredForRemoteNotifications else { return true }
        
        // register for APN
        let center = UNUserNotificationCenter.current()
        let allowed = try? await center.requestAuthorization(options: [.alert, .badge, .sound])
        await MainActor.run {
            uiApp.registerForRemoteNotifications()
        }
        return allowed ?? false
    }
    
    func createNotification() async {
        guard canSubmit else { return }
        
        isCreating = true
        do {
            let req = ApnConfigureNotificationCreateRequest(
                metric: selectedMetric,
                condition: selectedCondition,
                value: currentValue,
                sensorIDs: Array(selectedSensorIDs),
            )
            try await notificationViewModel.createApnNotificationConfiguration(req)
            await MainActor.run {
                onFinish?()
            }
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
        isCreating = false
    }
}
