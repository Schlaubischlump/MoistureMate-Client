//
//  ServerSetupView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI

struct HomeSetupView: View {
    @Binding var homeID: UUID?
    var onFinish: (() -> Void)?

    @EnvironmentObject var homeViewModel: HomeViewModel
    
    @State private var isSyncing: Bool = true
    @State private var isCreating: Bool = false
    @State private var toast: Toast? = nil
    
    @State private var homeName: String = ""
    @State private var homeIDString: String = ""
    
    private var hasHomes: Bool {
        !homeViewModel.homes.isEmpty
    }
    
    private var canSubmit: Bool {
        !homeName.isEmpty &&
        (homeIDString.isEmpty || UUID(uuidString: homeIDString) != nil)
    }
    
    private var subtitle: String {
        if (isSyncing) {
            return ""
        }
        if (hasHomes) {
            return "Select your home"
        } else {
            return "Add your first home"
        }
    }
    
    var body: some View {
        VStack {
            HStack {
                Text(subtitle)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding([.leading, .trailing])
                Spacer()
            }
            
            VStack {
                if (isSyncing) {
                    List {
                        LoadingCellView(title: "Loading homes...")
                    }
                } else if (hasHomes) {
                    List(homeViewModel.homes, id: \.id) { home in
                        HStack {
                            Text(home.displayName)
                            Spacer()
                            if homeIDString == home.id?.uuidString {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if (homeIDString == home.id?.uuidString) {
                                homeIDString = ""
                                homeName = ""
                            } else {
                                homeIDString = home.id?.uuidString ?? ""
                                homeName = home.name ?? ""
                            }
                        }
                    }
                } else if (!hasHomes) {
                    TextField("Living Room", text: $homeName)
                        .padding()
                        .customStyle(.roundedBorder("Name"))
                        .padding()
                    TextField("BE3AE7E0-6004-42B0-9A35-617FE331E2B8", text: $homeIDString)
                        .disableAutocorrection(true)
                        .padding()
                        .customStyle(.roundedBorder("ID (Optional)"))
                        .padding([.leading, .trailing, .bottom])
                }
            }
            //.padding([.top])
            
            if toast != nil {
                ToastView(toast: $toast)
            }
            
            Spacer()
            
            NextButton(title: "Next", isDisabled: !canSubmit, isLoading: isCreating) {
                if (hasHomes) {
                    Task { await confirmHome() }
                } else {
                    Task { await createHome() }
                }
            }.padding()
        }
        .onAppear {
            Task.detached(priority: .background) {
                let homdID = await MainActor.run {
                    homeViewModel.apiClient
                }
                guard homdID != nil else { return }
                await MainActor.run {
                    isSyncing = true
                }
                try? await homeViewModel.syncFromServer()
                await MainActor.run {
                    isSyncing = false
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .scrollBounceBehavior(.basedOnSize)
        .navigationTitle("Set Up Home")
    }
    
    private func confirmHome() async {
        isCreating = true
        do {
            try await MainActor.run {
                homeID = try UUID(saveUuidString: homeIDString)
                onFinish?()
            }
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
        isCreating = false
    }
    
    private func createHome() async {
        isCreating = true
        do {
            let uuid = homeIDString.isEmpty ? nil : try UUID(saveUuidString: homeIDString)
            let home = HomeDTO(id: uuid, name: homeName)
            let entity = try await homeViewModel.createHome(home)
            await MainActor.run {
                homeID = entity?.id
                onFinish?()
            }
        } catch {
            toast = Toast(style: .error, message: error.localizedDescription)
        }
        isCreating = false
    }
}
