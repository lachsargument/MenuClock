/**
 * Copyright (c) 2026 Salmonization
 *
 * This source code is licensed under the BSD 2-Clause License
 * which you can find it in the LICENSE file in the root directory of this source tree.
 */

import AppKit

enum Mode { case clock, timer, stopwatch }

func formatDuration(_ seconds: Int, showSeconds: Bool = true) -> String {
    let s = max(0, seconds)
    if !showSeconds {
        return String(format: "%02d:%02d", s / 3600, s / 60 % 60)
    }
    return String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
}

// Rounded up so a fresh 10 min timer reads 00:10:00, not 00:09:59.
func timerDisplaySeconds(total: TimeInterval, elapsed: TimeInterval) -> Int {
    Int((total - elapsed).rounded(.up))
}

// Pinned to English so the sentence around it stays one language, as
// DateComponentsFormatter otherwise follows the system locale.
func spelledDuration(_ seconds: TimeInterval) -> String {
    let f = DateComponentsFormatter()
    var cal = Calendar.current
    cal.locale = Locale(identifier: "en_US")
    f.calendar = cal
    f.unitsStyle = .full
    f.allowedUnits = [.hour, .minute, .second]
    return f.string(from: seconds) ?? formatDuration(Int(seconds))
}

// Lucide icons (ISC license, lucide.dev) traced from their 24x24 SVGs.
// Hand-drawn paths instead of loading SVG because NSImage only parses
// SVG on recent macOS and this app still targets 10.15.
func lucideIcon(_ draw: @escaping (NSBezierPath) -> Void) -> NSImage {
    let size: CGFloat = 14
    let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
        let path = NSBezierPath()
        draw(path)
        path.transform(using: AffineTransform(scaleByX: size / 24, byY: size / 24))
        path.lineWidth = 2 * size / 24
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        NSColor.black.setStroke()
        path.stroke()
        return true
    }
    image.isTemplate = true
    return image
}

// lucide "hourglass"
let hourglassIcon = lucideIcon { p in
    p.move(to: NSPoint(x: 5, y: 22)); p.line(to: NSPoint(x: 19, y: 22))
    p.move(to: NSPoint(x: 5, y: 2)); p.line(to: NSPoint(x: 19, y: 2))
    p.move(to: NSPoint(x: 17, y: 22)); p.line(to: NSPoint(x: 17, y: 17.83))
    p.curve(to: NSPoint(x: 16.41, y: 16.41), controlPoint1: NSPoint(x: 17, y: 17.3),
            controlPoint2: NSPoint(x: 16.8, y: 16.8))
    p.line(to: NSPoint(x: 12, y: 12)); p.line(to: NSPoint(x: 7.59, y: 16.41))
    p.curve(to: NSPoint(x: 7, y: 17.83), controlPoint1: NSPoint(x: 7.2, y: 16.8),
            controlPoint2: NSPoint(x: 7, y: 17.3))
    p.line(to: NSPoint(x: 7, y: 22))
    p.move(to: NSPoint(x: 7, y: 2)); p.line(to: NSPoint(x: 7, y: 6.17))
    p.curve(to: NSPoint(x: 7.59, y: 7.59), controlPoint1: NSPoint(x: 7, y: 6.7),
            controlPoint2: NSPoint(x: 7.2, y: 7.2))
    p.line(to: NSPoint(x: 12, y: 12)); p.line(to: NSPoint(x: 16.41, y: 7.59))
    p.curve(to: NSPoint(x: 17, y: 6.17), controlPoint1: NSPoint(x: 16.8, y: 7.2),
            controlPoint2: NSPoint(x: 17, y: 6.7))
    p.line(to: NSPoint(x: 17, y: 2))
}

// lucide "timer" (stopwatch shape)
let stopwatchIcon = lucideIcon { p in
    p.move(to: NSPoint(x: 10, y: 2)); p.line(to: NSPoint(x: 14, y: 2))
    p.move(to: NSPoint(x: 12, y: 14)); p.line(to: NSPoint(x: 15, y: 11))
    p.appendOval(in: NSRect(x: 4, y: 6, width: 16, height: 16))
}

