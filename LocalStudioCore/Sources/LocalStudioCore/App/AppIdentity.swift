import Foundation

/// The working product name lives here and nowhere else in Swift.
///
/// Renaming the app means changing `displayName`, `supportFolderName`, the XcodeGen
/// project/target names in `project.yml` and the `LocalStudioCore` package name
/// together. Those Xcode-level names are literal by design (see DECISIONS D-001).
public enum AppIdentity {
    public static let displayName = "Local Studio"
    public static let supportFolderName = "LocalStudio"
    public static let bundleIdentifier = "com.localstudio.app"

    /// Read from the app's Info.plist (set by `project.yml`), with a development
    /// fallback for package tests and non-bundled helpers.
    public static var version: String {
        infoValue("CFBundleShortVersionString") ?? "0.0.0"
    }

    public static var build: String {
        infoValue("CFBundleVersion") ?? "0"
    }

    public static var versionDescription: String {
        "\(version) (\(build))"
    }

    private static func infoValue(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}
