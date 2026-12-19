import Testing

extension Testing.Tag {
    /// Tests that touch real SQLite files in a temporary directory (AD-18 tier 2 and 3).
    @Testing.Tag static var disk: Self
}
