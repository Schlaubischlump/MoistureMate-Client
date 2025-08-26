//
//  ServerSetupView.swift
//  MoistureMate
//
//  Created by David Klopp on 26.07.25.
//
import SwiftUI

struct ServerSetupView: View {
    @Binding var serverURL: URL?
    var onFinish: (() -> Void)?

    @State private var serverString: String = ""
    @State private var isChecking: Bool = false
    @State private var toast: Toast? = nil
    
    var body: some View {
        VStack {
            HStack {
                Text("Connect to your server")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding([.leading, .trailing])
                Spacer()
            }
            
            TextField("", text: $serverString, prompt: Text("http://www.example.com"))
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .padding()
                .customStyle(.roundedBorder("Server URL"))
                .padding()
            
            if toast != nil {
                ToastView(toast: $toast)
                    .padding(.horizontal, 16)
            }
            
            Spacer()
            
            NextButton(title: "Next", isDisabled: serverString.isEmpty, isLoading: isChecking) {
                testServerConnection()
            }.padding()
        }
        .onAppear {
            if let serverURL, serverURL.absoluteString != serverString {
                serverString = serverURL.absoluteString
            }
        }
        .onChange(of: serverURL) { url in
            if let url, url.absoluteString != serverString {
                serverString = url.absoluteString
            }
        }
        .navigationTitle("Set Up Server")
        .background(Color(.systemGroupedBackground))
        .scrollBounceBehavior(.basedOnSize)
    }
    
    private func sanitizedURL(urlString: String) -> URL? {
        var urlString = serverString.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasScheme = urlString.lowercased().hasPrefix("http://") || urlString.lowercased().hasPrefix("https://")
        if !hasScheme {
            urlString = "http://\(urlString)"
        }
        // Remove trailing slashes from host if present
        urlString = urlString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return URL(string: urlString)
    }

    private func testServerConnection() {
        isChecking = true

        guard !serverString.isEmpty else {
            toast = Toast(style: .error, message: "Please enter both URL and port")
            isChecking = false
            return
        }

        guard let url = sanitizedURL(urlString: serverString) else {
            toast = Toast(style: .error, message: "Invalid URL")
            isChecking = false
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 5

        URLSession.shared.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    toast = Toast(error: error)
                } else if let httpResponse = response as? HTTPURLResponse,
                          (200..<300).contains(httpResponse.statusCode) {
                    serverURL = url
                    onFinish?()
                } else {
                    toast = Toast(style: .error, message: "Unexpected server response")
                }
                isChecking = false
            }
        }.resume()
    }
}
