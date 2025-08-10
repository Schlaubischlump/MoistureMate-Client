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
    @State private var isSyncing = false
    
    @State private var showConfirmLogout = false
    
    @State private var toast: Toast?
        
    var homeList: some View {
        ForEach(homeViewModel.homes, id: \.id) { home in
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
                    sensorViewModel.homeID = nil
                } else {
                    sensorViewModel.homeID = home.id
                }
            }
            .contextMenu {
                Button(role: .destructive) {
                    if let idx = homeViewModel.homes.firstIndex(where: { home == $0 }) {
                        deleteHomes(at: IndexSet(integer: idx))
                    }
                } label: {
                    Label("Delete", systemImage: "trash")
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
                            UserDefaults.standard.setupCompleted = false
                            UserDefaults.standard.selectedTab = 0
                            UserDefaults.standard.homeID = nil
                            UserDefaults.standard.serverURL = nil
                        }
                        Button("Cancel", role: .cancel) {}
                    }
                    Spacer()
                }
            }
            
            Section {
                if toast != nil {
                    ToastView(toast: $toast)
                }
            }
            .listRowBackground(Color.clear)
            
            Section("Homes") {
                homeList
            }
        }
        .onAppear {
            Task.detached(priority: .background) {
                await loadHomes()
            }
        }
        .refreshable {
            await loadHomes()
        }
        .adaptiveActionButtons {
            AddButton(title: "Add Home") {
                showCreateHomeSheet = true
            }
            .disabled(isSyncing)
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
            toast = Toast(style: .error, message: error.localizedDescription)
        }
    }
    
    func loadHomes() async {
        await MainActor.run {
            isSyncing = true
        }
        await executeWithErrorHandling(homeViewModel.syncFromServer)
        await MainActor.run {
            isSyncing = false
        }
    }
    
    func deleteHomes(at offsets: IndexSet) {
        let errorCollector = ErrorCollector()
        Task {
            await executeWithErrorHandling {
                for index in offsets {
                    if let id = homeViewModel.homes[index].id {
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