// lucide "pause"
let pauseIcon = lucideIcon { p in
    p.append(NSBezierPath(roundedRect: NSRect(x: 5, y: 3, width: 5, height: 18), xRadius: 1, yRadius: 1))
    p.append(NSBezierPath(roundedRect: NSRect(x: 14, y: 3, width: 5, height: 18), xRadius: 1, yRadius: 1))
}

// lucide "play": a triangle with r=2 arcs at each corner. Each arc is
// a cubic whose control points sit on the tangent lines toward the
// sharp vertex; k = 0.44 is the circle-fit ratio for a ~120° turn.
let playIcon = lucideIcon { p in
    let k: CGFloat = 0.44
    func corner(_ from: NSPoint, _ vertex: NSPoint, _ to: NSPoint) {
        p.curve(to: to,
                controlPoint1: NSPoint(x: from.x + k * (vertex.x - from.x),
                                       y: from.y + k * (vertex.y - from.y)),
                controlPoint2: NSPoint(x: to.x + k * (vertex.x - to.x),
                                       y: to.y + k * (vertex.y - to.y)))
    }
    p.move(to: NSPoint(x: 5, y: 5))
    corner(NSPoint(x: 5, y: 5), NSPoint(x: 5, y: 1.52), NSPoint(x: 8.01, y: 3.27))
    p.line(to: NSPoint(x: 20.01, y: 10.27))
    corner(NSPoint(x: 20.01, y: 10.27), NSPoint(x: 22.97, y: 12), NSPoint(x: 20.01, y: 13.73))
    p.line(to: NSPoint(x: 8.01, y: 20.73))
    corner(NSPoint(x: 8.01, y: 20.73), NSPoint(x: 5, y: 22.48), NSPoint(x: 5, y: 19))
    p.close()
}

// lucide "square"
let squareIcon = lucideIcon { p in
    p.append(NSBezierPath(roundedRect: NSRect(x: 3, y: 3, width: 18, height: 18), xRadius: 2, yRadius: 2))
}

