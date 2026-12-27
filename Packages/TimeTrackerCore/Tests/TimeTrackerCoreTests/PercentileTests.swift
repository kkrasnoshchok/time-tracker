import Testing
@testable import TimeTrackerCore

/// The statistic of the AD-19 method: nearest-rank percentile.
struct PercentileTests {
    @Test func p95OfFiftySamplesIsTheFortyEighthValue() {
        let samples = (1...50).map(Double.init).shuffled()
        #expect(Percentile.nearestRank(95, of: samples) == 48)
    }

    @Test func medianAndSingleSample() {
        #expect(Percentile.nearestRank(50, of: [3, 1, 2]) == 2)
        #expect(Percentile.nearestRank(95, of: [7]) == 7)
    }

    @Test func emptySamplesHaveNoPercentile() {
        #expect(Percentile.nearestRank(95, of: []) == nil)
    }
}
