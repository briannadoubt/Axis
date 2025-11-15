import Foundation

public enum InputRemapperError: Error, LocalizedError {
    case alreadyListening
    case timeout
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .alreadyListening:
            return "Remapper is already listening for input."
        case .timeout:
            return "No input was received before the timeout elapsed."
        case .cancelled:
            return "Listening was cancelled."
        }
    }
}

public final class InputRemapper<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private let router: InputRouter<Action, Axis>
    private var tapID: UUID?
    private var timeoutWorkItem: DispatchWorkItem?
    private let queue = DispatchQueue(label: "Axis.InputRemapper")
    private let lock = NSLock()

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    public func listenForNextInput(
        timeout: TimeInterval? = 5,
        completion: @escaping (Result<InputTrigger, Error>) -> Void
    ) throws {
        try lock.withLock {
            guard tapID == nil else { throw InputRemapperError.alreadyListening }
            tapID = router.addEventTap { [weak self] event in
                self?.handle(event: event, completion: completion)
            }
            if let timeout {
                let workItem = DispatchWorkItem { [weak self] in
                    self?.finishListening(result: .failure(InputRemapperError.timeout), completion: completion)
                }
                timeoutWorkItem = workItem
                queue.asyncAfter(deadline: .now() + timeout, execute: workItem)
            }
        }
    }

    public func cancel(completion: ((Result<InputTrigger, Error>) -> Void)? = nil) {
        finishListening(result: .failure(InputRemapperError.cancelled), completion: completion)
    }

    private func handle(event: InputEvent, completion: @escaping (Result<InputTrigger, Error>) -> Void) {
        let trigger = InputTrigger(
            element: event.elementID,
            kind: event.kind,
            threshold: event.value.scalar,
            comparison: .greaterThanOrEqual
        )
        finishListening(result: .success(trigger), completion: completion)
    }

    private func finishListening(
        result: Result<InputTrigger, Error>,
        completion: ((Result<InputTrigger, Error>) -> Void)?
    ) {
        lock.withLock {
            guard let tapID else { return }
            router.removeEventTap(tapID)
            self.tapID = nil
            timeoutWorkItem?.cancel()
            timeoutWorkItem = nil
        }
        completion?(result)
    }
 }

private extension InputEvent {
    var kind: InputTrigger.Kind {
        switch value {
        case .axis:
            return .axis
        case .button:
            return .button
        }
    }
}

private extension NSLock {
    func withLock<T>(_ work: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try work()
    }
}
