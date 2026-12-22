import TimeTrackerCore

/// What the error strip shows for a failed save. Pure, so tests can pin it.
/// An overlap has no "Save anyway": the composer offers Trim and keeps ⌘↩ disabled (EXPERIENCE.md).
enum EntryProblem {
    static func message(_ error: StoreError) -> String { error.message }
}
