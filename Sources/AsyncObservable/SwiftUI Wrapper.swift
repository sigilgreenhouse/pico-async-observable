
#if canImport(SwiftUI)
import AsyncObservableCore
import SwiftUI

/**
 Executes a loading operation and updates the containing SwiftUI hierarchy as the loading progresses or concludes.
 
 For example:
 
 ```swift
 struct MyView {
    @AsyncState({
        try await Task.sleep(for: .seconds(2))
        return "Hello, world!"
    }) var greeting
 
    var body: some View {
        Text(greeting ?? "Wait for it…")
    }
 }
 ```
 
 Use the  projected value, to control the load attempt, including to know whether it has restarted, is ongoing, or has failed. Each change will update your view, and is monitorable via `onChange(…)` and similar methods.
 
 ```swift
 if let error = $greeting.attempt.error {
     // …
 }
 ```
 
 The projected value is the `AsyncWrapper` that controls the load operation. Check its documentation for details.
 */
@MainActor
@propertyWrapper
public struct AsyncState<Value: Sendable>: DynamicProperty {
    @State var wrapper: AsyncWrapper<Value>
    
    /// The latest result of the execution, or `nil` if the current attempt has not concluded successfully or if the loading task was cancelled.
    public var wrappedValue: Value? {
        wrapper.wrappedValue
    }
    
    /**
     The `AsyncWrapper` that controls the load operation.
     
     Use this value to monitor the state of the loading, cancel it, or request a reload.
     */
    public var projectedValue: AsyncWrapper<Value> {
        wrapper
    }
    
    /**
     Creates an asynchronous wrapper for the provided load operation.
     */
    public init(_ loadOperation: @escaping @Sendable () async throws -> Value) {
        self._wrapper = State(initialValue: AsyncWrapper(loadOperation))
    }
}
#endif
