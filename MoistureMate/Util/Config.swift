//
//  Config.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//

import SwiftUI

let useLiquidClass: Bool =
    if #available(iOS 26, *) {
        true
    } else {
        false
    }


#if targetEnvironment(macCatalyst)
let disclosurePadding = 5.0
#else
let disclosurePadding = 0.0
#endif
