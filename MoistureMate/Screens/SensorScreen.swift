//
//  SensorView.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
import SwiftUI

struct SensorRow: View, Equatable, Identifiable {
    var id: ObjectIdentifier { sensor.id }
    
    let sensor: SensorEntity
    
    // Do not check sensor data. The lastSynced flag is enough.
    static func ==(lhs: SensorRow, rhs: SensorRow) -> Bool {
        lhs.sensor.id == rhs.sensor.id &&
        lhs.sensor.name == rhs.sensor.name &&
        lhs.sensor.room == rhs.sensor.room &&
        lhs.sensor.lastSynced == rhs.sensor.lastSynced
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: sensor.roomIcon)
                .padding()
                .background(.blue.opacity(0.1))
                .cornerRadius(15)
            
            VStack(alignment: .leading) {
                Spacer()
                Text(sensor.name ?? "Unnamed Sensor")
                    .font(.body)
                    .foregroundColor(.primary)
                Spacer()
                Text(sensor.detailedDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
            Spacer()
            VStack {
                Spacer()
                if let temperature = sensor.lastTemperature {
                    Text("\(String(format: "%.0f", temperature))\(Metric.temperature.unitString)")
                        .foregroundStyle(Color.green)
                }
                Spacer()
                if let humidity = sensor.lastHumidity {
                    Text("\(String(format: "%.0f", humidity))\(Metric.humidity.unitString)")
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
    @State private var isSyncing = false
    
    @State private var toast: Toast?
    
    /*@FetchRequest var sensors: FetchedResults<SensorEntity>

    init() {
        guard let homeID = UserDefaults.standard.homeID else {
            fatalError("Nope")
        }
        _sensors = FetchRequest(
            entity: SensorEntity.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \SensorEntity.name, ascending: true)],
            predicate: NSPredicate(format: "home.id == %@", homeID as CVarArg)
        )
    }*/
    
    var hasCachedData: Bool {
        !sensorViewModel.sensors.isEmpty
    }
    
    var sensorItems: some View {
        ForEach(sensorViewModel.sensors, id: \.id) { sensor in
            SensorRow(sensor: sensor)
            .id(sensor.id)
            .contextMenu {
                Button(role: .destructive) {
                    if let idx = sensorViewModel.sensors.firstIndex(where: { sensor == $0 }) {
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
            if (!isSyncing && !hasCachedData) {
                NoDataView(
                    title: "No Sensors",
                    message: "No sensors are currently setup for your home.",
                    systemImageName: "sensor"
                )
            } else {
                List {
                    if isSyncing && !hasCachedData {
                        LoadingCellView(title: "Loading sensors...")
                    } else {
                        sensorItems
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .onAppear {
            Task.detached(priority: .background) {
                await syncSensors()
            }
        }
        .adaptiveActionButtons {
            #if targetEnvironment(macCatalyst)
            RefreshButton(title: "Reload sensors") {
                Task {
                    await syncSensors()
                }
            }
            .disabled(isSyncing)
            #endif
            AddButton(title: "New Sensor") {
                showCreateSheet = true
            }
            .disabled(isSyncing)
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateSensorSheet()
                .environmentObject(sensorViewModel)
        }
        .discardableToast($toast)
        .refreshable {
            await syncSensors()
        }
    }

    // MARK: - Actions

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

    func deleteSensors(at offsets: IndexSet) {
        let errorCollector = ErrorCollector()
        Task {
            await executeWithErrorHandling {
                for index in offsets {
                    if let id = sensorViewModel.sensors[index].id {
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
