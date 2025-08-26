//
//  SensorView.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
import SwiftUI
import Charts
//import WeatherKit
import CoreLocation

extension SensorDataEntity.Kind: PickerItem {}

enum TimeRange: Int, CaseIterable, Identifiable {
    case day
    case week
    case month
    case year
    //case all
    
    var id: Int { self.rawValue }
    
    var label: String {
        switch(self) {
        case .day:   "Day"
        case .week:  "Week"
        case .month: "Month"
        case .year:  "Year"
        }
    }
    
    var xTickFormat: XTickFormat {
        switch(self) {
        case .day:   .hour(stride: 2)
        case .week:  .day(stride: 1)
        case .month: .day(stride: 3)
        case .year:  .month(stride: 1)
        }
    }
        
    func interval(containing date: Date = Date()) -> DateInterval {
        let calendar = Calendar.current
        return switch self {
        case .day:   calendar.dateInterval(of: .day, for: date)!
        case .week:  calendar.dateInterval(of: .weekOfYear, for: date)!
        case .month: calendar.dateInterval(of: .month, for: date)!
        case .year:  calendar.dateInterval(of: .year, for: date)!
        }
    }
    
    func center() -> DateInterval{
        return self.interval(containing: Date())
    }

    func move(_ referenceInterval: DateInterval, by offset: Int) -> DateInterval {
        let calendar = Calendar.current
        let now = Date()

        switch self {
        case .day:
            let alignedStart = calendar.dateInterval(of: .day, for: referenceInterval.start)!.start
            let newStart = calendar.date(byAdding: .day, value: offset, to: alignedStart)!
            let candidate = calendar.dateInterval(of: .day, for: newStart)!
            return candidate.end > now ? self.interval(containing: now) : candidate

        case .week:
            let alignedStart = calendar.dateInterval(of: .weekOfYear, for: referenceInterval.start)!.start
            let newStart = calendar.date(byAdding: .weekOfYear, value: offset, to: alignedStart)!
            let candidate = calendar.dateInterval(of: .weekOfYear, for: newStart)!
            return candidate.end > now ? self.interval(containing: now) : candidate

        case .month:
            let alignedStart = calendar.dateInterval(of: .month, for: referenceInterval.start)!.start
            let newStart = calendar.date(byAdding: .month, value: offset, to: alignedStart)!
            let candidate = calendar.dateInterval(of: .month, for: newStart)!
            return candidate.end > now ? self.interval(containing: now) : candidate

        case .year:
            let alignedStart = calendar.dateInterval(of: .month, for: referenceInterval.start)!.start
            let newStart = calendar.date(byAdding: .year, value: offset, to: alignedStart)!
            let candidate = calendar.dateInterval(of: .year, for: newStart)!
            return candidate.end > now ? self.interval(containing: now) : candidate
       }
    }
}

enum HumidityType: Int, CaseIterable, Identifiable {
    case relative
    case absolute
    
    var id: Int { self.rawValue }
    
    var label: String {
        switch(self) {
        case .relative: "Relative"
        case .absolute: "Absolute"
        }
    }
}

struct AggregatedSensorData: TimePointEntry, Identifiable {
    let id = UUID()
    var xTickTimestamp: Date
    var lineID: UUID
    let value: Double
}

struct LatestSensorData: BarEntry, Identifiable {
    var id: UUID { xTickID }
    let xTickID: UUID
    let xTickName: String
    let value: Double
    let isRule: Bool
}

struct DashboardScreen: View {
    @EnvironmentObject var sensorViewModel: SensorViewModel

    @State private var selectedKind: SensorDataEntity.Kind = .temperature
    @State private var selectedSensorIDs: Set<UUID> = []
    
    // paging and filtering for line chart
    @State private var selectedDateRange: TimeRange = .day
    @State private var currentInterval: DateInterval = TimeRange.day.interval()
    
    // absolute / relative humidity for bar char
    @State private var selectedHumidityType: HumidityType = .relative

    @State private var isLoading = true
    
    @State private var showError: Bool = false
    @State private var toast: Toast?
    
