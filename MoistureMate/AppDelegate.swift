//
//  AppDelegate.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import UIKit
import UserNotifications
import OSLog

#if targetEnvironment(macCatalyst)
let platform = "macOS"
#else
// UIDevice.current.systemName reports iPad for catalyst.
let platform = UIDevice.current.systemName
#endif

let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "unknown"


class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenParts = deviceToken.map { String(format: "%02.2hhx", $0) }
        let token = tokenParts.joined()

        Log.apn?.info("Device Token: \(token, privacy: .public)")

        // Cache token locally
        let savedToken = UserDefaults.standard.deviceToken
        if savedToken != token {
            AppGroup.main.userDefaults.deviceToken = token
            if let serverURL = AppGroup.main.userDefaults.serverURL,
               let base64LoginToken = SecureStorageManager.shared.base64LoginToken
            {
                let client = APIClient(serverURL: serverURL, base64LoginToken: base64LoginToken)
                let payload = ApnDeviceDTO(
                    token: token,
                    platform: platform,
                    appVersion: appVersion
                )
                Task {
                    try await client.sendApnDevice(payload)
                }
            } else {
                Log.apn?.info("Server not setup.")
            }
        } else {
            Log.apn?.info("Device token unchanged, no need to resend.")
        }
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        Log.apn?.error("Failed to register for remote notifications: \(error.localizedDescription)")
    }
}
