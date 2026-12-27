import CoreData
import Foundation
import SwiftData

/// Whether a store file was written by a given schema, read from the store's own metadata without opening a
/// `ModelContainer` on it (E01A-REQ-07). SQLite may use the WAL index of a writable directory.
public struct SchemaCompatibility: Sendable, Equatable {
    /// `true` when every entity version hash in the store equals the schema's (OQ-4 "checksum match").
    public let matches: Bool
    /// Entity name → base64 version hash, as recorded in the store.
    public let storeHashes: [String: String]
    /// Entity name → base64 version hash, computed from the schema.
    public let modelHashes: [String: String]
}

public enum StoreMetadataError: Error, Equatable {
    case unreadable(String)
    case schemaHasNoModel
}

public enum StoreMetadata {
    public static func compatibility(
        of storeURL: URL,
        with schema: any VersionedSchema.Type
    ) throws(StoreMetadataError) -> SchemaCompatibility {
        let metadata: [String: Any]
        do {
            metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(
                type: .sqlite, at: storeURL, options: [NSReadOnlyPersistentStoreOption: true]
            )
        } catch {
            throw .unreadable(String(describing: error))
        }
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: schema.models) else {
            throw .schemaHasNoModel
        }
        let stored = (metadata[NSStoreModelVersionHashesKey] as? [String: Data]) ?? [:]
        return SchemaCompatibility(
            matches: model.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata),
            storeHashes: stored.mapValues { $0.base64EncodedString() },
            modelHashes: model.entityVersionHashesByName.mapValues { $0.base64EncodedString() }
        )
    }
}
