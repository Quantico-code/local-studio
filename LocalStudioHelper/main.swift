import Foundation

// LocalStudioHelper is a launchd daemon stub. M5 implements the only three XPC calls
// the app will ever have: read, set and reset the GPU wired limit. It deliberately
// links no third-party code and does nothing privileged yet.
//
// It is not registered with SMAppService in M0.

FileHandle.standardError.write(
    Data("LocalStudioHelper: XPC listener arrives in M5; nothing to do.\n".utf8)
)
exit(EXIT_SUCCESS)
