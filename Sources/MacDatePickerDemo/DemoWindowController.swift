import AppKit

/// A view whose origin is at the top, so the rows start under the title bar.
final class DemoDocumentView: NSView {
    override var isFlipped: Bool { true }
}

/// The one window: the sections in a sidebar, and the rows of the selected section beside it.
final class DemoWindowController: NSWindowController, NSTableViewDataSource, NSTableViewDelegate {
    var settings = DemoSettings() {
        didSet { if settings != oldValue { showSection() } }
    }

    private let sidebar = NSTableView()
    private let scroll = NSScrollView()
    /// The rows of the selected section, with the system's margin around them.
    let rows = DemoDocumentView()

    convenience init() {
        let window = NSWindow(
            contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered,
            defer: true)
        window.title = DemoText.windowTitle
        window.isReleasedWhenClosed = false
        self.init(window: window)

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(DemoText.appName))
        sidebar.addTableColumn(column)
        sidebar.headerView = nil
        sidebar.style = .sourceList
        sidebar.dataSource = self
        sidebar.delegate = self
        let list = NSScrollView()
        list.documentView = sidebar
        list.drawsBackground = false

        rows.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = rows
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.drawsBackground = false
        let clip = scroll.contentView
        NSLayoutConstraint.activate([
            rows.topAnchor.constraint(equalTo: clip.topAnchor),
            rows.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            rows.widthAnchor.constraint(greaterThanOrEqualTo: clip.widthAnchor),
        ])

        let split = NSSplitViewController()
        split.addSplitViewItem(NSSplitViewItem(sidebarWithViewController: Self.controller(showing: list)))
        split.addSplitViewItem(NSSplitViewItem(viewController: Self.controller(showing: scroll)))
        window.contentViewController = split

        sidebar.reloadData()
        sidebar.selectRowIndexes([0], byExtendingSelection: false)
        showSection()
        sizeWindow()
    }

    private static func controller(showing view: NSView) -> NSViewController {
        let controller = NSViewController()
        controller.view = view
        return controller
    }

    // MARK: Sections

    var sectionIndex: Int {
        get { max(sidebar.selectedRow, 0) }
        set { sidebar.selectRowIndexes([newValue], byExtendingSelection: false) }
    }

    /// Builds the rows of the selected section again, with the settings of the Debug menu.
    private func showSection() {
        window?.appearance = settings.appearance
        for view in rows.subviews { view.removeFromSuperview() }
        let grid = DemoSectionGrid.view(for: DemoSection.all[sectionIndex], settings: settings)
        rows.userInterfaceLayoutDirection = settings.appKitDirection
        rows.addSubview(grid)
        let margin: CGFloat = 2
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalToSystemSpacingBelow: rows.topAnchor, multiplier: margin),
            grid.leadingAnchor.constraint(equalToSystemSpacingAfter: rows.leadingAnchor, multiplier: margin),
            rows.trailingAnchor.constraint(
                greaterThanOrEqualToSystemSpacingAfter: grid.trailingAnchor, multiplier: margin),
            rows.bottomAnchor.constraint(equalToSystemSpacingBelow: grid.bottomAnchor, multiplier: margin),
        ])
        rows.layoutSubtreeIfNeeded()
        rows.scroll(.zero)
    }

    /// The width of the widest section beside the sidebar and the height of the screen, so one
    /// screen shows a few rows and never a horizontal scroller.
    private func sizeWindow() {
        guard let window, let screen = NSScreen.main?.visibleFrame else { return }
        let widest = DemoSection.all.map {
            DemoSectionGrid.view(for: $0, settings: settings).fittingSize.width
        }
        window.setContentSize(screen.size)
        window.layoutIfNeeded()
        let margins = rows.fittingSize.width - widest[sectionIndex]
        let beside = (window.contentView?.bounds.width ?? 0) - scroll.contentView.bounds.width
        let width = min(screen.width, (widest.max() ?? 0) + margins + beside)
        window.setContentSize(CGSize(width: width, height: screen.height))
        window.center()
    }

    func numberOfRows(in tableView: NSTableView) -> Int { DemoSection.all.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = NSTableCellView()
        let text = AppKitCells.label(DemoSection.all[row].title)
        text.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(text)
        cell.textField = text
        NSLayoutConstraint.activate([
            text.leadingAnchor.constraint(equalTo: cell.leadingAnchor),
            text.trailingAnchor.constraint(lessThanOrEqualTo: cell.trailingAnchor),
            text.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
        ])
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        showSection()
    }
}
