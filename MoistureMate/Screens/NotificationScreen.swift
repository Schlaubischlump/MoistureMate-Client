//
//  NotificationsScreen.swift
//  MoistureMate
//
//  Created by David Klopp on 09.08.25.
//
import SwiftUI
import Combine

fileprivate struct HeightPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct NotificationScreen: View {
    @EnvironmentObject var notificationViewModel: NotificationViewModel
    @EnvironmentObject var sensorViewModel: SensorViewModel
    
    // If we cache those at some point move this to the notificationViewModel
    @State var notificationConfigurations: [NotificationConfigurationDetails] = []
    @State private var originalNotificationConfigurations: [UUID: NotificationConfigurationDetails] = [:]
    
    @State private var showCreateSheet = false
    @State private var isLoading = true
    
    @State private var showError: Bool = false
    @State private var toast: Toast?
    
    @State private var expandedNotificationConfigurationID: UUID?
    @State private var notificationConfigurationExpandsSensors: [UUID: Bool] = [:]
    private func sensorsExpandedBinding(for id: UUID) -> Binding<Bool> {
        Binding(
            get: { notificationConfigurationExpandsSensors[id] ?? false },
            set: { newValue in notificationConfigurationExpandsSensors[id] = newValue }
        )
    }
    private func height(for id: UUID) -> CGFloat {
        let isExpanded = notificationConfigurationExpandsSensors[id, default: false]
        let topPad = NotificationConfigurationDetailsView.defaultEdgeInset.top
        let botPad = NotificationConfigurationDetailsView.defaultEdgeInset.bottom
        let rowHeight = NotificationConfigurationDetailsView.defaultRowHeight
        let rowHeightWithPadding = rowHeight + topPad + botPad
        let indentTopPad = NotificationConfigurationDetailsView.defaultIndentEdgeInset.top
        let indentBotPad = NotificationConfigurationDetailsView.defaultIndentEdgeInset.bottom
        let indentRowHeight = NotificationConfigurationDetailsView.defaultIndentRowHeight
        let additionalHeight = isExpanded ? Double(sensors.count) * (indentRowHeight +  indentBotPad + indentTopPad) : 0.0
        return rowHeightWithPadding * 4 + additionalHeight
    }
    
    // workaround to refresh the UI when elements are updated
    @State private var cancellables = Set<AnyCancellable>()
    @State private var refreshID = UUID()
    @State private var refreshToolbarID = UUID()
        
    let sensors: FetchedResults<SensorEntity>
    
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
            if (!isLoading && notificationConfigurations.isEmpty && !showError) {
                NoDataView(
                    title: "No Notifications",
                    message: "No Notifications are currently setup for your home.",
                    systemImageName: "app.badge"
                )
            } else {
                ScrollView {
                    VStack {
                        if showError {
                            ToastView(toast: $toast)
                                .padding()
                                .padding(.horizontal)
                        }
                        
                        if (isLoading) {
                            LoadingCellView()
                                .padding()
                        } else {
                            ForEach($notificationConfigurations, id: \.id) { details in
                                // only allow a single expanded item at a time
                                let toggleBinding = Binding(
                                    get: { expandedNotificationConfigurationID  == details.id },
                                    set: { expanded in expandedNotificationConfigurationID  = expanded ? details.id : nil }
                                )
                                DisclosureGroup(isExpanded: toggleBinding, content: {
                                    NotificationConfigurationDetailsView(
                                        sensors: sensors,
                                        isLoading: $isLoading,
                                        details: details.wrappedValue,
                                        clearRowBackground: true,
                                        sensorsExpanded: sensorsExpandedBinding(for: details.id)
                                    )
                                    .padding()
                                    .listStyle(.plain)
                                    .frame(height: height(for: details.id))
                                    .transaction { $0.animation = .snappy(duration: 0.25, extraBounce: 0.0) }
                                    .listRowSeparator(expandedNotificationConfigurationID != details.id ? .visible : .hidden)
                                }, label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: details.wrappedValue.metric.systemImage)
                                            .frame(width: 40, height: 40)
                                            .padding(5)
                                            .background(.blue.opacity(0.1))
                                            .cornerRadius(15)
                                            .padding(.trailing, 20)
                                        Text(details.wrappedValue.displayName)
                                            .font(.headline)
                                    }
                                    .id(refreshID)
                                    .padding(.leading, disclosurePadding)
                                })
                                .foregroundStyle(.primary)
                                .padding(10)
                                .background(Color(.secondarySystemGroupedBackground))
                                .cornerRadius(12)
                                .padding(.horizontal)
                                .contextMenu {
                                    if expandedNotificationConfigurationID != details.id {
                                        Button(role: .destructive) {
                                            if let idx = notificationConfigurations.firstIndex(where: { details.id == $0.id }) {
                                                deleteNotificationConfiguration(at: IndexSet(integer: idx))
                                            }
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .background(Color(.systemGroupedBackground))
            }
        }
        .task(id: notificationConfigurations, priority: .background) {
            await load(includeSensors: true)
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
        .onChange(of: toast) { newToast in
            if (newToast == nil) {
                showError = false
            }
        }
        .toolbar {
            if (toast != nil) {
                ToolbarItem(placement: .topBarLeading) {
                    OfflineToolbarButton {
                        showError = true
                    }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                SaveToolbarButton {
                    Task { await updateModifiedNotificationConfiguration() }
                }
                .id(refreshToolbarID)
                .disabled(isLoading || !hasUnsavedChanges)
            }
        }
        .adaptiveActionButtons {
            AddButton(title: "New Sensor") {
                showCreateSheet = true
            }
            .disabled(isLoading)
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateNotificationSheet(sensors: sensors) { dto in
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
        .refreshable {
            await load(includeSensors: true)
        }
    }
    
    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(error: error)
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
            isLoading = true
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
            isLoading = false
        }
    }

    func load(includeSensors: Bool = false) async {
        await MainActor.run {
            isLoading = true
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
                    let intersectedIDs = configSensorIDs.intersection(sensors.compactMap(\.id))
                    guard !intersectedIDs.isEmpty else { return nil }
                    
                    return NotificationConfigurationDetails(
                        id: id,
                        metric: $0.metric,
                        condition: $0.condition,
                        value: $0.value,
                        sensorIDs: intersectedIDs
                    )
                }
            originalNotificationConfigurations = Dictionary(
                uniqueKeysWithValues: notificationConfigurations.map({ ($0.id, $0.copy()) })
            )
        }
        await MainActor.run {
            isLoading = false
        }
    }
}
