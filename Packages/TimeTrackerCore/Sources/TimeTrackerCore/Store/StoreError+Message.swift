import Foundation

extension StoreError {
    /// Text for the person using the app (shown in the palette and the Journal).
    public var message: String {
        switch self {
        case .emptyName: "Enter a name."
        case .duplicateName: "That name already exists."
        case .categoryHasEntries: "The category has entries. Move them to another category first."
        case .startInFuture: "The start can't be in the future."
        case .endInFuture: "The end can't be in the future."
        case .missingEnd: "Set an end time."
        case .endBeforeStart: "The end is before the start."
        case .overlap(let ids): "Overlaps other entries: \(ids.count)."
        case .noRunningTimer: "No timer is running."
        case .notFound: "Entry not found."
        case .noCategory: "Add a category first: Categories ⌘3."
        case .categoryNotFound: "The category no longer exists. Pick another one."
        case .saveFailed(let reason): "Couldn't save: \(reason)"
        }
    }
}
