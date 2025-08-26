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
