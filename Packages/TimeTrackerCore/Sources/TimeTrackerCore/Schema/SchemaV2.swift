import Foundation
import SwiftData

public enum SchemaV2: VersionedSchema {
    public static let versionIdentifier = Schema.Version(2, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [EntryCategory.self, Activity.self, TimeEntry.self]
    }

    @Model
    public final class EntryCategory {
        public var id: UUID = UUID()
        public var name: String = ""
        public var colorHex: String = "#8E8E93"
        public var sortOrder: Int = 0
        public var symbolName: String = "circle.fill"
        public var isArchived: Bool = false
        @Relationship(deleteRule: .nullify, inverse: \TimeEntry.category)
        public var entries: [TimeEntry]? = []
        @Relationship(deleteRule: .nullify, inverse: \Activity.category)
        public var activities: [Activity]? = []

        public init(name: String, colorHex: String, sortOrder: Int) {
            self.name = name
            self.colorHex = colorHex
            self.sortOrder = sortOrder
        }
    }

    @Model
    public final class Activity {
        public var id: UUID = UUID()
        public var name: String = ""
        public var isArchived: Bool = false
        public var category: EntryCategory?
        @Relationship(deleteRule: .nullify, inverse: \TimeEntry.activity)
        public var entries: [TimeEntry]? = []

        public init(name: String, category: EntryCategory?) {
            self.name = name
            self.category = category
        }
    }

    @Model
    public final class TimeEntry {
        public var id: UUID = UUID()
        public var start: Date = Date(timeIntervalSinceReferenceDate: 0)
        public var end: Date?
        public var category: EntryCategory?
        public var activity: Activity?
        public var title: String?
        public var notes: String?

        public init(
            id: UUID = UUID(),
            start: Date,
            end: Date? = nil,
            category: EntryCategory? = nil,
            activity: Activity? = nil,
            title: String? = nil,
            notes: String? = nil
        ) {
            self.id = id
            self.start = start
            self.end = end
            self.category = category
            self.activity = activity
            self.title = title
            self.notes = notes
        }
    }
}

enum StoreMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)] }
}
