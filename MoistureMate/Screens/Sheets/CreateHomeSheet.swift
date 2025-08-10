//
//  CreateHomeSheet.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import SwiftUI

struct CreateHomeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var homeName: String = ""
    @State private var homeID: String = ""
    @State private var isCreating: Bool = false
    
    @State private var toast: Toast?
    var onCreate: (HomeDTO) async throws -> Void
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        
    var isCompact: Bool {
        horizontalSizeClass == .compact
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Home Details")) {
                    TextField("Name", text: $homeName)
                    TextField("ID (Optional)", text: $homeID)
                        .disableAutocorrection(true)
                }
                
                if toast != nil {
                    Section {
                        ToastView(toast: $toast)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("New Home")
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
                            await createHome()
                            dismiss()
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
        }
    }
    
    private var canSubmit: Bool {
        !homeName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !isCreating
    }
    
    private func createHome() async {
        isCreating = true
        do {
            let uuid = homeID.isEmpty ? nil : try UUID(saveUuidString: homeID)
            let home = HomeDTO(id: uuid, name: homeName)
            try await onCreate(home)
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
        isCreating = false
    }
}

