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

enum BarChartDataKind: Int, Identifiable {
    case temperature
    case relativeHumidity
    case absoluteHumidity
    
    var id: Int { self.rawValue }
}

struct LatestBarChartView<T: BarEntry & Identifiable>: View {
    var selectedKind: BarChartDataKind
    @Binding var latestValues: [T]
    var styleDomain: [String]
    var styleRange: [Color]
    
    var compactYAxis: Bool = false
    var showAnnotation: Bool = true
    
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
                        if showAnnotation {
                            Text(String(format: "%.0f", entry.value))
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                    }
                    .foregroundStyle(by: .value("SensorID", entry.xTickID.uuidString))
                } else {
                    BarMark(
                        x: .value("Sensor", entry.xTickName),
                        yStart: .value("Min", yDomain.lowerBound),
                        yEnd: .value("Value", entry.value)
                    )
                    .annotation(position: .top) {
                        if showAnnotation {
                            let index = styleDomain.firstIndex(of: entry.xTickID.uuidString)
                            let color = index != nil ? styleRange[index!] : .blue
                            Text(String(format: "%.0f", entry.value))
                                .font(.caption)
                                .foregroundColor(color)
                        }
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
        .chartYScale(domain: yDomain)
        .chartXAxis(.hidden)
        .chartLegend(.hidden)
        .chartForegroundStyleScale(domain: styleDomain, range: styleRange)
    }
    
    private var yDomain: ClosedRange<Double> {
        let defaultRange = 0.0...10.0
        guard !latestValues.isEmpty else { return defaultRange }
        let values = latestValues.map { $0.value }
        if let minVal = values.min(), let maxVal = values.max() {
            // Lower bound: round down to nearest 10
            let minBound = max(floor(minVal / 10) * 10, 0)
            guard showAnnotation else {
                return compactYAxis ? minVal...maxVal : 0...maxVal
            }
            
            // Upper bound: ensure delta between maxVal and bound is at least 4, round up to next 10
            var tentativeUpper = maxVal + 4
            let maxAllowed = maxVal + 10
            tentativeUpper = min(tentativeUpper, maxAllowed)
            var maxBound: Double
            switch selectedKind {
            case .relativeHumidity:
                tentativeUpper = min(tentativeUpper, 100)          // clamp to 100%
                maxBound = ceil(tentativeUpper / 10) * 10
                maxBound = min(maxBound, 100)
            default:
                maxBound = ceil(tentativeUpper / 10) * 10
            }
            return compactYAxis ? minBound...maxBound : 0...maxBound
        }
        return defaultRange
    }
}