class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    var timer: Timer?
    let formatter = DateFormatter()
    var currentZoneMenuItem: NSMenuItem!

    // Elapsed = accumulated + time since anchor; anchor == nil means
    // paused. Date-based so the display never drifts from wall time.
    var mode = Mode.clock
    var anchor: Date?
    var accumulated: TimeInterval = 0
    var timerTotal: TimeInterval = 0
    var timerItem: NSMenuItem!
    var stopwatchItem: NSMenuItem!
    var pauseItem: NSMenuItem!
    var stopItem: NSMenuItem!
    var ringing = false
    var blinkTimer: Timer?
    var alarmSound: NSSound?

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        UserDefaults.standard.register(defaults: [
            "TimerDuration": 600.0, "TimerBlink": true, "TimerPlaySound": false,
            "TimerRepeatSound": true, "TimerShowAlert": true, "DisplaySeconds": true,
        ])

        var savedZoneIdentifier = UserDefaults.standard.string(forKey: "SelectedTimeZone") ?? "UTC"
        if savedZoneIdentifier == "GMT" { savedZoneIdentifier = "UTC" }
        formatter.timeZone = TimeZone(identifier: savedZoneIdentifier)
        formatter.dateFormat = "HH:mm:ss"

        if let button = statusItem.button {
            // Fixed-width digits keep the menubar item from jittering.
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 0, weight: .regular)
            button.imagePosition = .imageLeft
            button.title = formatter.string(from: Date())
        }

        let menu = NSMenu()

        // Current
        currentZoneMenuItem = NSMenuItem(title: "\(savedZoneIdentifier)", action: nil, keyEquivalent: "")
        currentZoneMenuItem.isEnabled = false
        menu.addItem(currentZoneMenuItem)
        menu.addItem(NSMenuItem.separator())

        // Selector
        let tzMenuItem = NSMenuItem(title: "Time Zones", action: nil, keyEquivalent: "")
        let tzMenu = NSMenu()
        // The system list names the zero-offset zone "GMT"; show UTC instead.
        let identifiers = TimeZone.knownTimeZoneIdentifiers.map { $0 == "GMT" ? "UTC" : $0 }.sorted()
        for id in identifiers {
            let parts = id.components(separatedBy: "/")
            var currentMenu = tzMenu
            for i in 0..<(parts.count - 1) {
                let nodeName = parts[i]
                if let existingItem = currentMenu.item(withTitle: nodeName), let sub = existingItem.submenu {
                    currentMenu = sub
                } else {
                    let newItem = NSMenuItem(title: nodeName, action: nil, keyEquivalent: "")
                    let newSubmenu = NSMenu()
                    newItem.submenu = newSubmenu
                    currentMenu.addItem(newItem)
                    currentMenu = newSubmenu
                }
            }
            let leafName = parts.last ?? id
            let leafItem = NSMenuItem(title: leafName, action: #selector(changeTimeZone(_:)), keyEquivalent: "")
            leafItem.representedObject = id
            currentMenu.addItem(leafItem)
        }
        tzMenuItem.submenu = tzMenu
        menu.addItem(tzMenuItem)
        menu.addItem(NSMenuItem.separator())

        // Timer / stopwatch
        timerItem = NSMenuItem(title: "Timer…", action: #selector(showTimerSettings), keyEquivalent: "t")
        timerItem.image = hourglassIcon
        menu.addItem(timerItem)
        stopwatchItem = NSMenuItem(title: "Stopwatch", action: #selector(startStopwatch), keyEquivalent: "s")
        stopwatchItem.image = stopwatchIcon
        menu.addItem(stopwatchItem)
        pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "p")
        menu.addItem(pauseItem)
        stopItem = NSMenuItem(title: "Stop", action: #selector(stop), keyEquivalent: "")
        stopItem.image = squareIcon
        menu.addItem(stopItem)
        menu.addItem(NSMenuItem.separator())
        // Quit
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(terminate), keyEquivalent: "q"))

        menu.delegate = self
        // Manual enabling so updateMenu can grey out Timer/Stopwatch.
        menu.autoenablesItems = false
        statusItem.menu = menu
        updateMenu()
        restartTicker()
    }

    // Restarted on every start/resume so ticks land on whole seconds of
    // the run instead of up to a second late. Added in .common mode so
    // the display keeps updating while a menu or modal window is open.
    func restartTicker() {
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateTime()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    var elapsed: TimeInterval {
        accumulated + (anchor.map { Date().timeIntervalSince($0) } ?? 0)
    }

    @objc func updateTime() {
        guard let button = statusItem.button else { return }
        let showSeconds = UserDefaults.standard.bool(forKey: "DisplaySeconds")
        switch mode {
        case .clock:
            button.image = nil
            button.title = formatter.string(from: Date())
        case .stopwatch:
            button.image = stopwatchIcon
            button.title = " " + formatDuration(Int(elapsed), showSeconds: showSeconds)
        case .timer:
            var left = timerDisplaySeconds(total: timerTotal, elapsed: elapsed)
            if left <= 0 && !ringing {
                finishTimer()
                return
            }
            // Round up to whole minutes so "00:01" still means time is left.
            if !showSeconds { left = (left + 59) / 60 * 60 }
            button.image = hourglassIcon
            button.title = " " + formatDuration(left, showSeconds: showSeconds)
        }
    }

    func updateMenu() {
        pauseItem.isHidden = mode == .clock || ringing
        stopItem.isHidden = mode == .clock
        pauseItem.title = anchor == nil ? "Resume" : "Pause"
        pauseItem.image = anchor == nil ? playIcon : pauseIcon
        // One run at a time: starting another would silently discard the
        // current one, so the user has to Stop first.
        timerItem.isEnabled = mode == .clock
        stopwatchItem.isEnabled = mode == .clock
    }

    // Clicking the menubar item counts as acknowledging a finished timer.
    func menuNeedsUpdate(_ menu: NSMenu) {
        if ringing { stop() }
    }

    func start(_ newMode: Mode) {
        silenceAlarm()
        mode = newMode
        accumulated = 0
        anchor = Date()
        updateMenu()
        restartTicker()
        updateTime()
    }

    @objc func startStopwatch() {
        start(.stopwatch)
    }

    @objc func togglePause() {
        if let a = anchor {
            accumulated += Date().timeIntervalSince(a)
            anchor = nil
        } else {
            anchor = Date()
            restartTicker()
        }
        updateMenu()
        updateTime()
    }

    @objc func stop() {
        silenceAlarm()
        mode = .clock
        anchor = nil
        updateMenu()
        restartTicker()
        updateTime()
    }

    func silenceAlarm() {
        ringing = false
        blinkTimer?.invalidate()
        blinkTimer = nil
        alarmSound?.stop()
        alarmSound = nil
        statusItem.button?.alphaValue = 1
    }

    // The timer stays at zero ("ringing") until the user acknowledges it
    // via the alert, the menu, or Stop, as long as something is still
    // blinking or looping; otherwise it drops straight back to the clock.
    func finishTimer() {
        let defaults = UserDefaults.standard
        anchor = nil
        accumulated = timerTotal
        ringing = true
        timer?.invalidate()
        updateMenu()
        updateTime()

        if defaults.bool(forKey: "TimerPlaySound") {
            alarmSound = systemAlertSound()
            alarmSound?.loops = defaults.bool(forKey: "TimerRepeatSound")
            alarmSound?.play()
        }
        if defaults.bool(forKey: "TimerBlink") {
            let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let button = self?.statusItem.button else { return }
                button.alphaValue = button.alphaValue < 1 ? 1 : 0.2
            }
            RunLoop.main.add(t, forMode: .common)
            blinkTimer = t
        }

        if defaults.bool(forKey: "TimerShowAlert") {
            let response = TimerFinishedWindow(duration: timerTotal).runModal()
            stop()
            if response == .continue { showTimerSettings() }
        } else if blinkTimer == nil && alarmSound?.loops != true {
            // Drop the reference first so a one-shot sound plays out.
            alarmSound = nil
            stop()
        }
    }

    // The user's chosen alert sound is in the global domain, but the key
    // only exists once they have changed it from the default.
    func systemAlertSound() -> NSSound? {
        if let path = UserDefaults.standard.string(forKey: "com.apple.sound.beep.sound"),
           let sound = NSSound(contentsOfFile: path, byReference: true) {
            return sound
        }
        return NSSound(named: "Glass")?.copy() as? NSSound
    }

    @objc func showTimerSettings() {
        guard TimerSettingsWindow().run() else { return }
        let duration = UserDefaults.standard.double(forKey: "TimerDuration")
        guard duration >= 1 else { return }
        timerTotal = duration
        start(.timer)
    }

    @objc func changeTimeZone(_ sender: NSMenuItem) {
        if let identifier = sender.representedObject as? String,
           let newZone = TimeZone(identifier: identifier) {
            formatter.timeZone = newZone
            updateTime()
            currentZoneMenuItem.title = "\(identifier)"
            UserDefaults.standard.set(identifier, forKey: "SelectedTimeZone")
        }
    }
    @objc func terminate() {
        NSApp.terminate(nil)
    }
}

