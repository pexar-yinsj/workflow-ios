//
//  LXBaseViewModel.swift
//  workflow-ios
//
//  Created by Lexar on 2025/4/17.
//

import Foundation
import Combine

/// Base class for all ViewModels
class LXBaseViewModel {
    
    // MARK: - Properties
    @Published var isLoading: Bool = false        // 加载状态
    @Published var errorMessage: String?         // 错误信息
    
    private var cancellables: Set<AnyCancellable> = [] // Combine 订阅管理

    // MARK: - Initializer
    init() {
        initialize()
    }

    deinit {
        dispose()
    }

    // MARK: - Methods to Override
    /// Subclasses override this for custom initialization
    func initialize() {
        // Default implementation
    }
    
    /// Subclasses override this to handle resource cleanup
    func dispose() {
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
    }

    // MARK: - State Management
    /// Start loading state
    func startLoading() {
        isLoading = true
    }
    
    /// Stop loading state
    func stopLoading() {
        isLoading = false
    }

    /// Handle errors and update error state
    func handleError(_ error: Error) {
        errorMessage = error.localizedDescription
        log("Error: \(error.localizedDescription)", level: .error)
    }

    // MARK: - Binding Helpers
    /// Bind a publisher to a closure
    func bind<T>(
        _ publisher: Published<T>.Publisher,
        to closure: @escaping (T) -> Void
    ) {
        publisher
            .receive(on: DispatchQueue.main)
            .sink(receiveValue: closure)
            .store(in: &cancellables)
    }

    // MARK: - Networking Helpers
    /// Perform a network request with common handling
    func performRequest<T>(
        _ request: @escaping () async throws -> T,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        startLoading()
        Task {
            do {
                let result = try await request()
                DispatchQueue.main.async {
                    self.stopLoading()
                    completion(.success(result))
                }
            } catch {
                DispatchQueue.main.async {
                    self.stopLoading()
                    self.handleError(error)
                    completion(.failure(error))
                }
            }
        }
    }

    // MARK: - Logging
    enum LogLevel {
        case debug, info, warning, error
    }

    /// Log messages with level
    func log(_ message: String, level: LogLevel = .debug) {
        let prefix: String
        switch level {
        case .debug: prefix = "[DEBUG]"
        case .info: prefix = "[INFO]"
        case .warning: prefix = "[WARNING]"
        case .error: prefix = "[ERROR]"
        }
        print("\(prefix) \(type(of: self)): \(message)")
    }
}
