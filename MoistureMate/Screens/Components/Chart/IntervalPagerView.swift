//
//  IntervalPagerView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.08.25.
//
import SwiftUI

struct IntervalPagerView: View {
    @Binding var currentInterval: DateInterval
    @Binding var selectedDateRange: TimeRange
    
    @State private var showCalendarPicker = false
    @State private var tempSelectedDate = Date()
    
    var body: some View {
        HStack {
            Button {
                withAnimation(.easeInOut) {
                    currentInterval = selectedDateRange.move(currentInterval, by: -1)
                }
            } label: {
                Image(systemName: "chevron.left")
            }

            Spacer()

            Text(currentInterval.label(for: selectedDateRange))
                .font(.headline)
                .onTapGesture {
                    tempSelectedDate = currentInterval.start
                    showCalendarPicker = true
                }

            Spacer()

            // Next interval
            Button {
                withAnimation(.easeInOut) {
                    currentInterval = selectedDateRange.move(currentInterval, by: 1)
                }
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .buttonStyle(.borderless)
        .padding(.horizontal)
        .sheet(isPresented: $showCalendarPicker) {
            calendarPickerSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }
    
    // MARK: - Calendar Picker Sheet
    private var calendarPickerSheet: some View {
        NavigationView {
            VStack {
                switch selectedDateRange {
                case .day:
                    // Normal calendar
                    DatePicker(
                        "Select Day",
                        selection: $tempSelectedDate,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                    .padding()

                case .week:
                    // Still pick a day, but we’ll align to the week
                    DatePicker(
                        "Select Week (pick any day)",
                        selection: $tempSelectedDate,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.graphical)
                    .padding()
                    //Text("The week containing this date will be used")
                    //    .font(.footnote)
                    //    .foregroundColor(.secondary)
                case .month:
                    Spacer()
                    MonthYearPicker(selectedDate: $tempSelectedDate, components: [.month, .year])
                case .year:
                    Spacer()
                    MonthYearPicker(selectedDate: $tempSelectedDate, components: [.year])
                }
                
                Spacer()
            }
            .navigationTitle("Select \(selectedDateRange.label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        currentInterval = selectedDateRange.interval(containing: tempSelectedDate)
                        showCalendarPicker = false
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showCalendarPicker = false
                    }
                }
            }
        }
    }
}

enum DateComponent: CaseIterable {
    case month, year
}

/// A month+year picker for month granularity
fileprivate struct MonthYearPicker: View {
    @Binding var selectedDate: Date
    let components: [DateComponent] // which components to show
    
    private let years = Array(2000...2100)
    private let months = Calendar.current.monthSymbols
    private let calendar = Calendar.current
    
    private var selectedMonth: Int {
        calendar.component(.month, from: selectedDate)
    }
    
    private var selectedYear: Int {
        calendar.component(.year, from: selectedDate)
    }
    
    var body: some View {
        HStack {
            if components.contains(.month) {
                // Month picker
                Picker("Month", selection: Binding(
                    get: { selectedMonth },
                    set: { newMonth in
                        let year = components.contains(.year) ? selectedYear : 1
                        if let date = calendar.date(from: DateComponents(year: year, month: newMonth, day: 1)) {
                            selectedDate = date
                        }
                    }
                )) {
                    ForEach(1...12, id: \.self) { month in
                        Text(months[month - 1]).tag(month)
                    }
                }
                .pickerStyle(.wheel)
            }
            
            if components.contains(.year) {
                // Year picker
                Picker("Year", selection: Binding(
                    get: { selectedYear },
                    set: { newYear in
                        let month = components.contains(.month) ? selectedMonth : 1
                        if let date = calendar.date(from: DateComponents(year: newYear, month: month, day: 1)) {
                            selectedDate = date
                        }
                    }
                )) {
                    ForEach(years, id: \.self) { year in
                        Text(String(year)).tag(year)
                    }
                }
                .pickerStyle(.wheel)
            }
        }
    }
}
