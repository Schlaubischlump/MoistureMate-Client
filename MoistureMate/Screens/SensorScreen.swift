//
//  SensorView.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
import SwiftUI
import CoreData

struct SensorRow: View { //}, Equatable, Identifiable {
    //var id: ObjectIdentifier { sensor.id }
    
    @ObservedObject var sensor: SensorEntity
    
    // Do not check sensor data. The lastSynced flag is enough.
    /*static func ==(lhs: SensorRow, rhs: SensorRow) -> Bool {
        lhs.sensor.id == rhs.sensor.id &&
        lhs.sensor.name == rhs.sensor.name &&
        lhs.sensor.room == rhs.sensor.room &&
        lhs.sensor.lastSynced == rhs.sensor.lastSynced &&
        lhs.sensor.data_?.count != rhs.sensor.data_?.count
    }*/

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: sensor.roomIcon)
                .frame(width: 40, height: 40)
                .padding(5)
                .background(.blue.opacity(0.1))
                .cornerRadius(15)
                .padding(.trailing, 20)
            
            VStack(alignment: .leading) {
                Spacer()
                Text(sensor.name ?? "Unnamed Sensor")
                    .font(.body)
                    .foregroundColor(.primary)
                Spacer()
                Text(sensor.room ?? "")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(sensor.timeString)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
            Spacer()
            VStack {
                Spacer()
                if let temperature = sensor.lastTemperatureData?.value {
                    Text("\(String(format: "%.1f", temperature))\(Metric.temperature.unitString)")
                        .foregroundStyle(Color.green)
                }
                Spacer()
                if let humidity = sensor.lastHumidityData?.value {
                    Text("\(String(format: "%.1f", humidity))\(Metric.humidity.unitString)")
                        .foregroundStyle(Color.blue)
                }
                Spacer()
            }
            .fontWeight(.bold)
            .font(.body)
            .foregroundColor(.primary)
        }
        .padding([.top, .bottom], 5.0)
    }
}

struct SensorScreen: View {
    @EnvironmentObject var homeViewModel: HomeViewModel
    @EnvironmentObject var sensorViewModel: SensorViewModel

    @State private var showCreateSheet = false
    @State private var isLoading = false
    
    @State private var showError: Bool = false
    @State private var toast: Toast?
    
    let sensors: FetchedResults<SensorEntity>
    
    var hasCachedData: Bool {
        !sensors.isEmpty
    }
    
    var sensorItems: some View {
        ForEach(sensors, id: \.id) { sensor in
            SensorRow(sensor: sensor)
            //.id(sensor.id)
            .contextMenu {
                Button {
                    copyToPasteboard(sensor.id!.uuidString)
                } label: {
                    Label("Copy ID", systemImage: "document.on.clipboard")
                }
                Button(role: .destructive) {
                    if let idx = sensors.firstIndex(where: { sensor == $0 }) {
                        deleteSensors(at: IndexSet(integer: idx))
                    }
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            .padding([.top, .bottom], 5.0)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if !hasCachedData && !isLoading && !showError {
                NoDataView(
                    title: "No Sensors",
                    message: "No sensors are currently setup for your home.",
                    systemImageName: "sensor"
                )
            } else {
                List {
                    Section {
                        if showError {
                            ToastView(toast: $toast)
                                .listRowBackground(Color.clear)
                        }
                    }
                    
                    Section {
                        if !hasCachedData && isLoading {
                            LoadingCellView(title: "Loading sensors...")
                        } else {
                            sensorItems
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .task(id: sensors.count, priority: .background) {
            await syncSensors()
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
        }
        .adaptiveActionButtons {
            #if targetEnvironment(macCatalyst)
            RefreshButton(title: "Reload sensors") {
                Task {
                    await syncSensors()
                }
            }
            .disabled(isLoading)
            #endif
            AddButton(title: "New Sensor") {
                showCreateSheet = true
            }
            .disabled(isLoading)
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateSensorSheet()
                .environmentObject(sensorViewModel)
        }
        //.discardableToast($toast)
        .refreshable {
            await syncSensors()
        }
    }

    // MARK: - Actions

    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(error: error)
        }
    }
    
    func syncSensors() async {
        await executeWithErrorHandling {
            try await sensorViewModel.syncFromServer(includeSensorData: true) { syncing in
                isLoading = syncing
            }
        }
    }

    func deleteSensors(at offsets: IndexSet) {
        let errorCollector = ErrorCollector()
        Task {
            await executeWithErrorHandling {
                for index in offsets {
                    if let id = sensors[index].id {
                        await errorCollector.perform {
                            try await sensorViewModel.deleteSensor(id: id)
                        }
                    }
                }
                try errorCollector.throwIfNeeded()
            }
        }
    }
}
