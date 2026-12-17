/// Display only. Compare readings from one generation, without retaining requests.
public struct PressureTrend: Sendable {
    private var start: Duration?
    private var previous: Duration?
    private var slowSince: Duration?
    private var reference = [Double]()
    public private(set) var slowed = false
    public init() {}

    public mutating func record(_ pressure: MacResources.Pressure, rate: Double?, at now: Duration) {
        if let previous, now <= previous || now - previous > .seconds(5) { self = Self() }
        previous = now
        slowed = false
        if pressure == .warning {
            if start == nil { start = now }
        } else {
            start = nil
            slowSince = nil
        }
        guard let rate, rate.isFinite, rate > 0 else {
            slowSince = nil
            return
        }
        if reference.count < 5 {
            reference.append(rate)
            return
        }
        guard let start, rate <= reference.sorted()[2] * 0.8 else {
            slowSince = nil
            return
        }
        let since = slowSince ?? now
        slowSince = since
        slowed = now - start >= .seconds(60) && now - since >= .seconds(10)
    }
}
