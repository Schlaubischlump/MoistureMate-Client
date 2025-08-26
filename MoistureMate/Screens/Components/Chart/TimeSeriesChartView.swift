//
//  Untitled.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI
import Charts

protocol TimePointEntry {
    var xTickTimestamp: Date { get }
    var value: Double { get }
    var lineID: UUID { get }
}

enum XTickFormat {
    case hour(stride: Int = 1)
    case day(stride: Int = 1)
    case month(stride: Int = 1)
}

struct TimeSeriesChartView<T: TimePointEntry & Identifiable>: View {
    @Binding var selectedKind: SensorDataEntity.Kind
    @Binding var aggregatedData: [T]
    let xTickFormat: XTickFormat
    let styleDomain: [String]
    let styleRange: [Color]

    var minYValue: Double {
        aggregatedData.map(\.value).min() ?? 0
    }

    var maxYValue: Double {
        aggregatedData.map(\.value).max() ?? 1
    }
    
    /// Show a point mark if we only have a single data point for a specific line.
    private func showPoint(lineID: UUID) -> Bool {
        var count = 0
        for data in aggregatedData {
            if (data.lineID == lineID) {
                count += 1
                if count > 1 {
                    return false
                }
            }
        }
        return true
    }
    
    private var xAxisFormat: Date.FormatStyle {
        return switch (xTickFormat) {
        case .hour(_):  .dateTime.hour()
        case .day(_):   .dateTime.day()
        case .month(_): .dateTime.month()
        }
    }
    
    private var xAxisTicks: [Date] {
        guard let first = aggregatedData.first?.xTickTimestamp,
              let last = aggregatedData.last?.xTickTimestamp else { return [] }

        switch (xTickFormat) {
        case .hour(let skip):
            return stride(from: first, through: last, by: Date.Stride(skip * 3600))
                .map { Date(timeIntervalSince1970: $0.timeIntervalSince1970) }
        case .day(let skip):
            return stride(from: first.startOfDay(), through: last, by: Date.Stride(skip * 86400)).map { $0 }
        case .month(let skip):
            var calendar = Calendar.current
            calendar.timeZone = .current

            var ticks: [Date] = []
            var current = calendar.date(from: calendar.dateComponents([.year, .month], from: first))!
            while current <= last {
                ticks.append(current)
                current = calendar.date(byAdding: .month, value: skip, to: current)!
            }
            return ticks
        }
    }
    
    var body: some View {
        Chart {
            ForEach(aggregatedData) { point in
                if showPoint(lineID: point.lineID) {
                    PointMark(
                        x: .value("Time", point.xTickTimestamp),
                        y: .value("Value", point.value)
                    )
                    .symbol(.circle)
                    .foregroundStyle(by: .value("SensorID", point.lineID.uuidString))
                } else {
                    LineMark(
                        x: .value("Time", point.xTickTimestamp),
                        y: .value("Value", point.value)
                    )
                    .foregroundStyle(by: .value("SensorID", point.lineID.uuidString))
                }
            }
        }
        .chartYScale(domain: minYValue...maxYValue)
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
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
            AxisMarks(values: xAxisTicks) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(format: xAxisFormat, centered: false)
                /*AxisValueLabel {
                    Text(value.as(Date.self) ?? Date(), format: xAxisFormat)
                        //.rotationEffect(.degrees(-45))
                        //.frame(maxWidth: 40, alignment: .trailing)
                        //.offset(y: 10)
                }*/
            }
        }
        //.chartPlotStyle { plotArea in
        //    plotArea
        //        .padding(.bottom, 30)
        //}
        .chartLegend(.hidden)
        .chartForegroundStyleScale(domain: styleDomain, range: styleRange)
        .frame(height: 300)
    }
}
