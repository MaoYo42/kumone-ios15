import Foundation
import os

/// Drop-in iOS 15-compatible replacement for `OSAllocatedUnfairLock<State>`.
final class KumoneUnfairLock<State>: @unchecked Sendable {
    private let lockPtr: UnsafeMutablePointer<os_unfair_lock_s>
    private var state: State

    init(initialState: State) {
        self.lockPtr = .allocate(capacity: 1)
        self.lockPtr.initialize(to: os_unfair_lock_s())
        self.state = initialState
    }

    deinit {
        lockPtr.deinitialize(count: 1)
        lockPtr.deallocate()
    }

    @discardableResult
    func withLock<R>(_ body: (inout State) throws -> R) rethrows -> R {
        os_unfair_lock_lock(lockPtr)
        defer { os_unfair_lock_unlock(lockPtr) }
        return try body(&state)
    }

    @discardableResult
    func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R {
        os_unfair_lock_lock(lockPtr)
        defer { os_unfair_lock_unlock(lockPtr) }
        return try body(&state)
    }
}

extension Task where Success == Never, Failure == Never {
    static func kumoneSleep(seconds: Double) async throws {
        let clamped = max(0, seconds)
        try await Task.sleep(nanoseconds: UInt64(clamped * 1_000_000_000))
    }

    static func kumoneSleep(milliseconds: Double) async throws {
        let clamped = max(0, milliseconds)
        try await Task.sleep(nanoseconds: UInt64(clamped * 1_000_000))
    }
}

/// Monotonic wall-clock seconds (iOS 15-safe alternative to ContinuousClock.now).
@inline(__always)
func kumoneMonotonicNow() -> TimeInterval {
    ProcessInfo.processInfo.systemUptime
}
