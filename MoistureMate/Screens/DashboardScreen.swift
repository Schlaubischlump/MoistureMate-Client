//
//  SensorView.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
import SwiftUI
import Charts


extension SensorDataEntity.Kind: PickerItem {
    
}

private struct AggregatedSensorData: Identifiable {
    let id = UUID()
    let timestamp: Date
    let value: Double
    let sensorID: UUID
    let sensorName: String
}


struct DashboardScreen: View {
    @EnvironmentObject var sensorViewModel: SensorViewModel

    @State private var selectedKind: SensorDataEntity.Kind = .temperature
    @State private var selectedSensorIDs: Set<UUID> = []

    @State private var isSyncing = false
    @State private var toast: Toast?
    
    private let maxDataPoints = 365*5
    
    private var xAxisFormat: Date.FormatStyle {
        guard let first = aggregatedData.first?.timestamp,
              let last = aggregatedData.last?.timestamp else {
            return .dateTime
        }

        let span = last.timeIntervalSince(first)

        if span < 86400 { // < 1 day
            return .dateTime.hour().minute()
        } else if span < 31 * 86400 { // < ~1 month
            return .dateTime.day().month()
        } else if span < 366 * 86400 { // < ~1 year
            return .dateTime.month().year()
        } else {
            return .dateTime.year()
        }
    }
    
    private var minYValue: Double {
        aggregatedData.map(\.value).min() ?? 0
    }

    private var maxYValue: Double {
        aggregatedData.map(\.value).max() ?? 1
    }
    
    var latestBarChar: some View {
        Chart {
            ForEach(latestValues) { entry in
                BarMark(
                    x: .value("Sensor", entry.sensorName),
                    y: .value("Value", entry.value)
                )
                .annotation(position: .top) {
                    Text(String(format: "%.0f", entry.value))
                        .font(.caption)
                        .foregroundColor(.primary)
                }
                .foregroundStyle(by: .value("Sensor", entry.sensorName))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel() {
                    if let doubleValue = value.as(Double.self) {
                        if selectedKind == .temperature {
                            Text("\(String(format: "%.0f", doubleValue))°C")
                        } else {
                            Text("\(String(format: "%.0f", doubleValue))%")
                        }
                    }
                }
            }
        }
        .frame(height: 200)
        .padding()
    }
    
