import Foundation

public struct VelocityTracker {
    private let baseDetentDistance: Double
    private let maxDetentDistance: Double
    private let velocityScale: Double

    private var accumulatedDistance: Double = 0
    private var lastEventTime: TimeInterval?

    public init(baseDetentDistance: Double = 8.0, maxDetentDistance: Double = 32.0, velocityScale: Double = 40.0) {
        self.baseDetentDistance = baseDetentDistance
        self.maxDetentDistance = maxDetentDistance
        self.velocityScale = velocityScale
    }

    /// Feed a scroll delta (points) at a given timestamp (seconds).
    /// Returns the number of detent crossings triggered by this delta.
    public mutating func addScrollDelta(_ delta: Double, at timestamp: TimeInterval) -> Int {
        let absDelta = abs(delta)
        guard absDelta > 0 else { return 0 }

        let velocity: Double
        if let last = lastEventTime, timestamp > last {
            velocity = absDelta / (timestamp - last)
        } else {
            velocity = 0
        }
        lastEventTime = timestamp

        let detentDistance = min(maxDetentDistance, baseDetentDistance + velocity / velocityScale)

        accumulatedDistance += absDelta
        var crossings = 0
        while accumulatedDistance >= detentDistance {
            accumulatedDistance -= detentDistance
            crossings += 1
        }
        return crossings
    }

    public mutating func reset() {
        accumulatedDistance = 0
        lastEventTime = nil
    }
}
