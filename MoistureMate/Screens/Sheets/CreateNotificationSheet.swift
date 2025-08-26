//
//  CreateSensorSheet.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
//
//  CreateSensorSheet.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//

import SwiftUI

struct CreateNotificationSheet: View {
    let sensors: FetchedResults<SensorEntity>
    var onSuccess: ((ApnConfigureNotificationDTO) -> Void)?
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var sensorViewModel: SensorViewModel
    @EnvironmentObject var notificationViewModel: NotificationViewModel

    @StateObject private var notificationDetails: NotificationConfigurationDetails = .placeholder
        
    @State private var isSyncing: Bool = true
    @State private var isCreating: Bool = false
    @State private var sensorsExpanded: Bool = false
    
    @State private var toast: Toast? = nil
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    
    var isCompact: Bool {
        horizontalSizeClass == .compact
    }
    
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
        NavigationView {
            NotificationConfigurationDetailsView(
                sensors: sensors,
                isLoading: $isSyncing,
                details: notificationDetails,
                sensorsExpanded: $sensorsExpanded
            )
            .listStyle(.insetGrouped)
            .foregroundStyle(.primary)
            .task(priority: .background) {
                await syncSensors()
                
                await MainActor.run {
                    if (selectedSensorIDs.isEmpty) {
                        notificationDetails.sensorIDs = Set(sensors.compactMap(\.id))
                    }
                }
            }
            .navigationTitle("New Notification")
            .navigationBarTitleDisplayMode(isCompact ? .large : .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CancelToolbarButton {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    CreateToolbarButton {
                        Task {
                            await createNotificationConfiguration()
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
    
    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(error: error)
        }
    }
    
    func syncSensors() async {
        await executeWithErrorHandling {
            try await sensorViewModel.syncFromServer(includeSensorData: false) { syncing in
                isSyncing = syncing
            }
        }
    }

    private func createNotificationConfiguration() async {
        isCreating = true
        do {
            let req = ApnConfigureNotificationCreateRequest(
                metric: selectedMetric,
                condition: selectedCondition,
                value: currentValue,
                sensorIDs: Array(selectedSensorIDs)
            )
            let dto = try await notificationViewModel.createApnNotificationConfiguration(req)
            onSuccess?(dto)
            dismiss()
        } catch {
            toast = Toast(error: error)
        }
        isCreating = false
    }
}
