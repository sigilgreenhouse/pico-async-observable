
extension Result {
    /// Captures the result of a failable asynchronous operation as a   Result` value.
    public init(async operation: @Sendable () async throws(Failure) -> Success) async {
        do {
            self = .success(try await operation())
        } catch {
            self = .failure(error)
        }
    }
}
