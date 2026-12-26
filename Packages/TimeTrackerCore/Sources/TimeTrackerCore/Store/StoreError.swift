import Foundation

public enum StoreError: Error, Equatable {
    case emptyName
    case duplicateName
    case categoryHasEntries
    case startInFuture
    case endInFuture
    case missingEnd
    case endBeforeStart
    case overlap([UUID])
    case noRunningTimer
    case notFound
    /// A draft without a category: there is none yet, or all are archived.
    case noCategory
    /// The draft's category was deleted while the composer was open.
    case categoryNotFound
    case saveFailed(String)
}
