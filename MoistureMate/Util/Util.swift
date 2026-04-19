//
//  Util.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI

func copyToPasteboard(_ text: String) {
    UIPasteboard.general.string = text
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
}

func absoluteHumidity(temperature: Double, relativeHumidity: Double) -> Double {
    // Saturation vapor pressure (hPa)
    let es = 6.112 * exp((17.67 * temperature) / (temperature + 243.5))
    // Actual vapor pressure (hPa)
    let e = es * (relativeHumidity / 100.0)
    // Absolute humidity (g/m³)
    return 216.7 * e / (temperature + 273.15)
}

func basicAuthenticationToken(username: String, password: String) -> String? {
    let loginString = "\(username):\(password)"
    if let loginData = loginString.data(using: .utf8) {
        let base64Login = loginData.base64EncodedString()
        return base64Login
    }
    return nil
}