// Shared plumbing for the hand-laid-out modal dialogs. Frames are given
// top-down; `place` converts to AppKit's bottom-up coordinates.
class ModalPanel: NSObject, NSWindowDelegate {
    let panel: NSPanel

    init(width: CGFloat, height: CGFloat, style: NSWindow.StyleMask) {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: width, height: height),
                        styleMask: style, backing: .buffered, defer: false)
        super.init()
        panel.isReleasedWhenClosed = false
        panel.delegate = self
    }

    func place(_ view: NSView, x: CGFloat, top: CGFloat, w: CGFloat, h: CGFloat) {
        let height = panel.contentView!.bounds.height
        view.frame = NSRect(x: x, y: height - top - h, width: w, height: h)
        panel.contentView!.addSubview(view)
    }

    func runModal() -> NSApplication.ModalResponse {
        panel.center()
        NSApp.activate(ignoringOtherApps: true)
        let response = NSApp.runModal(for: panel)
        panel.orderOut(nil)
        return response
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.stopModal(withCode: .cancel)
        return false
    }

    @objc func confirm() {
        NSApp.stopModal(withCode: .OK)
    }

    @objc func cancel() {
        NSApp.stopModal(withCode: .cancel)
    }
}

// Shown when the timer hits zero. Hand-built rather than NSAlert because
// NSAlert always shows an icon, falling back to the app's own.
class TimerFinishedWindow: ModalPanel {
    init(duration: TimeInterval) {
        let width: CGFloat = 420
        super.init(width: width, height: 120, style: [.titled])

        let title = NSTextField(labelWithString: "Timer Complete")
        title.font = NSFont.boldSystemFont(ofSize: NSFont.systemFontSize)
        place(title, x: 20, top: 20, w: width - 40, h: 17)
        place(NSTextField(labelWithString: "Your timer for \(spelledDuration(duration)) has finished."),
              x: 20, top: 46, w: width - 40, h: 17)

        let ok = NSButton(title: "OK", target: self, action: #selector(confirm))
        ok.keyEquivalent = "\r"
        // Same margin and gap as the settings buttons: bezels sit ~7pt
        // inside their frames, so OK overhangs and the frames touch.
        place(ok, x: width - 96, top: 76, w: 80, h: 28)
        let restart = NSButton(title: "Restart Timer…", target: self, action: #selector(restart))
        place(restart, x: width - 236, top: 76, w: 140, h: 28)
    }

    @objc func restart() {
        NSApp.stopModal(withCode: .continue)
    }
}

// Timer settings dialog.
class TimerSettingsWindow: ModalPanel, NSTextFieldDelegate {
    static let width: CGFloat = 360
    static let height: CGFloat = 326
    // parent checkbox key -> sub-option it enables
    static let dependents = ["TimerPlaySound": "TimerRepeatSound"]

    var fields: [NSTextField] = []
    var steppers: [NSStepper] = []
    var checkboxes: [String: NSButton] = [:]

    init() {
        super.init(width: Self.width, height: Self.height, style: [.titled, .closable])
        let defaults = UserDefaults.standard
        panel.title = "Timer Settings"

        // countdown box: three field+stepper groups with captions
        let box = NSBox()
        box.titlePosition = .noTitle
        place(box, x: 120, top: 20, w: 220, h: 68)
        place(NSTextField(labelWithString: "Countdown:"), x: 20, top: 35, w: 95, h: 17)

        let total = Int(defaults.double(forKey: "TimerDuration"))
        let values = [min(total / 3600, 99), total / 60 % 60, total % 60]
        let maxima = [99, 59, 59]
        let captions = ["Hours", "Minutes", "Seconds"]
        for i in 0..<3 {
            let x = 134 + CGFloat(i) * 69

            let number = NumberFormatter()
            number.minimumIntegerDigits = 2
            number.allowsFloats = false
            number.minimum = 0
            number.maximum = NSNumber(value: maxima[i])
            let field = NSTextField()
            field.formatter = number
            field.alignment = .center
            field.integerValue = values[i]
            field.delegate = self
            place(field, x: x, top: 33, w: 34, h: 22)
            fields.append(field)

            let stepper = NSStepper()
            stepper.maxValue = Double(maxima[i])
            stepper.integerValue = values[i]
            stepper.tag = i
            stepper.target = self
            stepper.action = #selector(stepperChanged(_:))
            place(stepper, x: x + 36, top: 30, w: 19, h: 28)
            steppers.append(stepper)

            let caption = NSTextField(labelWithString: captions[i])
            caption.alignment = .center
            place(caption, x: x - 6, top: 61, w: 67, h: 17)

            if i < 2 {
                place(NSTextField(labelWithString: ":"), x: x + 60, top: 34, w: 8, h: 17)
            }
        }

        place(NSTextField(labelWithString: "When timer reaches 00:00:00:"),
              x: 20, top: 106, w: Self.width - 40, h: 17)
        let options: [(String, String, CGFloat)] = [
            ("Blink in menu bar", "TimerBlink", 0),
            ("Play system alert sound", "TimerPlaySound", 0),
            ("Repeat alert sound", "TimerRepeatSound", 24),
            ("Show alert window", "TimerShowAlert", 0),
        ]
        for (i, (title, key, indent)) in options.enumerated() {
            addCheckbox(title, key: key, x: 92 + indent, top: 130 + CGFloat(i) * 24)
        }
        addCheckbox("Display seconds in menu bar", key: "DisplaySeconds", x: 20, top: 244)
        syncDependents()

        let start = NSButton(title: "Start", target: self, action: #selector(confirm))
        start.keyEquivalent = "\r"
        // Bezels sit ~7pt inside their frames, so Start overhangs the margin
        // to line up with the countdown box, and touching frames leave a
        // ~13pt visible gap.
        place(start, x: Self.width - 116, top: 280, w: 100, h: 28)
        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancel))
        cancel.keyEquivalent = "\u{1b}"
        place(cancel, x: Self.width - 216, top: 280, w: 100, h: 28)

        panel.initialFirstResponder = fields[0]
    }

    func addCheckbox(_ title: String, key: String, x: CGFloat, top: CGFloat) {
        let box = NSButton(checkboxWithTitle: title, target: self, action: #selector(syncDependents))
        box.state = UserDefaults.standard.bool(forKey: key) ? .on : .off
        box.sizeToFit()
        place(box, x: x, top: top, w: box.frame.width, h: 18)
        checkboxes[key] = box
    }

    @objc func syncDependents() {
        for (parent, child) in Self.dependents {
            checkboxes[child]?.isEnabled = checkboxes[parent]?.state == .on
        }
    }

    @objc func stepperChanged(_ sender: NSStepper) {
        fields[sender.tag].integerValue = sender.integerValue
    }

    // Parse the raw text rather than integerValue, which would push the
    // formatter onto a half-typed value.
    func controlTextDidChange(_ obj: Notification) {
        guard let field = obj.object as? NSTextField,
              let i = fields.firstIndex(of: field) else { return }
        steppers[i].integerValue = min(Int(field.stringValue) ?? 0, Int(steppers[i].maxValue))
    }

    /// Shows the dialog modally and saves its values when confirmed.
    ///
    /// Returns:
    ///     Whether the user pressed Start.
    func run() -> Bool {
        guard runModal() == .OK else { return false }

        let defaults = UserDefaults.standard
        let h = fields[0].integerValue, m = fields[1].integerValue, s = fields[2].integerValue
        defaults.set(Double(h * 3600 + m * 60 + s), forKey: "TimerDuration")
        for (key, box) in checkboxes {
            defaults.set(box.state == .on, forKey: key)
        }
        return true
    }

    // Ending editing first runs the formatter, so an out-of-range value
    // (minutes > 59) keeps the dialog open instead of being saved.
    override func confirm() {
        guard panel.makeFirstResponder(nil) else { return }
        super.confirm()
    }
}

// self-check: ./MenuClock --selftest
if CommandLine.arguments.contains("--selftest") {
    precondition(formatDuration(0) == "00:00:00")
    precondition(formatDuration(600) == "00:10:00")
    precondition(formatDuration(3661) == "01:01:01")
    precondition(formatDuration(-5) == "00:00:00")
    precondition(formatDuration(3661, showSeconds: false) == "01:01")
    precondition(timerDisplaySeconds(total: 600, elapsed: 0) == 600)
    precondition(timerDisplaySeconds(total: 600, elapsed: 0.3) == 600)
    precondition(timerDisplaySeconds(total: 600, elapsed: 599.5) == 1)
    precondition(timerDisplaySeconds(total: 600, elapsed: 600) == 0)
    precondition(spelledDuration(600) == "10 minutes")
    precondition(spelledDuration(5400) == "1 hour, 30 minutes")
    print("selftest ok")
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
