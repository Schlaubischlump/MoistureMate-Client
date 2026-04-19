//
//  Color.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI

fileprivate extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
    
    /// Create a Color from H, S, L in 0...1 range
    init(hue: Double, saturation: Double, lightness: Double) {
        func hue2rgb(p: Double, q: Double, t: Double) -> Double {
            var t = t
            if t < 0 { t += 1 }
            if t > 1 { t -= 1 }
            if t < 1/6 { return p + (q - p) * 6 * t }
            if t < 1/2 { return q }
            if t < 2/3 { return p + (q - p) * (2/3 - t) * 6 }
            return p
        }
        let s = saturation
        let l = lightness
        if s == 0 {
            self.init(.sRGB, red: l, green: l, blue: l, opacity: 1.0)
            return
        }
        let q = l < 0.5 ? l * (1 + s) : (l + s - l * s)
        let p = 2 * l - q
        let r = hue2rgb(p: p, q: q, t: hue + 1/3)
        let g = hue2rgb(p: p, q: q, t: hue)
        let b = hue2rgb(p: p, q: q, t: hue - 1/3)
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

// MARK: - InfinitePalette
struct InfinitePalette {
    /// A small hand-picked categorical palette used first (good distinct colors).
    static let basePalette: [Color] = [
        Color(hex: 0xE53935), // vivid red
        Color(hex: 0xFB8C00), // vivid orange
        Color(hex: 0xFFD600), // bright yellow
        Color(hex: 0x00C853), // vivid green (lime)
        Color(hex: 0x00B0FF), // bright sky blue
        Color(hex: 0x1E88E5), // vivid blue
        Color(hex: 0x304FFE), // indigo
        Color(hex: 0x8E24AA), // magenta / purple
        Color(hex: 0xD81B60), // deep pink
        Color(hex: 0xFF5252), // coral / salmon
        Color(hex: 0x00BFA5), // teal
        Color(hex: 0xF4511E), // deep orange
        Color(hex: 0xC6FF00), // neon lime
        Color(hex: 0xFFD740), // warm amber
        Color(hex: 0x7C4DFF), // electric violet
        Color(hex: 0x00E5FF)  // cyan / aqua
    ]
    
    /// Golden ratio conjugate for hue spacing
    private static let golden: Double = 0.618033988749895
    
    /// Returns a deterministic color for a given index (0..∞).
    /// First uses `basePalette` for the earliest indices, then falls back to generator.
    static func color(for index: Int, seed: UInt64 = 0) -> Color {
        guard index >= 0 else { return .gray }
        if index < basePalette.count { return basePalette[index] }
        return generatedColor(for: index - basePalette.count, seed: seed)
    }
    
    /// Deterministic color for a UUID (maps uuid to an index)
    static func color(for uuid: UUID) -> Color {
        // simple deterministic mapping: hash uuid string to UInt64
        var h: UInt64 = 0xcbf29ce484222325
        let prime: UInt64 = 0x100000001b3
        for byte in uuid.uuidString.utf8 {
            h ^= UInt64(byte)
            h = h &* prime
        }
        // Use low 32 bits as index seed and high 32 bits as seed for color cycle
        let idx = Int((h & 0xFFFFFFFF) % UInt64(Int.max))
        let seed = (h >> 32)
        return color(for: idx, seed: seed)
    }
    
    /// Generator: evenly space hues using golden ratio and cycle sat/lightness to expand variety.
    private static func generatedColor(for generationIndex: Int, seed: UInt64) -> Color {
        let idx = Double(generationIndex)
        
        // startHue offset from seed to diversify UUID-based mapping
        let seedFrac = Double(seed % 1000) / 1000.0
        
        // hue = fract(seedFrac + idx * golden)
        var hue = (seedFrac + idx * golden).truncatingRemainder(dividingBy: 1.0)
        if hue < 0 { hue += 1.0 }
        
        // We'll cycle saturation/lightness every few steps to give more distinct colors
        // pick cycle index from idx to vary S/L: 0,1,2,3...
        let cycle = Int(idx) % 6
        // Example tuned saturation/lightness pairs (vivid)
        let satLightnessPairs: [(Double, Double)] = [
            (0.78, 0.46),
            (0.85, 0.53),
            (0.70, 0.58),
            (0.88, 0.44),
            (0.75, 0.60),
            (0.82, 0.50)
        ]
        let (saturationBase, lightnessBase) = satLightnessPairs[cycle]
        
        // small pseudo-random jitter from generationIndex to avoid repeats
        let jitter = Double((generationIndex * 9301 + 49297) % 233280) / 233280.0 * 0.02 // ±0.02
        let saturation = min(max(saturationBase + (jitter - 0.01), 0.45), 0.95)
        let lightness = min(max(lightnessBase + (jitter - 0.01), 0.35), 0.75)
        
        return Color(hue: hue, saturation: saturation, lightness: lightness)
    }
}
