//
//  CreateSensorSheet.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
//
//  CreateSensorSheet.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//

import SwiftUI

struct CreateSensorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var sensorViewModel: SensorViewModel

    @State private var id: String = ""
    @State private var name: String = ""
    @State private var room: String = ""
    @State private var isCreating = false
    
    @State private var toast: Toast? = nil
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        
    var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Sensor Details")) {
                    TextField("Name", text: $name)
                    TextField("Room", text: $room)
                    TextField("ID (optional)", text: $id)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }

                if toast != nil {
                    Section {
                        ToastView(toast: $toast)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .navigationTitle("New Sensor")
            .navigationBarTitleDisplayMode(isCompact ? .large : .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CancelToolbarButton {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    CreateToolbarButton {
                        Task {
                            await createSensor()
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !room.trimmingCharacters(in: .whitespaces).isEmpty &&
        sensorViewModel.homeID != nil &&
        !isCreating
    }

    private func createSensor() async {
        isCreating = true

        let sensorID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let req = SensorCreateRequest(
                id: sensorID.isEmpty ? nil : try UUID(saveUuidString: sensorID),
                name: name,
                room: room,
            )
            try await sensorViewModel.createSensor(req)
            dismiss()
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
        isCreating = false
    }
}
