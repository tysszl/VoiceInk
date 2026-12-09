import Cocoa
import SwiftUI
import UniformTypeIdentifiers
#if LOCAL_BUILD
import SwiftData
#endif

class AppDelegate: NSObject, NSApplicationDelegate {
    weak var menuBarManager: MenuBarManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBarManager?.applyActivationPolicy()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let menuBarManager, !menuBarManager.isMenuBarOnly {
            if WindowManager.shared.currentMainWindow() != nil {
                WindowManager.shared.showMainWindow()
                return false
            }

            WindowManager.shared.prepareForUserRequestedMainWindow()
            NotificationCenter.default.post(name: .showMainWindowRequested, object: nil)
            return false
        }

        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    // Stash URL when app cold-starts to avoid spawning a new window/tab
    var pendingOpenFileURL: URL?

    func application(_ application: NSApplication, open urls: [URL]) {
        #if LOCAL_BUILD
        // Fork tuning: voiceink://toggle lets mouse utilities (e.g. BetterMouse via `open -g`) toggle dictation without stealing focus.
        if urls.contains(where: { $0.scheme == "voiceink" && $0.host == "toggle" }) {
            NotificationCenter.default.post(name: .toggleRecorderPanel, object: nil)
            return
        }
        // Fork tuning: voiceink://dictionary/... lets an agent export or import the Dictionary without the file panel.
        if let url = urls.first(where: { $0.scheme == "voiceink" && $0.host == "dictionary" }) {
            handleDictionaryURL(url)
            return
        }
        #endif
        guard let url = urls.first(where: { SupportedMedia.isSupported(url: $0) }) else {
            return
        }

        if let menuBarManager {
            menuBarManager.activateForPresentedWindow()
        } else {
            AppPresentationPolicy.activateForUserFacingWindow()
        }

        if WindowManager.shared.currentMainWindow() == nil {
            // Cold start: do NOT create a window here to avoid extra window/tab.
            // Defer to SwiftUI's main window scene and let ContentView process this later.
            pendingOpenFileURL = url
            WindowManager.shared.prepareForUserRequestedMainWindow()
            NotificationCenter.default.post(name: .showMainWindowRequested, object: nil)
        } else {
            // Running: focus current window and route in-place to Transcribe Audio
            WindowManager.shared.showMainWindow()
            NotificationCenter.default.post(
                name: .navigateToDestination, object: nil, userInfo: ["destination": "Transcribe Audio"])
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .openFileForTranscription, object: nil, userInfo: ["url": url])
            }
        }
    }

    #if LOCAL_BUILD
    // Fork tuning: headless Dictionary export and import.
    //   voiceink://dictionary/export?path=/abs/file.json
    //   voiceink://dictionary/import?mode=merge|replace&path=/abs/file.json
    // Uses the same encode, decode and apply code as the Dictionary panel, and writes
    // the outcome to <path>.result.json. Export overwrites only an existing Dictionary file.
    var modelContainer: ModelContainer?

    private func handleDictionaryURL(_ url: URL) {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let path = items.first { $0.name == "path" }?.value ?? ""
        let modeName = items.first { $0.name == "mode" }?.value ?? "merge"
        let action = url.path
        guard path.hasPrefix("/") else { return }
        let fileURL = URL(fileURLWithPath: path).standardizedFileURL
        let resultURL = URL(fileURLWithPath: fileURL.path + ".result.json")

        Task { @MainActor in
            var result: [String: Any] = ["action": action, "path": fileURL.path]
            do {
                guard let context = self.modelContainer?.mainContext else {
                    throw Self.dictionaryURLError("The Dictionary is not loaded yet.")
                }
                switch action {
                case "/export":
                    if FileManager.default.fileExists(atPath: fileURL.path) {
                        _ = try DictionaryImportExportService.decodeArchiveData(Data(contentsOf: fileURL))
                    }
                    let archive = try DictionaryImportExportService.makeArchive(modelContext: context)
                    try DictionaryImportExportService.encodeArchive(archive).write(to: fileURL, options: .atomic)
                    result["vocabulary"] = archive.vocabulary.count
                    result["replacements"] = archive.replacements.count
                case "/import":
                    guard let mode = DictionaryImportMode(rawValue: modeName) else {
                        throw Self.dictionaryURLError("mode must be merge or replace.")
                    }
                    result["mode"] = mode.rawValue
                    let payload = try DictionaryImportExportService.decodeArchiveData(Data(contentsOf: fileURL))
                    let imported = try await DictionaryImportExportService.apply(
                        archive: payload.archive, mode: mode, modelContext: context)
                    let summary = imported.summary
                    result["vocabularyImported"] = summary.vocabularyToImport
                    result["replacementRulesImported"] = summary.replacementRulesToImport
                    result["replacementSourcesImported"] = summary.replacementSourcesToImport
                    result["vocabularyRemoved"] = summary.vocabularyToRemove
                    result["replacementsRemoved"] = summary.replacementsToRemove
                    result["skipped"] = summary.skippedEntryCount
                default:
                    throw Self.dictionaryURLError("Use voiceink://dictionary/export or /import.")
                }
                result["ok"] = true
            } catch {
                result["ok"] = false
                result["error"] = error.localizedDescription
            }
            if let data = try? JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: resultURL, options: .atomic)
            }
        }
    }

    private static func dictionaryURLError(_ message: String) -> Error {
        NSError(domain: "VoiceInk.DictionaryURL", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
    #endif
}