    var timeSeriesChart: some View {
        Chart {
            ForEach(aggregatedData) { point in
                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Value", point.value)
                )
                .foregroundStyle(by: .value("Sensor", point.sensorName))
            }
        }
        .chartYScale(domain: minYValue...maxYValue)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel() {
                    if let doubleValue = value.as(Double.self) {
                        if selectedKind == .temperature {
                            Text("\(String(format: "%.0f", doubleValue))°C")
                        } else {
                            Text("\(String(format: "%.0f", doubleValue))%")
                        }
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) {
                AxisGridLine()
                AxisTick()
                AxisValueLabel(format: xAxisFormat, centered: true)
            }
        }
        .chartLegend(position: .bottom)
        .frame(height: 300)
        .padding()
    }
    
    var body: some View {
        VStack {
            if !isSyncing && aggregatedData.isEmpty {
                NoDataView(
                    title: "No Data",
                    message: "No \(selectedKind.label.lowercased()) data available for selected sensors.",
                    systemImageName: selectedKind.systemImage
                    
                )
            } else {
                List {
                    if isSyncing {
                        LoadingCellView(title: "Loading data...")
                    } else {
                        Section("Current \(selectedKind.label.capitalized)") {
                            latestBarChar
                        }
                        Section("History") {
                            timeSeriesChart
                        }
                    }
                }
            }
        }
        .toolbar {
            #if targetEnvironment(macCatalyst)
            ToolbarItem(placement: .topBarTrailing) {
                RefreshButton(title: "Refresh Data") {
                    Task {
                        await syncSensors()
                    }
                }
                .disabled(isSyncing)
            }
            #endif
            
            PickerToolbarButton(SensorDataEntity.Kind.cases, selectedItem: $selectedKind, disabled: isSyncing)
            
            ToolbarItem(placement: .topBarTrailing) {
                let allSensors = sensorViewModel.sensors.filter({ $0.id != nil })
                Menu {
                    ForEach(allSensors, id: \.id!) { sensor in
                        Toggle(isOn: Binding(
                            get: { selectedSensorIDs.contains(sensor.id!) },
                            set: { isSelected in
                                if isSelected {
                                    selectedSensorIDs.insert(sensor.id!)
                                } else if (selectedSensorIDs.count > 1) {
                                    selectedSensorIDs.remove(sensor.id!)
                                }
                            }
                        )) {
                            Text(sensor.displayName)
                        }
                        .buttonStyle(.borderless)
                    }
                } label: {
                    Label("Filter Sensors", systemImage: "line.3.horizontal.decrease")
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
                .buttonStyle(.borderless)
                .disabled(isSyncing)
            }
        }
        .onAppear {
            Task.detached(priority: .background) {
                await syncSensors()
                
                await MainActor.run {
                    if selectedSensorIDs.isEmpty {
                        selectedSensorIDs = Set(sensorViewModel.sensors.compactMap(\.id))
                    }
                }
            }
        }
        .discardableToast($toast)
        .refreshable {
            await syncSensors()
        }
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
            try await sensorViewModel.syncFromServer(includeSensorData: true)
        }
        await MainActor.run {
            isSyncing = false
        }
    }
    
    // MARK: - Filtered Data for Selected Kind

    private var aggregatedData: [AggregatedSensorData] {
        let allData = sensorViewModel.sensors
            .filter { sensor in
                if let id = sensor.id, selectedSensorIDs.contains(id) {
                    return true
                }
                return false
            }
            .flatMap(\.data)
            .filter { $0.kind == selectedKind && $0.timestamp != nil && $0.sensor != nil }

        guard !allData.isEmpty else { return [] }

        let groupedBySensor = Dictionary(grouping: allData) { $0.sensor! }

        return groupedBySensor.flatMap { (sensor, entries) -> [AggregatedSensorData] in
            let sortedEntries = entries.sorted { $0.timestamp! < $1.timestamp! }

            guard let first = sortedEntries.first?.timestamp,
                  let last = sortedEntries.last?.timestamp else { return [] }

            let totalSpan = last.timeIntervalSince(first)
            let bucketSize = totalSpan / Double(min(sortedEntries.count, maxDataPoints))

            var buckets: [Date: [Double]] = [:]
            for entry in sortedEntries {
                let time = entry.timestamp!
                let bucketTime = Date(timeIntervalSince1970:
                    floor(time.timeIntervalSince1970 / bucketSize) * bucketSize
                )
                buckets[bucketTime, default: []].append(entry.value)
            }

            let sensorName = sensor.displayName

            return buckets.map { (time, values) in
                let avg = values.reduce(0, +) / Double(values.count)
                return AggregatedSensorData(
                    timestamp: time,
                    value: avg,
                    sensorID: sensor.id!,
                    sensorName: sensorName
                )
            }
        }
        .sorted { $0.timestamp < $1.timestamp }
    }
    
    private var latestValues: [AggregatedSensorData] {
        sensorViewModel.sensors
            .filter { sensor in
                if let id = sensor.id {
                    return selectedSensorIDs.contains(id)
                }
                return false
            }
            .compactMap { sensor in
                let matching = sensor.data
                    .filter { $0.kind == selectedKind && $0.timestamp != nil }
                    .sorted { $0.timestamp! > $1.timestamp! }
                
                guard let latest = matching.first,
                      let ts = latest.timestamp,
                      let id = sensor.id else { return nil }

                return AggregatedSensorData(
                    timestamp: ts,
                    value: latest.value,
                    sensorID: id,
                    sensorName: sensor.displayName
                )
            }
    }

}

