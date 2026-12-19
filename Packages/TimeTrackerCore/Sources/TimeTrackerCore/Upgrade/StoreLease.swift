import Darwin
import Foundation

/// Held as long as a TimeStore is open to keep two v2 processes from opening the same generation.
final class StoreLease {
    private let descriptor: Int32

    init(directory: URL) throws {
        let lock = directory.appendingPathComponent(".store.lock")
        let descriptor = open(lock.path, O_CREAT | O_RDWR | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { throw UpgradeError.upgradeLock }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            close(descriptor)
            throw UpgradeError.upgradeLock
        }
        self.descriptor = descriptor
    }

    deinit { close(descriptor) }
}
