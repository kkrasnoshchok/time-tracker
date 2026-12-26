import Foundation
import Testing
import TimeTrackerCore
@testable import TimeTracker

struct EntryProblemTests {
    @Test func messageIsTheCoreMessage() {
        #expect(EntryProblem.message(.endBeforeStart) == StoreError.endBeforeStart.message)
    }
}
