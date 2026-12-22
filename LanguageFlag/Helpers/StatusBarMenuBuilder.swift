import Cocoa

final class StatusBarMenuBuilder {

    struct Layout {

        let id: String
        let name: String
        let image: NSImage?
    }

    @MainActor
    func update(_ menu: NSMenu, target: AnyObject, layouts: [Layout], currentID: String, paused: Bool) {
        menu.removeAllItems()
        let byName = Dictionary(grouping: layouts, by: \.name)
        for layout in layouts.sorted(by: Self.sortLayouts) {
            let namesakes = byName[layout.name] ?? []
            let title = Self.title(for: layout, among: namesakes)
            let item = menu.addItem(withTitle: title, action: #selector(StatusBarManager.switchToLayout(_:)), keyEquivalent: "")
            item.representedObject = layout.id
            item.target = target
            item.state = layout.id == currentID ? .on : .off
            item.image = layout.image ?? NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        }
        if !layouts.isEmpty { menu.addItem(.separator()) }

        #if FEATURE_GROUPS
        let groups = LayoutGroupManager.shared.getGroups()
        if !groups.isEmpty {
            let groupsMenu = NSMenu()

            for group in groups {
                let groupItem = NSMenuItem(title: group.name, action: #selector(StatusBarManager.activateGroup(_:)), keyEquivalent: "")
                groupItem.representedObject = group
                groupItem.target = target
                groupsMenu.addItem(groupItem)
            }

            let groupsMenuItem = menu.addItem(withTitle: "Layout Groups", action: nil, keyEquivalent: "")
            menu.setSubmenu(groupsMenu, for: groupsMenuItem)

            menu.addItem(NSMenuItem.separator())
        }
        #endif

        let pauseTitle = paused ? "Resume Indicator" : "Pause Indicator for 1 Hour"
        let pause = menu.addItem(withTitle: pauseTitle, action: #selector(StatusBarManager.togglePause(_:)), keyEquivalent: "")
        pause.target = target
        pause.image = NSImage(systemSymbolName: paused ? "play" : "pause", accessibilityDescription: nil)
        pause.toolTip = "Pause or resume popups and sounds. The menu bar flag stays up to date."
        menu.addItem(.separator())

        let prefs = menu.addItem(withTitle: "Preferences...", action: #selector(StatusBarManager.openPreferences), keyEquivalent: ",")
        prefs.target = target
        prefs.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        #if DIRECT_DISTRIBUTION
        DirectUpdates.shared.addMenuItem(to: menu)
        #endif
        let quit = menu.addItem(withTitle: "Quit LanguageFlag", action: #selector(StatusBarManager.exitApplication), keyEquivalent: "q")
        quit.target = target
    }

    private static func sortLayouts(_ lhs: Layout, _ rhs: Layout) -> Bool {
        let order = lhs.name.localizedStandardCompare(rhs.name)
        return order == .orderedSame ? lhs.id < rhs.id : order == .orderedAscending
    }

    private static func title(for layout: Layout, among namesakes: [Layout]) -> String {
        guard !layout.name.isEmpty else { return layout.id }
        guard namesakes.count > 1 else { return layout.name }
        let suffix = layout.id.split(separator: ".").last ?? Substring(layout.id)
        let ambiguous = namesakes.contains { $0.id != layout.id && $0.id.split(separator: ".").last == suffix }
        let qualifier = ambiguous ? layout.id : String(suffix)
        return "\(layout.name) (\(qualifier))"
    }
}
