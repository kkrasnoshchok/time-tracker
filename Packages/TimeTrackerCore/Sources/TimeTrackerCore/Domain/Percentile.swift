/// The statistic of the OKR-2 and OKR-5 method (AD-19): nearest-rank percentile, the value at rank
/// ceil(p / 100 * n) of the sorted samples.
public enum Percentile {
    public static func nearestRank(_ percent: Double, of samples: [Double]) -> Double? {
        guard !samples.isEmpty else { return nil }
        let sorted = samples.sorted()
        let rank = Int((percent / 100 * Double(sorted.count)).rounded(.up))
        return sorted[min(max(rank, 1), sorted.count) - 1]
    }
}
