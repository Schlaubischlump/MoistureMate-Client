//
//  Date + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 19.08.25.
//

import Foundation

extension Date {
    func startOfHour() -> Date {
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour], from: self)
        return Calendar.current.date(from: comps)!
    }

    func startOfDay() -> Date {
        Calendar.current.startOfDay(for: self)
    }

    func startOfWeek() -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: self)?.start ?? self
    }
    
    /*func startOfQuarterDay() -> Date {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: self)
        let quarter = hour / 6
        let comps = calendar.dateComponents([.year, .month, .day], from: self)
        guard let base = calendar.date(from: comps) else { return self }
        return calendar.date(bySettingHour: quarter * 6, minute: 0, second: 0, of: base) ?? self
    }*/
    
    func bucketed(to interval: TimeInterval) -> Date {
        Date(timeIntervalSince1970: floor(self.timeIntervalSince1970 / interval) * interval)
    }
}

extension DateInterval {
    func label(for range: TimeRange) -> String {
        let df = DateFormatter()
        switch range {
        case .day:
            df.dateStyle = .medium
            return df.string(from: self.start)
        case .week:
            df.dateStyle = .medium
            return "\(df.string(from: self.start)) – \(df.string(from: self.end.addingTimeInterval(-1)))"
        case .month:
            df.dateFormat = "MMMM yyyy"
            return df.string(from: self.start)
        case .year:
            df.dateFormat = "yyyy"
            return df.string(from: self.start)
        }
    }
}
