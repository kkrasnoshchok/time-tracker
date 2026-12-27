import Darwin
import Foundation
import TimeTrackerCore

@main
enum TimeTrackerInstaller {
    @MainActor
    static func main() {
        do {
            let args = CommandLine.arguments
            if args.count == 6, args[1] == "snapshot", let build = Int(args[5]) {
                let store = URL(fileURLWithPath: args[2])
                let destination = URL(fileURLWithPath: args[3], isDirectory: true)
                let backups = StoreBackups(storeURL: store, appVersion: args[4], clock: SystemTimeProvider())
                print(try backups.createBeforeInstall(in: destination, build: build).path)
            } else if args.count == 4, args[1] == "replace" {
                let targetExists = FileManager.default.fileExists(atPath: args[3])
                let flags = UInt32(targetExists ? RENAME_SWAP : RENAME_EXCL)
                let result = renameatx_np(AT_FDCWD, args[2], AT_FDCWD, args[3], flags)
                if result != 0 { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
            } else {
                let usage = "TimeTrackerInstaller snapshot STORE DIRECTORY VERSION BUILD | replace STAGED INSTALLED"
                FileHandle.standardError.write(Data((usage + "\n").utf8))
                exit(EXIT_FAILURE)
            }
        } catch {
            FileHandle.standardError.write(Data("TimeTrackerInstaller: \(error)\n".utf8))
            exit(EXIT_FAILURE)
        }
    }
}
