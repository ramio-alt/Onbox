import Testing
import OnboxCore

@Test func usableOrangeAndBriefDips() {
    var trend = PressureTrend()
    for i in 0...120 {
        trend.record(.warning, rate: i > 111 ? 30 : 50, at: .seconds(i))
        #expect(!trend.slowed)
    }
    trend.record(.warning,rate:50,at:.seconds(121))
    #expect(!trend.slowed)
}

@Test func slowerDuringPersistentPressureOnly() {
    var trend = PressureTrend()
    for i in 0...60 {
        trend.record(.warning,rate:i < 5 ? 50 : 40,at:.seconds(i))
        #expect(trend.slowed == (i == 60))
    }
    trend.record(.critical,rate:30,at:.seconds(61))
    #expect(!trend.slowed)
    for i in 62...140 {
        trend.record(.nominal,rate:25,at:.seconds(i))
        #expect(!trend.slowed)
    }
}

@Test func pressureEvidenceExpiresAcrossMissingMeasurements() {
    var trend = PressureTrend()
    for i in 0...40 {
        trend.record(.warning,rate:i < 5 ? 50 : 35,at:.seconds(i*2))
    }
    #expect(trend.slowed)
    trend.record(.warning,rate:nil,at:.seconds(82))
    #expect(!trend.slowed)
    trend.record(.warning,rate:35,at:.seconds(84))
    #expect(!trend.slowed)
    for i in 100...180 {
        trend.record(.warning,rate:35,at:.seconds(i))
        #expect(!trend.slowed)
    }
}
