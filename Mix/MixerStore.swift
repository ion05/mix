// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Aayan Agarwal

import Foundation
import AppKit
import ServiceManagement
import Sparkle
import SwiftUI

/// Single source of truth for the popover. Mix runs one process, so the engine
/// is owned here and lives exactly as long as the menu bar item does.
@MainActor
final class MixerStore: ObservableObject {
    static let shared = MixerStore()

    @Published private(set) var snapshot: MixerSnapshot = .empty
    @Published private(set) var showPermissionRepair = false
    @Published private(set) var loginEnabled = SMAppService.mainApp.status == .enabled
    /// Non-nil when a Launch at Login change failed. Surfaced in the menu so a
    /// registration failure can never pass silently again.
    @Published private(set) var loginError: String?
    /// Keep system output and input where they are when a device connects.
    /// The engine reads the same UserDefaults key on every refresh.
    @Published private(set) var holdSystemDevices = UserDefaults.standard.bool(forKey: MixIdentity.holdSystemDevicesKey)
    /// Pause whatever is playing while an app dictates. The engine reads the
    /// same UserDefaults key on every refresh.
    @Published private(set) var pauseMediaWhileDictating = MixIdentity.pausesMediaWhileDictating

    private let engine = AudioEngine()
    /// Sparkle, started on the first "Check for Updates…" rather than at launch,
    /// so an updater error can never hold up the audio engine starting.
    private lazy var updater = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
    private var updaterStarted = false
    private var timer: Timer?
    private var isQuitting = false

    func start() {
        engine.start()
        enableLoginOnFirstLaunch()
        Task { await refresh() }
        let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.refresh()
            }
        }
        // Lets macOS batch the tick with other wakeups instead of waking the
        // CPU on the exact second.
        timer.tolerance = 0.25
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refresh() async {
        guard !isQuitting else { return }
        applySnapshot(await engine.snapshot())
    }

    func apply(_ command: MixCommand) {
        guard !isQuitting else { return }
        // Always publish a command's result: a slider the engine refused to move
        // must snap back, and an equal snapshot would leave the knob where it was dragged.
        Task { applySnapshot(await engine.apply(command), force: true) }
    }

    func setSystemVolume(_ value: Float) {
        apply(.setSystemVolume(value))
    }

    private func applySnapshot(_ snapshot: MixerSnapshot, force: Bool = false) {
        guard !isQuitting else { return }
        // The poll answers every second and usually nothing changed. Publishing
        // an equal value would still re-render the menu bar label and popover,
        // so only the poll skips it; commands pass force.
        if force || snapshot != self.snapshot { self.snapshot = snapshot }
        showPermissionRepair = !snapshot.permissionGranted
            || snapshot.apps.contains { $0.error == "Could not route audio" }
    }

    // MARK: - Quitting

    /// The only way to stop Mix. It tears down every tap and then terminates,
    /// so quitting removes the menu bar item and stops the mixing together.
    /// Nothing is left running in the background.
    func quitMix() {
        guard !isQuitting else { return }
        isQuitting = true
        timer?.invalidate()
        timer = nil
        Task {
            await engine.shutdown()
            NSApp.terminate(nil)
        }
    }

    /// Backstop for a termination Mix did not initiate, such as a logout or a
    /// kill from Activity Monitor.
    func tearDownForTermination() {
        isQuitting = true
        timer?.invalidate()
        timer = nil
        engine.shutdownSynchronously()
    }

    // MARK: - Launch at Login

    private func enableLoginOnFirstLaunch() {
        let key = "mix.loginPrompted"
        guard UserDefaults.standard.object(forKey: key) == nil else { return }
        UserDefaults.standard.set(true, forKey: key)
        guard SMAppService.mainApp.status != .enabled else { return }
        setLogin(enabled: true)
    }

    func toggleLogin() {
        setLogin(enabled: SMAppService.mainApp.status != .enabled)
    }

    private func setLogin(enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginError = nil
        } catch {
            loginError = error.localizedDescription
            NSLog("Mix: Launch at Login \(enabled ? "register" : "unregister") failed: \(error)")
        }
        loginEnabled = SMAppService.mainApp.status == .enabled
    }

    func toggleHoldSystemDevices() {
        holdSystemDevices.toggle()
        UserDefaults.standard.set(holdSystemDevices, forKey: MixIdentity.holdSystemDevicesKey)
    }

    func togglePauseMediaWhileDictating() {
        pauseMediaWhileDictating.toggle()
        UserDefaults.standard.set(pauseMediaWhileDictating, forKey: MixIdentity.pauseMediaWhileDictatingKey)
    }

    // MARK: - Updates

    func checkForUpdates() {
        // Mix has no Dock icon, so bring it forward or Sparkle's window opens behind.
        NSApp.activate()
        if !updaterStarted {
            updaterStarted = true
            updater.startUpdater()
        }
        updater.checkForUpdates(nil)
    }

    // MARK: - Permission

    func repairPermission() {
        let urls = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AudioCapture",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_AudioCapture"
        ].compactMap(URL.init(string:))
        guard let url = urls.first else { return }
        NSWorkspace.shared.open(url)
    }

    func promptAudioIfNeeded() {
        let key = "mix.didPromptAudio"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        let alert = NSAlert()
        alert.messageText = "Mix needs System Audio Recording"
        alert.informativeText = "Mix needs System Audio Recording to change per-app volume. macOS will ask the next time Mix taps an app."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Continue")
        alert.runModal()
    }

    // MARK: - Icons

    func icon(for bundleID: String) -> NSImage {
        if let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first,
           let icon = app.icon {
            icon.size = NSSize(width: 28, height: 28)
            return icon
        }
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: 28, height: 28)
            return icon
        }
        return NSImage(systemSymbolName: "app", accessibilityDescription: nil) ?? NSImage()
    }
}