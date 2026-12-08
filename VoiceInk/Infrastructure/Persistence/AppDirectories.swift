import Foundation

enum AppDirectories {
    private static let applicationSupport =
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Application Support", isDirectory: true)

    // Model downloads, shared by every build.
    static let downloads = applicationSupport.appendingPathComponent("com.prakashjoshipax.VoiceInk", isDirectory: true)

    // Separate in Debug so dev schema changes never reach release data.
    static let data: URL = {
        // Fork tuning: the installed fork app is a Debug build, so LOCAL_BUILD keeps the release data folder.
        #if DEBUG && !LOCAL_BUILD
            return applicationSupport.appendingPathComponent("com.prakashjoshipax.VoiceInk.dev", isDirectory: true)
        #else
            return downloads
        #endif
    }()

    static let recordings = data.appendingPathComponent("Recordings", isDirectory: true)
}
