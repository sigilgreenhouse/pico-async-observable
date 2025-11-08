
import Observation
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/**
 Executes a loading operation and updates its state in a way visible to Observation clients as the loading progresses or concludes.
 
 For example:
 
 ```swift
 @AsyncWrapper({
     try await Task.sleep(for: .seconds(2))
     return "Hello, world!"
 }) var greeting
 
 let values = Observations { greeting }
 for await value in values {
    if let value {
        print(value)
    } else {
        print("Wait for it…")
    }
 }
 // Prints:
 //  Wait for it…
 //  Hello, world!  [after a few seconds]
 ```
 
 Use the API on this type, accessible through its projected value, to control the load attempt, including to know whether it has restarted, is ongoing, or has failed. Each change will invoke a new observation callback.
 
 ```swift
 if let error = $greeting.attempt.error {
     // …
 }
 ```
 
 */
@Observable
@MainActor
@propertyWrapper
public final class AsyncWrapper<Value: Sendable> {
    /**
     Information about the current attempt.
     
     The identifier for an attempt will change to a distinct value each time the wrapper cancels a previous attempt, or begins to reload.
     */
    private(set) public var attempt = Attempt(isLoading: false)
    public struct Attempt: Sendable, Identifiable {
        /// The identifier for the current attempt.
        ///
        /// All identifiers of different attempts are distinct.
        public var id: ID = .init()
        
        /// An identifier for an ``AsyncWrapper/Attempt``.
        ///
        /// Identifiers for each attempt are distinct.
        public struct ID: Sendable, Hashable {
            let actualValue = UUID()
        }
        
        /// Whether the load operation is ongoing or not.
        public var isLoading: Bool
        
        /// The result of this attempt, if it has concluded.
        ///
        /// This matches the last return value or thrown error from the load operation, if it wasn't canceled in the meantime.
        public var result: Result<Value, any Error>?
        
        /// The error for this attempt, if any and if it has concluded.
        ///
        /// This is the same as examining the failure case of the ``result`` value.
        public var error: (any Error)? {
            if case .failure(let error) = result {
                return error
            } else {
                return nil
            }
        }
    }
    
    /// The result of the latest load operation, if it has concluded without throwing an error being canceled.
    ///
    /// This value will be `nil` if a load operation is ongoing, has failed, or was canceled.
    public var wrappedValue: Value? {
        try? attempt.result?.get()
    }
    
    let loadOperation: @Sendable () async throws -> Value
    
    /**
     Creates an asynchronous wrapper for the provided load operation.
     */
    public init(_ loadOperation: @escaping @Sendable () async throws -> Value) {
        self.loadOperation = loadOperation
        reload()
    }
    
    @ObservationIgnored var reloadTask: Task<Void, Never>?
    
    /// Attempts again to perform the load operation.
    ///
    /// When invoked, any ongoing load operations' tasks will be canceled and the ``attempt`` will be reset. Its ``Attempt/id`` will change.
    public func reload() {
        reloadTask?.cancel()
        
        self.attempt = .init(isLoading: true)
        let id = self.attempt.id
        let loadOperation = self.loadOperation
        
        reloadTask = Task { [weak self] in
            let result = await Result { try await loadOperation() }
            self?.receive(result: result, for: id)
        }
    }
    
    private func receive(result: Result<Value, any Error>, for id: Attempt.ID) {
        if attempt.id == id {
            attempt.result = result
            attempt.isLoading = false
        }
        
        reloadTask = nil
    }
    
    /// Cancels the ongoing load operation, if there is one.
    ///
    /// When invoked, any ongoing load operations' tasks will be canceled. If an attempt was ongoing, a new ``attempt`` will be reported, with a new ``Attempt/id``, but its ``Attempt/isLoading`` value will remain `false` and will not progress.
    ///
    /// To also reattempt the operation, invoke the ``reload()`` method.
    public func cancel() {
        if reloadTask != nil {
            reloadTask?.cancel()
            reloadTask = nil
            
            attempt = .init(isLoading: false)
        }
    }
}
