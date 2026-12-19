import Foundation
import ServiceManagement
import UserNotifications

/// Notification and login item probes. Every outcome goes to the log, nothing is guessed.
@MainActor
enum Actions {
    private static let delegate = BannerDelegate()

    static func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.delegate = delegate
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            SpikeLog.write("notif.request", "granted=\(granted) error=\(error.map { "\($0)" } ?? "none")")
            UNUserNotificationCenter.current().getNotificationSettings { s in
                SpikeLog.write("notif.settings", "authorizationStatus=\(s.authorizationStatus.rawValue) alert=\(s.alertSetting.rawValue) sound=\(s.soundSetting.rawValue)")
            }
        }
    }

    static func postNotification() {
        let center = UNUserNotificationCenter.current()
        center.delegate = delegate
        let content = UNMutableNotificationContent()
        content.title = "TT Spike"
        content.body = "Synthetic local notification"
        let request = UNNotificationRequest(
            identifier: "tt-spike-1",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        center.add(request) { error in
            SpikeLog.write("notif.post", "error=\(error.map { "\($0)" } ?? "none")")
        }
    }

    static func logNotificationSettings() {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            SpikeLog.write("notif.settings", "authorizationStatus=\(s.authorizationStatus.rawValue) alert=\(s.alertSetting.rawValue) sound=\(s.soundSetting.rawValue)")
        }
    }

    static func registerLoginItem() {
        do {
            try SMAppService.mainApp.register()
            SpikeLog.write("login.register", "ok status=\(describe(SMAppService.mainApp.status))")
        } catch {
            SpikeLog.write("login.register", "error=\(error) status=\(describe(SMAppService.mainApp.status))")
        }
    }

    static func unregisterLoginItem() {
        do {
            try SMAppService.mainApp.unregister()
            SpikeLog.write("login.unregister", "ok status=\(describe(SMAppService.mainApp.status))")
        } catch {
            SpikeLog.write("login.unregister", "error=\(error) status=\(describe(SMAppService.mainApp.status))")
        }
    }

    static func logLaunch(_ config: SpikeConfig) {
        SpikeLog.write("launch", "mode=\(config.mode.rawValue) glyph=\(config.glyph.rawValue) pid=\(ProcessInfo.processInfo.processIdentifier) loginStatus=\(describe(SMAppService.mainApp.status))")
    }

    static func describe(_ status: SMAppService.Status) -> String {
        switch status {
        case .notRegistered: "notRegistered"
        case .enabled: "enabled"
        case .requiresApproval: "requiresApproval"
        case .notFound: "notFound"
        @unknown default: "unknown"
        }
    }
}

private final class BannerDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        SpikeLog.write("notif.willPresent", notification.request.identifier)
        return [.banner, .sound]
    }
}
