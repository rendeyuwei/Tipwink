// Run in a logged-in macOS session with an isolated Tipwink development build.
import AppKit
import CoreGraphics

func fail(_ message: String, code: Int32 = 1) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

func hasVisibleWindow(of pid: pid_t) -> Bool {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]]
    return windows?.contains { window in
        window[kCGWindowOwnerPID as String] as? Int32 == pid &&
            window[kCGWindowLayer as String] as? CGWindowLevel == CGWindowLevelForKey(.normalWindow)
    } == true
}

guard CommandLine.arguments.count == 2 else {
    fail("Usage: swift tests/check_library_menu.swift /path/to/Tipwink.app", code: 2)
}
let target = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    .resolvingSymlinksInPath().standardizedFileURL
guard target.pathExtension == "app", Bundle(url: target)?.executableURL != nil else {
    fail("Invalid application bundle at \(target.path)", code: 2)
}

let workspace = NSWorkspace.shared
let configuration = NSWorkspace.OpenConfiguration()
configuration.allowsRunningApplicationSubstitution = false
configuration.addsToRecentItems = false
configuration.promptsUserIfNeeded = false
let app: NSRunningApplication
do {
    app = try await workspace.openApplication(at: target, configuration: configuration)
} catch {
    fail("Could not open \(target.path): \(error)", code: 2)
}
guard app.bundleURL?.resolvingSymlinksInPath().standardizedFileURL.path == target.path else {
    fail("Launch Services opened an unexpected copy at \(app.bundleURL?.path ?? "unknown")", code: 2)
}

let pid = app.processIdentifier
var consecutiveMatches = 0
var state = ""
for _ in 0..<60 {
    let visible = hasVisibleWindow(of: pid)
    let front = workspace.frontmostApplication?.processIdentifier
    let owner = workspace.menuBarOwningApplication?.processIdentifier
    state = "target=\(pid) visibleWindow=\(visible) frontmost=\(front ?? -1) menuBarOwner=\(owner ?? -1)"
    consecutiveMatches = visible && front == pid && owner == pid ? consecutiveMatches + 1 : 0
    if consecutiveMatches == 3 {
        print("PASS \(state)")
        exit(0)
    }
    try await Task.sleep(for: .milliseconds(150))
}
fail("The theme library did not own the system menu bar. \(state)")