    let sensors: FetchedResults<SensorEntity>
    
    @State private var aggregatedData: [AggregatedSensorData] = []
    @State private var latestValues: [LatestSensorData] = []
    
    var hasCachedData: Bool {
        return !aggregatedData.isEmpty || !latestValues.isEmpty
    }
        
    private let maxDataPoints = 365*5
    
    private var sensorColors: [UUID: Color] {
       var mapping: [UUID: Color] = [:]
       for (index, sensor) in sensors.enumerated() {
           if let id = sensor.id {
               mapping[id] = InfinitePalette.color(for: index)
           }
       }
       return mapping
    }
    
    private var styleDomain: [String] {
        sensors.compactMap { $0.id?.uuidString }
    }

    private var styleRange: [Color] {
        sensors.compactMap { sensor in
            guard let id = sensor.id else { return nil }
            return sensorColors[id] ?? .gray
        }
    }
    
    var body: some View {
        VStack {
            if !hasCachedData && !isLoading && !showError {
                NoDataView(
                    title: "No Data",
                    message: "No \(selectedKind.label.lowercased()) data available for selected sensors.",
                    systemImageName: selectedKind.systemImage
                    
                )
            } else {
                Form {
                    Section {
                        if showError {
                            ToastView(toast: $toast)
                                .listRowBackground(Color.clear)
                        }
                    }
                    
                    if !hasCachedData && isLoading {
                        LoadingCellView(title: "Loading data...")
                    } else {
                        Section("Current \(selectedKind.label.capitalized)") {
                            VStack(spacing: 20) {
                                if (selectedKind == .humidity) {
                                    Picker("Select Humidity Type", selection: $selectedHumidityType) {
                                        ForEach(HumidityType.allCases) { ty in
                                            Text(ty.label).tag(ty)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                    .padding(.bottom)
                                }
                                
                                let dataKind: DataKind = switch((selectedKind, selectedHumidityType)) {
                                case (.temperature, _):      .temperature
                                case (.humidity, .relative): .relativeHumidity
                                case (.humidity, .absolute): .absoluteHumidity
                                case _:                      .temperature
                                }
                                
                                LatestBarChartView(
                                    selectedKind: dataKind,
                                    latestValues: $latestValues,
                                    styleDomain: styleDomain,
                                    styleRange: styleRange,
                                )
                            }
                            .padding([.top, .bottom], 10)
                        }
                        .listRowSpacing(0)
                        .listRowSeparator(.hidden)
                        //.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        
                        Section {
                            HStack {
                                Spacer()
                                FlexibleLegend(items: sensors.compactMap { sensor in
                                    guard let id = sensor.id, selectedSensorIDs.contains(id) else { return nil }
                                    return (color: sensorColors[id] ?? .gray, label: sensor.displayName)
                                })
                                Spacer()
                            }
                        }
                        .listRowSpacing(0)
                        .listRowSeparator(.hidden)
                        //.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        
                        Section("History") {
                            VStack(spacing: 20) {
                                Picker("Select Range", selection: $selectedDateRange) {
                                    ForEach(TimeRange.allCases) { range in
                                        Text(range.label).tag(range)
                                    }
                                }
                                .pickerStyle(.segmented)
                                
                                IntervalPagerView(currentInterval: $currentInterval, selectedDateRange: $selectedDateRange)
                                
                                TimeSeriesChartView(
                                    selectedKind: $selectedKind,
                                    aggregatedData: $aggregatedData,
                                    xTickFormat: $selectedDateRange.wrappedValue.xTickFormat,
                                    styleDomain: styleDomain,
                                    styleRange: styleRange
                                )
                            }
                            .padding([.top, .bottom], 10)
                        }
                        .listRowSpacing(0)
                        .listRowSeparator(.hidden)
                        //.listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    }
                }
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
            
            #if targetEnvironment(macCatalyst)
            ToolbarItem(placement: .topBarTrailing) {
                RefreshButton(title: "Refresh Data") {
                    Task {
                        await syncSensors()
                    }
                }
                .disabled(isLoading)
            }
            #endif
            
            PickerToolbarButton(SensorDataEntity.Kind.cases, selectedItem: $selectedKind, disabled: isLoading)
            
            ToolbarItem(placement: .topBarTrailing) {
                let allSensors = sensors.filter({ $0.id != nil })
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
                .disabled(isLoading)
            }
        }
        .onChange(of: selectedKind) { _ in
            Task(priority: .background) {
                await MainActor.run {
                    isLoading = true
                }
                
                let aggData = await computeAggregatedData(interval: currentInterval, range: selectedDateRange)
                let latestData = await computeLatestValues()
                
                await MainActor.run {
                    aggregatedData = aggData
                    latestValues = latestData
                    isLoading = false
                }
            }
        }
        .onChange(of: selectedSensorIDs) { _ in
            Task(priority: .background) {
                await MainActor.run {
                    isLoading = true
                }
                
                let aggData = await computeAggregatedData(interval: currentInterval, range: selectedDateRange)
                let latestData = await computeLatestValues()
                
                await MainActor.run {
                    aggregatedData = aggData
                    latestValues = latestData
                    isLoading = false
                }
            }
        }
        .onChange(of: selectedDateRange) { newRange in
            currentInterval = newRange.center()
        }
        .onChange(of: currentInterval) { newInterval in
            Task(priority: .background) {
                await MainActor.run {
                    isLoading = true
                }

                let aggData = await computeAggregatedData(interval: newInterval, range: selectedDateRange)
                
                await MainActor.run {
                    //withAnimation(.easeInOut) {
                        aggregatedData = aggData
                    //}
                    isLoading = false
                }
            }
        }
        .onChange(of: selectedHumidityType) { _ in
            Task(priority: .background) {
                await MainActor.run {
                    isLoading = true
                }

                let latestData = await computeLatestValues()
                
                await MainActor.run {
                    latestValues = latestData
                    isLoading = false
                }
            }
        }
        .task(id: sensors.count, priority: .background) { // we can not update sensor data, we can only add data
            await MainActor.run {
                isLoading = true
                if selectedSensorIDs.isEmpty {
                    selectedSensorIDs = Set(sensors.compactMap(\.id))
                }
            }
            
            await syncSensors()
        
            let aggData = await computeAggregatedData(interval: currentInterval, range: selectedDateRange)
            let latestData = await computeLatestValues()
            
            await MainActor.run {
                aggregatedData = aggData
                latestValues = latestData
                isLoading = false
            }
        }
        //.discardableToast($toast)
        .refreshable {
            await syncSensors()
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
            try await sensorViewModel.syncFromServer(includeSensorData: true)
        }
    }
    
    // MARK: - Data processing
    
    func absoluteHumidity(temperature: Double, relativeHumidity: Double) -> Double {
        // Saturation vapor pressure (hPa)
        let es = 6.112 * exp((17.67 * temperature) / (temperature + 243.5))
        // Actual vapor pressure (hPa)
        let e = es * (relativeHumidity / 100.0)
        // Absolute humidity (g/m³)
        return 216.7 * e / (temperature + 273.15)
    }
    
   
    
    private func computeLatestValues() async -> [LatestSensorData] {
        /*let start = DispatchTime.now()
        defer {
            let end = DispatchTime.now()
            let nanoTime = end.uptimeNanoseconds - start.uptimeNanoseconds
            let timeInterval = Double(nanoTime) / 1_000_000_000
            print("Computation latest: \(timeInterval) seconds")
        }*/
        let data: [LatestSensorData] = sensors.compactMap { sensor in
            guard let id = sensor.id, selectedSensorIDs.contains(id) else {
                return nil
            }
            var value: Double? = nil
            if selectedKind == .humidity {
                let humData = sensor.lastHumidityData
                
                // timestamp and himidity measurement must not be more than an hour appart
                if selectedHumidityType == .absolute {
                    if let tmpData = sensor.lastTemperatureData,
                        let refDate = sensor.lastSynced,
                        let tmpTs = tmpData.timestamp,
                        abs(tmpTs.timeIntervalSince(refDate)) <= 3600,
                        let humData,
                        let humTs = humData.timestamp,
                        abs(humTs.timeIntervalSince(refDate)) <= 3600
                    {
                        value = absoluteHumidity(temperature: tmpData.value, relativeHumidity: humData.value)
                    }
                } else if selectedHumidityType == .relative  {
                    value = humData?.value
                }
            } else if selectedKind == .temperature {
                value = sensor.lastTemperatureData?.value
            }
            return LatestSensorData(
                xTickID: id,
                xTickName: sensor.displayName,
                value: value ?? 0,
                isRule: false
            )
        }
        return data
    }
    
    /*private func smooth(_ data: [(Date, Double)], window: Int) -> [(Date, Double)] {
        guard window > 1 else { return data }

        let n = data.count
        var prefix = [Double](repeating: 0.0, count: n + 1)
        for i in 0..<n { prefix[i + 1] = prefix[i] + data[i].1 }

        let half = window / 2
        var smoothed: [(Date, Double)] = []
        smoothed.reserveCapacity(n)

        for i in 0..<n {
            let start = max(0, i - half)
            let end = min(n - 1, i + half)
            let count = Double(end - start + 1)
            let sum = prefix[end + 1] - prefix[start]
            smoothed.append((data[i].0, sum / count))
        }
        return smoothed
    }*/
    
    private func aggregate(entries: [SensorDataEntity], interval: DateInterval, range: TimeRange, maxDataPoints: Int) -> [(Date, Double)] {
        guard let first = entries.first?.timestamp,
              let last = entries.last?.timestamp else { return [] }

        let totalSpan = last.timeIntervalSince(first)
        guard totalSpan > 0 else { return [] }

        var buckets: [Date: (sum: Double, count: Int)] = [:]
        
        for e in entries {
            guard let ts = e.timestamp else { continue }
            
            let bucketTime: Date = switch range {
            case .day:   ts.startOfHour()
            case .week:  ts.startOfHour()
            case .month: ts.startOfDay()
            case .year:  ts.startOfWeek()
            }
                        
            guard interval.contains(bucketTime) else { continue }
            var bucket = buckets[bucketTime] ?? (0, 0)
            bucket.sum += e.value
            bucket.count += 1
            buckets[bucketTime] = bucket
        }

        return buckets.map { (time, agg) in
            (time, agg.sum / Double(agg.count))
        }.sorted { $0.0 < $1.0 }
    }
    
    private func computeAggregatedData(interval: DateInterval, range: TimeRange, window: Int = 9) async -> [AggregatedSensorData] {
        /*let start = DispatchTime.now()
        defer {
            let end = DispatchTime.now()
            let nanoTime = end.uptimeNanoseconds - start.uptimeNanoseconds // <<<<< Difference in nano seconds (UInt64)
            let timeInterval = Double(nanoTime) / 1_000_000_000
            print("Computation aggregate: \(timeInterval) seconds")
        }*/
        let filteredSensors = sensors.lazy.filter { sensor in
            if let id = sensor.id {
                return selectedSensorIDs.contains(id)
            }
            return false
        }

        let groupedBySensor: [SensorEntity: [SensorDataEntity]] = filteredSensors.reduce(into: [:]) { result, sensor in
            let data: [SensorDataEntity] = switch selectedKind {
            case .temperature: sensor.temperatureData
            case .humidity: sensor.humidityData
            case .unknown: []
            }
            result[sensor, default: []].append(contentsOf: data)
        }

        guard !groupedBySensor.isEmpty else { return [] }

        var result: [AggregatedSensorData] = []

        for (sensor, entries) in groupedBySensor {
            guard let sensorID = sensor.id else { continue }

            let bucketArr = aggregate(entries: entries, interval: interval, range: range, maxDataPoints: maxDataPoints)
            for (time, value) in bucketArr {
                result.append(AggregatedSensorData(
                    xTickTimestamp: time,
                    lineID: sensorID,
                    value: value
                ))
            }
        }

        result.sort { $0.xTickTimestamp < $1.xTickTimestamp }
        return result
    }
}

