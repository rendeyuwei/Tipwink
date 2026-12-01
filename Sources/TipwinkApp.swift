import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class ThemeLibrary {
    static let shared = ThemeLibrary()

    private let desktop = DesktopThemeEngine()
    private let preferencesKey = "theme-settings"
    @ObservationIgnored private var settingsTimer: Timer?
    @ObservationIgnored private var applyAfterReturningFromSettings = false

    var settings: ThemeSettings {
        didSet {
            if settings != oldValue { scheduleSettingsUpdate() }
        }
    }

    private(set) var applied: ThemeSettings?
    private(set) var needsRecovery = false
    private(set) var message: String?
    private(set) var hasPointerColorConflict = SystemPointerColors.isCustomized()

    private var selectionIsApplied: Bool {
        applied?.hasSameAppearance(as: settings) == true
    }

    var canApplyManually: Bool {
        !hasPointerColorConflict && (applied == nil || (message != nil && !selectionIsApplied))
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: preferencesKey),
           var saved = try? JSONDecoder().decode(ThemeSettings.self, from: data), saved.scale.isFinite {
            let range = ThemeSettings.scaleRange
            saved.scale = min(range.upperBound, max(range.lowerBound, saved.scale))
            settings = saved
        } else {
            settings = ThemeSettings()
        }

        if desktop.needsRecovery { restore() }
    }

    func select(_ theme: CursorTheme) {
        settings.theme = theme
        if !needsRecovery { message = nil }
    }

    private func scheduleSettingsUpdate() {
        guard settingsTimer == nil else { return }
        // Use the newest value at most once per tick, including during slider tracking.
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.commitSettingsUpdate() }
        }
        settingsTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func commitSettingsUpdate() {
        settingsTimer = nil
        saveSettings()
        guard applied != nil, !needsRecovery, !selectionIsApplied else { return }
        applyToDesktop()
    }

    private func saveSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: preferencesKey)
        }
    }

    private func cancelPendingUpdate() {
        settingsTimer?.invalidate()
        settingsTimer = nil
        saveSettings()
    }

    func apply() {
        refreshPointerColorConflict()
        guard !hasPointerColorConflict else { return }
        applyAfterReturningFromSettings = false
        cancelPendingUpdate()
        if !selectionIsApplied || needsRecovery { applyToDesktop() }
    }

    func applyAfterColorReset() {
        refreshPointerColorConflict()
        guard hasPointerColorConflict else {
            apply()
            return
        }
        applyAfterReturningFromSettings = SystemPointerColors.openSettings()
        if !applyAfterReturningFromSettings {
            message = String(localized: "Go to System Settings → Accessibility → Display. Under Pointer, click Reset Colors.")
        }
    }

    func resumeAfterPointerSettings() {
        if applyAfterReturningFromSettings {
            applyAfterReturningFromSettings = false
            apply()
        } else {
            refreshPointerColorConflict()
        }
    }

    func refreshPointerColorConflict() {
        let hasConflict = SystemPointerColors.isCustomized()
        guard hasConflict != hasPointerColorConflict else { return }
        hasPointerColorConflict = hasConflict
        if hasConflict, applied != nil {
            applied = nil
            restore()
        }
    }

    private func applyToDesktop() {
        do {
            try desktop.apply(settings)
            applied = settings
            needsRecovery = false
            message = nil
        } catch {
            if case DesktopCursorError.restoreRequired = error {
                applied = nil
            }
            if applied == nil { needsRecovery = desktop.needsRecovery }
            message = error.localizedDescription
        }
    }

    func restore() {
        applyAfterReturningFromSettings = false
        cancelPendingUpdate()
        do {
            try desktop.restore()
            applied = nil
            needsRecovery = false
            message = nil
        } catch {
            needsRecovery = desktop.needsRecovery
            message = error.localizedDescription
        }
    }
}

final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(displayOptionsDidChange),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil
        )
    }

    @objc nonisolated private func displayOptionsDidChange(_ notification: Notification) {
        Task { @MainActor in ThemeLibrary.shared.refreshPointerColorConflict() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        ThemeLibrary.shared.resumeAfterPointerSettings()
    }

    func applicationWillTerminate(_ notification: Notification) {
        ThemeLibrary.shared.restore()
    }
}

struct TipwinkApp: App {
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate
    @State private var library = ThemeLibrary.shared
    @StateObject private var updates = SoftwareUpdates()

    var body: some Scene {
        Window("Tipwink", id: "library") {
            LibraryView(library: library)
                .onAppear { NSApp.setActivationPolicy(.regular) }
                .onDisappear { NSApp.setActivationPolicy(.accessory) }
        }
        .defaultSize(width: 884, height: 600)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                UpdateMenuItems(updates: updates)
            }
            CommandMenu("Cursor") {
                if library.hasPointerColorConflict {
                    Button("Apply After Reset…") { library.applyAfterColorReset() }
                } else {
                    Button("Apply Theme") { library.apply() }
                        .keyboardShortcut(.return, modifiers: .command)
                        .disabled(!library.canApplyManually)
                }
                Button("Restore Original Cursor") { library.restore() }
                    .keyboardShortcut("0", modifiers: [.command, .option])
                    .disabled(library.applied == nil && !library.needsRecovery)
            }
        }

        MenuBarExtra("Tipwink", systemImage: "cursorarrow.rays") {
            LibraryMenu(library: library, updates: updates)
        }
        .menuBarExtraStyle(.menu)
    }
}

private struct LibraryMenu: View {
    @Environment(\.openWindow) private var openWindow
    let library: ThemeLibrary
    let updates: SoftwareUpdates

    var body: some View {
        Button("Open Theme Library") {
            openWindow(id: "library")
            NSApp.activate()
        }
        Divider()
        if library.hasPointerColorConflict {
            Text("Reset system pointer colors to apply a theme")
            Button("Apply After Reset…") { library.applyAfterColorReset() }
        } else {
            ForEach(CursorTheme.allCases) { theme in
                Button {
                    library.select(theme)
                    library.apply()
                } label: {
                    if library.applied?.theme == theme {
                        Label(theme.name, systemImage: "checkmark")
                    } else {
                        Text(theme.name)
                    }
                }
            }
        }
        if let message = library.message {
            Text(message)
        }
        Divider()
        Button("Restore Original Cursor") { library.restore() }
            .disabled(library.applied == nil && !library.needsRecovery)
        Divider()
        UpdateMenuItems(updates: updates)
        Button("Quit Tipwink") { NSApp.terminate(nil) }
    }
}
