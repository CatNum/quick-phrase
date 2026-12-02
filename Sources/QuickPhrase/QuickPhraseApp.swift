import AppKit
import Carbon.HIToolbox
import SwiftUI

@main
struct QuickPhraseApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = PhraseViewModel()

    var body: some Scene {
        WindowGroup("Quick Phrase") {
            ContentView(viewModel: viewModel)
        }
        .windowResizability(.contentSize)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static private(set) weak var shared: AppDelegate?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var visibleWindowObserver: NSObjectProtocol?
    private var targetApplication: NSRunningApplication?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.shared = self
        visibleWindowObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("NSWindowDidBecomeVisibleNotification"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let window = notification.object as? NSWindow else {
                return
            }
            Task { @MainActor [weak self] in
                self?.configure(window: window)
            }
        }
        NSApp.windows.forEach(configure(window:))
        registerGlobalShortcut()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let visibleWindowObserver {
            NotificationCenter.default.removeObserver(visibleWindowObserver)
        }
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
        }
    }

    fileprivate func showMainWindow() {
        guard let window = NSApp.windows.first else {
            return
        }
        if window.isVisible {
            window.orderOut(nil)
            return
        }
        if let activeApplication = NSWorkspace.shared.frontmostApplication,
           activeApplication != NSRunningApplication.current {
            targetApplication = activeApplication
        }
        UserDefaults.standard.set(true, forKey: "compactMode")
        configure(window: window)
        window.orderFrontRegardless()
    }

    func insert(_ text: String) {
        let application = targetApplication
        targetApplication = nil
        application?.activate(options: [.activateIgnoringOtherApps])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            TextInsertionService().insert(text)
        }
    }

    private func configure(window: NSWindow) {
        window.level = .floating
        window.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .moveToActiveSpace
        ]
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
    }

    private func registerGlobalShortcut() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handler: EventHandlerUPP = { _, event, userData in
            guard let event, let userData else {
                return noErr
            }

            var hotKeyID = EventHotKeyID()
            GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            if hotKeyID.id == 1 {
                let appDelegate = Unmanaged<AppDelegate>
                    .fromOpaque(userData)
                    .takeUnretainedValue()
                MainActor.assumeIsolated {
                    appDelegate.showMainWindow()
                }
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventSpec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )

        let hotKeyID = EventHotKeyID(
            signature: OSType(0x51504852),
            id: 1
        )
        RegisterEventHotKey(
            UInt32(kVK_Space),
            UInt32(controlKey | optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }
}

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        NSView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = nsView.window else {
                return
            }
            window.level = .floating
            window.collectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .moveToActiveSpace
            ]
            window.hidesOnDeactivate = false
            window.isMovableByWindowBackground = true
        }
    }
}
