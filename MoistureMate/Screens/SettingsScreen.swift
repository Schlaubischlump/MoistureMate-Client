//
//  HomeView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI

enum SettingsError: Error, LocalizedError {
    case canNotDeleteActiveHome
    
    var errorDescription: String? {
        switch self {
        case .canNotDeleteActiveHome:
            return "Can not delete active home."
        }
    }
}

struct SettingsScreen: View {
    @EnvironmentObject var homeViewModel: HomeViewModel
    @EnvironmentObject var sensorViewModel: SensorViewModel
    
    @State private var showCreateHomeSheet = false
    @State private var isLoading = false
    
    @State private var showConfirmLogout = false
    
    @State private var showError: Bool = false
    @State private var toast: Toast?
    
    let homes: FetchedResults<HomeEntity>
        
    var homeList: some View {
        ForEach(homes, id: \.id) { home in
            HStack {
                Text(home.displayName)
                    .font(.body)

                Spacer()
                Image(systemName: sensorViewModel.homeID == home.id ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(.accentColor)
            }
            .tag(home.id!)
            .font(.body)
            .contentShape(Rectangle())
            .onTapGesture {
                if sensorViewModel.homeID == home.id {
                    // nothing
                    //sensorViewModel.homeID = nil
                } else {
                    sensorViewModel.homeID = home.id
                }
            }
            .contextMenu {
                Button {
                    copyToPasteboard(home.id!.uuidString)
                } label: {
                    Label("Copy ID", systemImage: "document.on.clipboard")
                }
                
                if (home.id != sensorViewModel.homeID) {
                    Button(role: .destructive) {
                        if let idx = homes.firstIndex(where: { home == $0 }) {
                            deleteHomes(at: IndexSet(integer: idx))
                        }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .onDelete(perform: deleteHomes)
    }
    
    var body: some View {
        List {
            Section("Server") {
                HStack {
                    Text("ServerURL: ")
                    Spacer()
                    Text(homeViewModel.apiClient?.baseURL.absoluteString ?? "Unknown URL")
                        .truncationMode(.tail)
                        .foregroundStyle(.secondary)
                }
                .disabled(true)
                
                HStack {
                    Spacer()
                    Button("Logout", role: .destructive) {
                        showConfirmLogout = true
                    }.confirmationDialog(
                        "Are you sure you want to logout?",
                        isPresented: $showConfirmLogout,
                        titleVisibility: .visible
                    ) {
                        Button("Logout", role: .destructive) {
                            // reset all values
                            AppGroup.main.userDefaults.setupCompleted = false
                            AppGroup.main.userDefaults.homeID = nil
                            AppGroup.main.userDefaults.serverURL = nil
                            SecureStorageManager.shared.base64LoginToken = nil
                            UserDefaults.standard.selectedTab = 0
                        }
                        Button("Cancel", role: .cancel) {}
                    }
                    Spacer()
                }
            }
            
            Section {
                if showError {
                    ToastView(toast: $toast)
                }
            }
            .listRowBackground(Color.clear)
            
            Section("Homes") {
                homeList
            }
        }
        .task(id: homes.count, priority: .background) {
            await loadHomes()
        }
        .refreshable {
            await loadHomes()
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
        }
        .adaptiveActionButtons {
            AddButton(title: "Add Home") {
                showCreateHomeSheet = true
            }
            .disabled(isLoading)
        }
        .sheet(isPresented: $showCreateHomeSheet) {
            CreateHomeSheet { newHome in
                try await homeViewModel.createHome(newHome)
            }
        }
        //.discardableToast($toast)
    }
    
    // MARK: - API Calls
    
    func executeWithErrorHandling(_ action: @escaping () async throws -> Void) async {
        do {
            try await action()
        } catch {
            toast = Toast(error: error)
        }
    }
    
    func loadHomes() async {
        await executeWithErrorHandling {
            try await homeViewModel.syncFromServer { syncing in
                isLoading = syncing
            }
        }
    }
    
    func deleteHomes(at offsets: IndexSet) {
        let errorCollector = ErrorCollector()
        Task {
            await executeWithErrorHandling {
                for index in offsets {
                    if let id = homes[index].id {
                        guard id != sensorViewModel.homeID else {
                            throw SettingsError.canNotDeleteActiveHome
                        }
                        await errorCollector.perform {
                            try await homeViewModel.deleteHome(id: id)
                        }
                    }
                }
                try errorCollector.throwIfNeeded()
            }
        }
    }
}

