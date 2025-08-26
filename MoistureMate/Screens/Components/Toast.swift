//
//  Toast.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import SwiftUI
import Combine

struct Toast: Equatable {
    let style: Style
    let message: String
    var duration: Double
    
    // Ignore errors about cancelation
    static let prohibitedErrors: [Int] = [NSURLErrorCancelled, NSUserCancelledError]
    
    init?(error: Error, duration: Double = 10) {
        guard !Toast.prohibitedErrors.contains((error as NSError).code) else { return nil }
        self = .init(style: .error, message: error.localizedDescription)
    }
    
    init(style: Style, message: String, duration: Double = 10) {
        self.style = style
        self.message = message
        self.duration = duration
    }
    
    enum Style {
        case error
        case warning
        case success
        case info
        
        var themeColor: Color {
            switch self {
            case .error:    .red
            case .warning:  .orange
            case .info:     .blue
            case .success:  .green
            }
        }

        var iconFileName: String {
            switch self {
            case .info:     "info.circle.fill"
            case .warning:  "exclamationmark.triangle.fill"
            case .success:  "checkmark.circle.fill"
            case .error:    "xmark.circle.fill"
            }
        }
    }
}

struct ToastView: View {
    @Binding var toast: Toast?
    @State private var timerCancellable: AnyCancellable?
    
    func messageBoxView(toast: Toast, onCancelTapped: @escaping (() -> Void)) -> some View {
      HStack(alignment: .center, spacing: 12) {
          Image(systemName: toast.style.iconFileName)
              .foregroundColor(toast.style.themeColor)
          Text(toast.message)
              .font(.caption)
              .foregroundColor(.primary)
        
          Spacer(minLength: 10)
        
          Button {
              onCancelTapped()
          } label: {
              Image(systemName: "xmark")
                  .foregroundColor(toast.style.themeColor)
          }
          .buttonStyle(.borderless)
      }
      .padding()
      .frame(minWidth: 0, maxWidth: .infinity)
      .background(toast.style.themeColor.opacity(0.2))
      .cornerRadius(8.0)
      .overlay(
        RoundedRectangle(cornerRadius: 8.0)
            .stroke(toast.style.themeColor, lineWidth: 2)
            .opacity(0.6)
      )
      //.padding(.horizontal, 16)
    }
    
    var body: some View {
        if let toast {
            messageBoxView(toast: toast) {
                cancelTimer()
                withAnimation {
                    self.toast = nil
                }
            }
            .onAppear {
                startTimer()
            }
            .onDisappear {
                cancelTimer()
            }
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
    
    private func startTimer() {
        cancelTimer()
        
        guard let toast else { return }
        
        timerCancellable = Timer
            .publish(every: toast.duration, on: .main, in: .common)
            .autoconnect()
            .sink { _ in
                withAnimation {
                    self.toast = nil
                }
                cancelTimer()
            }
    }

    private func cancelTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }
}
