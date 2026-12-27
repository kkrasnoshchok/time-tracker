import Testing
@testable import TimeTracker

struct UITestModeTests {
    private let testHost = "dev.hesoyam.TimeTracker.uitest"

    @Test func flagTurnsTheModeOnInTheTestCopy() {
        #expect(UITestMode.isActive(arguments: ["app", "-uiTesting"], bundleID: testHost))
    }

    @Test func noFlagMeansNormalLaunch() {
        #expect(!UITestMode.isActive(arguments: ["app"], bundleID: testHost))
    }

    @Test func realAppIgnoresTheFlagSoItsDataIsNeverWiped() {
        #expect(!UITestMode.isActive(arguments: ["app", "-uiTesting"], bundleID: "dev.hesoyam.TimeTracker"))
    }

    @Test func unknownBundleIgnoresTheFlag() {
        #expect(!UITestMode.isActive(arguments: ["app", "-uiTesting"], bundleID: nil))
        #expect(!UITestMode.isActive(arguments: ["app", "-uiTesting"], bundleID: "com.example.OtherApp"))
    }
}
