import Synchronization

/// Samples on their way from the audio thread to a recording. One thread calls `write`, and one thread at a time calls `read` and `skip`. None of them allocates or waits.
public final class SampleQueue: @unchecked Sendable {
    private let capacity: Int
    private let slots: UnsafeMutablePointer<Float>
    private let written = Atomic<Int>(0)
    private let taken = Atomic<Int>(0)

    public init(capacity: Int) {
        self.capacity = capacity
        slots = .allocate(capacity: capacity)
        slots.initialize(repeating: 0, count: capacity)
    }

    deinit { slots.deallocate() }

    /// Number of samples in the queue.
    public var count: Int { written.load(ordering: .acquiring) - taken.load(ordering: .acquiring) }

    /// Room for more samples. A sample that comes when it is 0 is dropped.
    public var room: Int { capacity - count }

    /// A full queue drops the sample.
    public func write(_ sample: Float) {
        let index = written.load(ordering: .relaxed)
        guard index - taken.load(ordering: .acquiring) < capacity else { return }
        slots[index % capacity] = sample
        written.store(index + 1, ordering: .releasing)
    }

    /// Copies the oldest samples, `count` at most, to `target`, and returns their number.
    public func read(into target: UnsafeMutablePointer<Float>, count: Int) -> Int {
        let start = taken.load(ordering: .relaxed)
        let available = min(written.load(ordering: .acquiring) - start, count)
        for i in 0..<available { target[i] = slots[(start + i) % capacity] }
        taken.store(start + available, ordering: .releasing)
        return available
    }

    /// Drops the samples in the queue, so the next `read` starts with the next sample.
    public func skip() {
        taken.store(written.load(ordering: .acquiring), ordering: .releasing)
    }
}
