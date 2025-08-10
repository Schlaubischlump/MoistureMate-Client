//
//  NotificationConfigurationDetails.swift
//  MoistureMate
//
//  Created by David Klopp on 09.08.25.
//

import SwiftUI

final class NotificationConfigurationDetails: ObservableObject, Identifiable, Equatable {
    @Published var id: UUID
    @Published var metric: Metric
    @Published var value: Double
    @Published var condition: Condition
    @Published var sensorIDs: Set<UUID>
    
    enum State {
        case create
        case update
        case delete
    }
    
    static var placeholder = NotificationConfigurationDetails(
        id: UUID(),
        metric: .temperature,
        condition: .above,
        value: 0
    )
    
    init(
        id: UUID,
        metric: Metric,
        condition: Condition,
        value: Double,
        sensorIDs: Set<UUID> = []
    ) {
        self.id = id
        self.metric = metric
        self.condition = condition
        self.value = value
        self.sensorIDs = sensorIDs
    }
    
    static func == (lhs: NotificationConfigurationDetails, rhs: NotificationConfigurationDetails) -> Bool {
        lhs.id == rhs.id &&
        lhs.metric == rhs.metric &&
        lhs.value == rhs.value &&
        lhs.condition == rhs.condition &&
        lhs.sensorIDs == rhs.sensorIDs
    }
    
    var displayName: String {
        "\(metric.label.capitalized) \(condition.label) \(String(format: "%.0f", value))\(metric.unitString)"
    }
    
    func isValid(for state: State) -> Bool {
        switch(state) {
        case .create, .update:  !sensorIDs.isEmpty
        case .delete:           true
        }
    }
    
    func copy(
        id: UUID? = nil,
        metric: Metric? = nil,
        condition: Condition? = nil,
        value: Double? = nil,
        sensorIDs: Set<UUID>? = nil
    ) -> NotificationConfigurationDetails {
        NotificationConfigurationDetails(
            id: id ?? self.id,
            metric: metric ?? self.metric,
            condition: condition ?? self.condition,
            value: value ?? self.value,
            sensorIDs: sensorIDs ?? self.sensorIDs
        )
    }
}

#if targetEnvironment(macCatalyst)
let backgroundPadding = 6.0
#else
let backgroundPadding = 12.0
#endif

struct NotificationConfigurationDetailsView: View {
    @Binding var sensors: [SensorEntity]
    @Binding var isSyncing: Bool
    @ObservedObject var details: NotificationConfigurationDetails
    
    @State var clearRowBackground: Bool = false
    @State var sensorsExpanded: Bool = false
    @State private var refreshID = UUID()
    
    var body: some View {
        List {
            Section {
                HStack {
                    Text("Metric:")
                        .font(.body)
                    Spacer()
                    Picker("", selection: $details.metric) {
                        ForEach(Metric.allCases, id: \.self) {
                            Text($0.label.capitalized)
                        }
                    }
                    .pickerStyle(.menu)
                    .buttonStyle(.borderless)
                    .frame(width: 140, height: 12)
                    .padding(backgroundPadding)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                .frame(height: 20)
                
                HStack {
                    Text("Condition:")
                        .font(.body)
                    Spacer()
                    Picker("", selection: $details.condition) {
                        ForEach(Condition.allCases, id: \.self) {
                            Text($0.label.capitalized)
                        }
                    }
                    .pickerStyle(.menu)
                    .buttonStyle(.borderless)
                    .frame(width: 140, height: 12)
                    .padding(backgroundPadding)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                .frame(height: 20)
                
                HStack {
                    Text("Treshold:")
                        .font(.body)
                    Spacer()
                    ZStack {
                        TextField("", value: $details.value, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .padding(.trailing, 24)
                            .background(Color.clear)
                            .overlay(
                                Text(details.metric.unitString)
                                    .foregroundColor(.secondary)
                                    .padding(.trailing, 4),
                                alignment: .trailing
                            )
                            .frame(width: 140, height: 12)
                    }
                    .padding(backgroundPadding)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .frame(height: 20)
                }
            }
            .listRowBackground(clearRowBackground ? Color.clear : nil)
            .listRowSeparator(.hidden)
            
            Section {
                DisclosureGroup(isExpanded: $sensorsExpanded) {
                    if isSyncing {
                        LoadingCellView(title: "Loading sensors...")
                    } else {
                        ForEach(sensors.compactMap { $0.id != nil ? $0 : nil }) { sensor in
                            MultipleSelectionRow(
                                title: sensor.displayName,
                                isSelected: details.sensorIDs.contains(sensor.id!)
                            ) {
                                if details.sensorIDs.contains(sensor.id!) {
                                    details.sensorIDs.remove(sensor.id!)
                                } else {
                                    details.sensorIDs.insert(sensor.id!)
                                }
                                // manually force a refresh, otherwise selection is not working
                                refreshID = UUID()
                            }
                            .listRowSeparator(.visible)
                            .tag(sensor.id!)
                        }.id(refreshID)
                    }
                } label: {
                    Text("Apply to Sensors")
                        .font(.body)
                        .padding(.leading, disclosurePadding)
                }
            }
            .listRowSeparator(.hidden)
            .listRowBackground(clearRowBackground ? Color.clear : nil)
        }
        //.listStyle(.plain)
    }
}
