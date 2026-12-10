import AppKit
import PinframeCore
import ScreenCaptureKit
import os

/// 截图贴图：先拍下所有屏幕，在定格画面上框选，确认后把选区变成贴图。
@MainActor
final class ScreenshotController {
    private struct Shot {
        let image: CGImage
        let scale: CGFloat
        /// 拍屏时这块屏幕的全局 frame。确认时屏幕变了（拔掉、改分辨率），定格图就对不上了。
        let frame: CGRect
    }

    private enum State {
        case idle
        case capturing
        case selecting([UInt32: Shot])
    }

    private struct CaptureError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private var state = State.idle
    private var pins: [PinWindow] = []
    private let notifier: Notifier
    private let log = Logger(subsystem: "io.github.hezizi.pinframe", category: "screenshot")
    private lazy var overlay = SelectionOverlayController(
        onConfirm: { [weak self] in self?.confirm($0) },
        onCancel: { [weak self] in self?.cancel() }
    )

    private var screenObserver: NSObjectProtocol?

    init(notifier: Notifier) {
        self.notifier = notifier
        // 框选中拔掉显示器或改分辨率：定格画面已经不对，直接取消。
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, case .selecting = self.state else { return }
                self.cancel()
            }
        }
    }

    /// ⌥⌘Z 或菜单「截图贴图…」：空闲时开始，框选中再按一次取消，拍屏途中忽略。
    func toggle() {
        switch state {
        case .selecting:
            cancel()
        case .capturing:
            return
        case .idle:
            guard Permissions.hasScreenRecording() else {
                Permissions.presentScreenRecordingPrompt()
                return
            }
            state = .capturing
            Task { await captureAndSelect() }
        }
    }

    private func captureAndSelect() async {
        do {
            let shots = try await captureAllScreens()
            guard case .capturing = state else { return }
            state = .selecting(shots)
            overlay.show(backgrounds: shots.mapValues(\.image))
        } catch {
            log.error("capture failed: \(error.localizedDescription, privacy: .public)")
            state = .idle
            notifier.post(PinframeMessages.captureFailed(error.localizedDescription))
        }
    }

    /// 并行拍下每块屏幕，按实际像素、不带指针。排除定影自己的窗口和声影的窗口（录制红框、点击圆圈），
    /// 但保留已有的贴图：它们是用户正在看的内容。
    private func captureAllScreens() async throws -> [UInt32: Shot] {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let pid = ProcessInfo.processInfo.processIdentifier
        let excludedApps = content.applications.filter {
            CaptureExclusion.excludes(bundleID: $0.bundleIdentifier, processID: $0.processID, ownProcessID: pid)
        }
        let pinIDs = Set(pins.map { CGWindowID($0.windowNumber) })
        let keptWindows = content.windows.filter { pinIDs.contains($0.windowID) }

        var requests: [(UInt32, SCContentFilter, SCStreamConfiguration, CGFloat, CGRect)] = []
        for screen in NSScreen.screens {
            guard let display = content.displays.first(where: { $0.displayID == screen.displayID }) else {
                throw CaptureError(message: "显示器不可用")
            }
            let scale = screen.backingScaleFactor
            let config = SCStreamConfiguration()
            config.width = Int((screen.frame.width * scale).rounded())
            config.height = Int((screen.frame.height * scale).rounded())
            config.showsCursor = false
            let filter = SCContentFilter(display: display, excludingApplications: excludedApps,
                                         exceptingWindows: keptWindows)
            requests.append((screen.displayID, filter, config, scale, screen.frame))
        }

        return try await withThrowingTaskGroup(of: (UInt32, Shot).self) { group in
            for (id, filter, config, scale, frame) in requests {
                group.addTask {
                    let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                    return (id, Shot(image: image, scale: scale, frame: frame))
                }
            }
            var shots: [UInt32: Shot] = [:]
            for try await (id, shot) in group { shots[id] = shot }
            return shots
        }
    }

    private func cancel() {
        state = .idle
        overlay.hide()
    }

    private func confirm(_ selection: Selection) {
        // 框选中拔掉了显示器或改了分辨率，定格画面和现在的屏幕对不上：静默取消，不做贴图。
        guard case .selecting(let shots) = state, let shot = shots[selection.displayID] else { return cancel() }
        let current = NSScreen.screens.first { $0.displayID == selection.displayID }
        guard ScreenshotGeometry.displayUnchanged(capturedFrame: shot.frame, capturedScale: shot.scale,
                                                  currentFrame: current?.frame,
                                                  currentScale: current?.backingScaleFactor) else { return cancel() }
        cancel()
        let crop = ScreenshotGeometry.cropRect(for: selection.rectInDisplay, scale: shot.scale,
                                               imageSize: CGSize(width: shot.image.width, height: shot.image.height))
        guard let image = ImageCrop.copy(of: shot.image, in: crop) else {
            notifier.post(PinframeMessages.captureFailed("裁剪选区失败"))
            return
        }
        let frame = CaptureGeometry.globalRect(fromDisplayLocal: selection.rectInDisplay, screenFrame: selection.screenFrame)
        let pin = PinWindow(image: image, scale: shot.scale, frame: frame,
                            onCopy: { [weak self] in self?.copy($0) },
                            onSave: { [weak self] in self?.save($0) },
                            onClose: { [weak self] in self?.close($0) })
        pins.append(pin)
        pin.orderFrontRegardless()
    }

    /// 按原始像素放进剪贴板：PNG 和 TIFF 各一份，粘贴到只认其中一种的应用里也能用。
    private func copy(_ pin: PinWindow) {
        do {
            let png = try PNGWriter.pngData(pin.image, scale: pin.scale)
            let rep = NSBitmapImageRep(cgImage: pin.image)
            rep.size = CGSize(width: CGFloat(pin.image.width) / pin.scale, height: CGFloat(pin.image.height) / pin.scale)
            let pasteboard = NSPasteboard.general
            pasteboard.clearContents()
            pasteboard.setData(png, forType: .png)
            if let tiff = rep.tiffRepresentation {
                pasteboard.setData(tiff, forType: .tiff)
            }
        } catch {
            log.error("copy failed: \(error.localizedDescription, privacy: .public)")
            notifier.post(PinframeMessages.copyFailed(error.localizedDescription))
        }
    }

    private func save(_ pin: PinWindow) {
        let pictures = FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
        let url = PinframeNaming.screenshotURL(in: PinframeNaming.outputDirectory(picturesDirectory: pictures),
                                               date: Date(), timeZone: .current) {
            FileManager.default.fileExists(atPath: $0.path)
        }
        do {
            try PNGWriter.write(pin.image, scale: pin.scale, to: url)
            notifier.post(PinframeMessages.saved(url))
        } catch {
            log.error("save failed: \(error.localizedDescription, privacy: .public)")
            notifier.post(PinframeMessages.saveFailed(error.localizedDescription))
        }
    }

    private func close(_ pin: PinWindow) {
        pin.close()
        pins.removeAll { $0 === pin }
    }
}
