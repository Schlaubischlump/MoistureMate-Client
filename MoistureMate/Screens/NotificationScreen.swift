//
//  NotificationsScreen.swift
//  MoistureMate
//
//  Created by David Klopp on 09.08.25.
//
import SwiftUI
import Combine


struct NotificationScreen: View {
    @EnvironmentObject var notificationViewModel: NotificationViewModel
    @EnvironmentObject var sensorViewModel: SensorViewModel
    
    // If we cache those at some point move this to the notificationViewModel
    @State var notificationConfigurations: [NotificationConfigurationDetails] = []
    @State private var originalNotificationConfigurations: [UUID: NotificationConfigurationDetails] = [:]
    
    @State private var showCreateSheet = false
    @State private var isSyncing = false
    
    @State private var toast: Toast?
    @State private var expandedNotificationConfigurationID: UUID?
        
    // workaround to refresh the UI when elements are updated
    @State private var cancellables = Set<AnyCancellable>()
    @State private var refreshID = UUID()
    @State private var refreshToolbarID = UUID()
        
    var hasUnsavedChanges: Bool {
        for detail in notificationConfigurations {
            if originalNotificationConfigurations[detail.id] != detail {
                return true
            }
        }
        return false
    }
    
    var body: some View {
        ZStack {
            if (!isSyncing && notificationConfigurations.isEmpty) {
                NoDataView(
                    title: "No Notification",
                    message: "No Notifications are currently setup for your home.",
                    systemImageName: "app.badge"
                )
            } else {
                List {
                    if (isSyncing) {
                        LoadingCellView()
                    } else {
                        
                        ForEach($notificationConfigurations, id: \.id) { details in
                            // only allow a single expanded item at a time
                            let toggleBinding = Binding(
                                get: { expandedNotificationConfigurationID  == details.id },
                                set: { expanded in expandedNotificationConfigurationID  = expanded ? details.id : nil }
                            )
                            DisclosureGroup(isExpanded: toggleBinding, content: {
                                NotificationConfigurationDetailsView(
                                    sensors: $sensorViewModel.sensors,
                                    isSyncing: $isSyncing,
                                    details: details.wrappedValue,
                                    clearRowBackground: true
                                )
                                .listStyle(.plain)
                                .frame(height: 280)
                            }, label: {
                                HStack {
                                    Image(systemName: details.wrappedValue.metric.systemImage)
                                        .foregroundStyle(Color.accentColor)
                                    Text(details.wrappedValue.displayName)
                                        .font(.headline)
                                }
                                .id(refreshID)
                                .padding(.leading, disclosurePadding)
                            })
                            .contextMenu {
                                Button(role: .destructive) {
                                    if let idx = notificationConfigurations.firstIndex(where: { details.id == $0.id }) {
                                        deleteNotificationConfiguration(at: IndexSet(integer: idx))
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        
                        if toast != nil {
                            ToastView(toast: $toast)
                        }
                    }
                }
            }
        }
        .onAppear {
            Task.detached(priority: .background) {
                await load(includeSensors: true)
            }
        }
        .onChange(of: notificationConfigurations) { notificationConfigs in
            // Force a re-render when any item changes
            notificationConfigs.forEach { config in
                config.objectWillChange
                    .sink { obj in
                        refreshID = UUID()
                        refreshToolbarID = UUID()
                    }
                    .store(in: &cancellables)
            }
        }
        .toolbar {
            SaveToolbarButton {
                Task { await updateModifiedNotificationConfiguration() }
            }
            .tag(refreshToolbarID) // FIXME: Somehow setting id messes up the layout
            .disabled(isSyncing || !hasUnsavedChanges)
        }
        .adaptiveActionButtons {
            AddButton(title: "New Sensor") {
                showCreateSheet = true
            }
            .disabled(isSyncing)
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateNotificationSheet { dto in
                guard let id = dto.id else {
                    toast = Toast(style: .error, message: "Invalid server response: Missing id.")
                    return
                }
                let newConfiguration = NotificationConfigurationDetails(
                    id: id,
                    metric: dto.metric,
                    condition: dto.condition,
                    value: dto.value,
                    sensorIDs: Set(dto.sensorIDs)
                )
                notificationConfigurations.append(newConfiguration)
                originalNotificationConfigurations[id] = newConfiguration.copy()
            }
            .environmentObject(sensorViewModel)
            .environmentObject(notificationViewModel)
        }
    }
    
    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
    }
    
    func deleteNotificationConfiguration(at offsets: IndexSet) {
        let errorCollector = ErrorCollector()
        Task {
            await executeWithErrorHandling {
                // iterate in reverse order to not mess up indices
                for index in offsets.sorted(by: >) {
                    let id = notificationConfigurations[index].id
                    if notificationConfigurations[index].isValid(for: .delete) {
                        await errorCollector.perform {
                            try await notificationViewModel.deleteApnNotificationConfiguration(id: id)
                            // only remove on success
                            notificationConfigurations.remove(at: index)
                            originalNotificationConfigurations.removeValue(forKey: id)
                        }
                    }
                }
                try errorCollector.throwIfNeeded()
            }
        }
    }
    
    func updateModifiedNotificationConfiguration() async {
        await MainActor.run {
            isSyncing = true
        }
        let changedNotificationConfigurations = notificationConfigurations.filter({
            originalNotificationConfigurations[$0.id] != $0
        })
        await executeWithErrorHandling {
            let errorCollector = ErrorCollector()
            for change in changedNotificationConfigurations where change.isValid(for: .update) {
                let req = ApnConfigureNotificationUpdateRequest(
                    id: change.id,
                    metric: change.metric,
                    condition: change.condition,
                    value: change.value,
                    sensorIDs: Array(change.sensorIDs)
                )
                await errorCollector.perform {
                    try await notificationViewModel.updateApnNotificationConfiguration(req)
                }
            }
            try errorCollector.throwIfNeeded()
        }
        await MainActor.run {
            // update performed, so change original notifications to apply the update
            for change in changedNotificationConfigurations {
                originalNotificationConfigurations[change.id] = change.copy()
            }
            isSyncing = false
        }
    }

    func load(includeSensors: Bool = false) async {
        await MainActor.run {
            isSyncing = true
        }
        await executeWithErrorHandling {
            if (includeSensors) {
                try await sensorViewModel.syncFromServer(includeSensorData: false)
            }
            notificationConfigurations = try await notificationViewModel.getApnNotificationConfigurations()
                .compactMap {
                    guard let id = $0.id else { return nil }
                    // TODO: We should probably fix this in the backend by adding the homeID to a notification config
                    // Filter those notifcations, that apply to our sensors. Our current model assumes that sensor
                    // IDs are unique accross homes.
                    let configSensorIDs = Set($0.sensorIDs)
                    let intersectedIDs = configSensorIDs.intersection(sensorViewModel.sensors.compactMap(\.id))
                    guard !intersectedIDs.isEmpty else { return nil }
                    
                    return NotificationConfigurationDetails(
                        id: id,
                        metric: $0.metric,
                        condition: $0.condition,
                        value: $0.value,
                        sensorIDs: intersectedIDs)
                }
            originalNotificationConfigurations = Dictionary(
                uniqueKeysWithValues: notificationConfigurations.map({ ($0.id, $0.copy()) })
            )
        }
        await MainActor.run {
            isSyncing = false
        }
    }
}
