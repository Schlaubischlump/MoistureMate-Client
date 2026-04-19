//
//  Widget.swift
//  Widget
//
//  Created by David Klopp on 27.08.25.
//

import WidgetKit
import SwiftUI
import Intents
import CoreData


extension DataKindParameter {
    var barChartDataKind: BarChartDataKind {
        switch (self) {
        case .temperature:      .temperature
        case .absoluteHumidity: .absoluteHumidity
        case .relativeHumidity: .relativeHumidity
        case .unknown:          .temperature
        }
    }
}

struct Provider: IntentTimelineProvider {
    func placeholder(in context: Context) -> BarChartEntry {
        BarChartEntry(
            date: Date(),
            selectedKind: .temperature,
            labelStyle: .room,
            showLegend: true
        )
    }

    func getSnapshot(for configuration: BarChartConfiguration, in context: Context, completion: @escaping (BarChartEntry) -> ()) {
        let entry = BarChartEntry(
            date: Date(),
            selectedKind: configuration.dataKind,
            labelStyle: configuration.labelStyle,
            showLegend: configuration.showLegend?.boolValue ?? true
        )
        completion(entry)
    }

    func getTimeline(for configuration: BarChartConfiguration, in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let currentDate = Date()
        let entry = BarChartEntry(
            date: currentDate,
            selectedKind: configuration.dataKind,
            labelStyle: configuration.labelStyle,
            showLegend: configuration.showLegend?.boolValue ?? true
        )
        let reloadDate = Calendar.current.date(byAdding: .minute, value: 62, to: currentDate)!
        let timeline = Timeline(entries: [entry], policy: .after(reloadDate))
        completion(timeline)
    }

//    func relevances() async -> WidgetRelevances<Void> {
//        // Generate a list containing the contexts this widget is relevant in.
//    }
}

struct BarChartEntry: TimelineEntry {
    let date: Date
    let selectedKind: DataKindParameter
    let labelStyle: LabelStyleParameter
    let showLegend: Bool
}

struct LatestSensorData: BarEntry, Identifiable {
    var id: UUID { xTickID }
    let xTickID: UUID
    let xTickName: String
    let value: Double
    let isRule: Bool
}


struct BarChartWidgetView : View {
    @Environment(\.widgetFamily) var widgetFamily
    
    var entry: Provider.Entry
    
    @FetchRequest private var sensors: FetchedResults<SensorEntity>
    
    init(entry: Provider.Entry) {
        self.entry = entry
                
        let predicate = if let homeID = AppGroup.main.userDefaults.homeID {
                NSPredicate(format: "home.id == %@", homeID as CVarArg)
            } else {
                NSPredicate(format: "false")
            }

        _sensors = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \SensorEntity.name, ascending: true)],
            predicate: predicate,
            animation: .default
        )
    }

    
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
    
    private func computeLatestValues(forKind kind: BarChartDataKind) -> [LatestSensorData] {
        return sensors.compactMap { sensor in
            guard let id = sensor.id else { return nil }
            var value: Double? = nil
            if kind == .relativeHumidity {
                let humData = sensor.lastHumidityData
                value = humData?.value
            } else if kind == .absoluteHumidity {
                let humData = sensor.lastHumidityData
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
            } else if kind == .temperature {
                value = sensor.lastTemperatureData?.value
            }
            return LatestSensorData(
                xTickID: id,
                xTickName: sensor.displayName,
                value: value ?? 0,
                isRule: false
            )
        }
    }
    
    var pad: CGFloat {
        switch widgetFamily {
        case .systemSmall: 5.0
        default: 10.0
        }
    }
        
    func legendView(maxItems: Int) -> some View {
        FlexibleLegend(items:
            sensors
                .prefix(maxItems)
                .compactMap { sensor in
                    guard let id = sensor.id else { return nil }
                    let name = switch (entry.labelStyle) {
                    case .name:         sensor.name ?? ""
                    case .room:         sensor.room ?? ""
                    case .nameAndRoom:  sensor.displayName
                    case .unknown:      ""
                    }
                    return (color: sensorColors[id] ?? .gray, label: name)
                },
           itemSpacing: 0
        )
        .lineLimit(1)
    }
    
    func chartView(withAnnotation: Bool, isCompact: Bool = false) -> some View {
        LatestBarChartView(
            selectedKind: entry.selectedKind.barChartDataKind,
            latestValues: Binding(
                get: { computeLatestValues(forKind: entry.selectedKind.barChartDataKind) },
                set: { _ in }
            ),
            styleDomain: styleDomain,
            styleRange: styleRange,
            compactYAxis: isCompact,
            showAnnotation: withAnnotation
        )
    }
    
    var chartLegendView: some View {
        GeometryReader { geo in
            switch (widgetFamily) {
            case .systemSmall:
                VStack(alignment: .center, spacing: pad) {
                    if entry.showLegend {
                        legendView(maxItems: 3)
                            .frame(maxWidth: 90)
                    }
                    chartView(withAnnotation: false, isCompact: true)
                        .padding(pad)
                }
                .frame(maxHeight: geo.size.height)
            case .systemMedium:
                HStack(alignment: .center, spacing: pad) {
                    if entry.showLegend {
                        legendView(maxItems: 9)
                            .frame(maxWidth: 90)
                    }
                    chartView(withAnnotation: true)
                        .padding(pad)
                }
                .frame(maxHeight: geo.size.height)
            case .systemLarge, .systemExtraLarge:
                VStack(alignment: .center, spacing: pad) {
                    if entry.showLegend {
                        legendView(maxItems: 12)
                    }
                    chartView(withAnnotation: true)
                        .padding(pad)
                }
                .frame(maxHeight: geo.size.height)
            default:
                chartView(withAnnotation: true)
            }
        }
    }
    
    var noData: some View {
        NoDataView(
            title: "No Data",
            message: "No sensor data.",
            systemImageName: "chart.bar.fill",
            subtitlePadding: 8
        )
    }
    
    var body: some View {
        if sensors.isEmpty {
            noData
        } else {
            chartLegendView
        }
    }
}

struct BarChartWidget: Widget {
    let persistentContainer: NSPersistentContainer = .loadContainer()
    let kind: String = "Widget"
    
    var body: some WidgetConfiguration {
        IntentConfiguration(kind: kind, intent: BarChartConfiguration.self, provider: Provider()) { entry in
            if #available(iOS 17.0, *) {
                BarChartWidgetView(entry: entry)
                    .environment(\.managedObjectContext, persistentContainer.viewContext)
                    .containerBackground(Color(.systemBackground), for: .widget)
            } else {
                BarChartWidgetView(entry: entry)
                    .environment(\.managedObjectContext, persistentContainer.viewContext)
                    .padding()
                    .background(Color(.systemBackground))
            }
        }
        .configurationDisplayName("MoistureMate Widget")
        .description("MoistureMate widget to display temperature or humidity.")
    }
}
