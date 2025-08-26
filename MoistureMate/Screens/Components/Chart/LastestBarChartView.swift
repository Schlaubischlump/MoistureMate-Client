//
//  LastestBarChartView.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI
import Charts

protocol BarEntry {
    var xTickID: UUID { get }
    var xTickName: String { get }
    var value: Double { get }
    var isRule: Bool { get }
}

enum DataKind: Int, Identifiable {
    case temperature
    case relativeHumidity
    case absoluteHumidity
    
    var id: Int { self.rawValue }
}

struct LatestBarChartView<T: BarEntry & Identifiable>: View {
    var selectedKind: DataKind
    @Binding var latestValues: [T]
    var styleDomain: [String]
    var styleRange: [Color]
    
    var body: some View {
        Chart {
            ForEach(latestValues) { entry in
                if (entry.isRule) {
                    RuleMark(
                        //x: .value("Sensor", entry.xTickName),
                        y: .value("Value", entry.value)
                    )
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                        .annotation(position: .top, alignment: .leading) {
                            Text(String(format: "%.0f", entry.value))
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                        .foregroundStyle(by: .value("SensorID", entry.xTickID.uuidString))
                } else {
                    BarMark(
                        x: .value("Sensor", entry.xTickName),
                        y: .value("Value", entry.value)
                    )
                    .annotation(position: .top) {
                        Text(String(format: "%.0f", entry.value))
                            .font(.caption)
                            .foregroundColor(.primary)
                    }
                    .foregroundStyle(by: .value("SensorID", entry.xTickID.uuidString))
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let doubleValue = value.as(Double.self) {
                        switch (selectedKind) {
                        case .temperature:      Text("\(String(format: "%.0f", doubleValue))°C")
                        case .relativeHumidity: Text("\(String(format: "%.0f", doubleValue))%")
                        case .absoluteHumidity: Text("\(String(format: "%.0f", doubleValue))g/m³")
                        }
                    }
                }
            }
        }
        .chartXAxis(.hidden)
        .chartLegend(.hidden)
        .chartForegroundStyleScale(domain: styleDomain, range: styleRange)
        .frame(height: 200)
    }
}
