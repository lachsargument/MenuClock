/**
 * Copyright (c) 2026 Salmonization
 *
 * This source code is licensed under the BSD 2-Clause License
 * which you can find it in the LICENSE file in the root directory of this source tree.
 */

import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var timer: Timer?
    let formatter = DateFormatter()
    var currentZoneMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let savedZoneIdentifier = UserDefaults.standard.string(forKey: "SelectedTimeZone") ?? "GMT"
        formatter.timeZone = TimeZone(identifier: savedZoneIdentifier)
        formatter.dateFormat = "HH:mm:ss"

        if let button = statusItem.button {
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
        let identifiers = TimeZone.knownTimeZoneIdentifiers.sorted()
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
        // Quit
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(terminate), keyEquivalent: "q"))

        statusItem.menu = menu
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateTime()
        }
    }

    @objc func updateTime() {
        if let button = statusItem.button {
            button.title = formatter.string(from: Date())
        }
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

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
