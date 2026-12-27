import Cocoa

/// Settings › Permissions: every permission AltTab checks, whether it is required or nice to
/// have, its live status, and a button to grant it or to open its System Settings pane. The status follows tccd's
/// change notification through `SystemPermissions`, which calls `refresh()`.
class PermissionsTab {
    private struct Entry {
        let need: PermissionsArea.Need
        let status: () -> PermissionStatus
        let grant: () -> Void
        let paneUrl: String
        let statusLabel = NSTextField(labelWithString: "")
        let button = NSButton(title: "", target: nil, action: nil)
    }

    private static var entries = [Entry]()
    private static var activationObserver: NSObjectProtocol?

    static func initTab() -> NSView {
        let accessibility = Entry(need: .required, status: { AccessibilityPermission.status },
            grant: { AccessibilityPermission.request() },
            paneUrl: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        let screenRecording = Entry(need: .niceToHave, status: { ScreenRecordingPermission.status },
            grant: {
                ScreenRecordingPermission.request()
                ScreenRecordingPermission.unwaive()
            },
            paneUrl: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
        let notifications = Entry(need: .niceToHave, status: { NotificationsPermission.status },
            grant: { NotificationsPermission.request { refresh() } },
            paneUrl: NotificationsPermission.paneUrl)
        entries = [accessibility, screenRecording, notifications]
        let table = TableGroupView(subTitle: NSLocalizedString("Required permissions let AltTab work at all; nice-to-have ones add features. The status updates as soon as you change it in System Settings.", comment: ""),
            width: SettingsWindow.contentWidth)
        addRow(table, accessibility, PermissionsWindow.accessibilityPermissionName(),
            NSLocalizedString("AltTab requires this permission to focus windows for you.", comment: "Permissions window"))
        addRow(table, screenRecording, NSLocalizedString("Screen Recording", comment: ""),
            NSLocalizedString("AltTab requires this permission to show you pictures of each window.", comment: "Permissions window"))
        addRow(table, notifications, NSLocalizedString("Notifications", comment: ""),
            NSLocalizedString("Lets AltTab tell you when one of its permissions is turned off.", comment: ""))
        if activationObserver == nil {
            activationObserver = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
                NotificationsPermission.update { refresh() }
            }
        }
        NotificationsPermission.update { refresh() }
        refresh()
        return table
    }

    private static func addRow(_ table: TableGroupView, _ entry: Entry, _ name: String, _ why: String) {
        let need = entry.need == .required ? NSLocalizedString("Required", comment: "") : NSLocalizedString("Nice to have", comment: "")
        entry.button.bezelStyle = .rounded
        entry.button.onAction = { _ in
            if PermissionsArea.row(entry.status(), need: entry.need).action == .grant {
                entry.grant()
            } else {
                NSWorkspace.shared.open(URL(string: entry.paneUrl)!)
            }
        }
        table.addRow(TableGroupView.Row(leftTitle: name + " · " + need, subTitle: why, rightViews: [entry.statusLabel, entry.button]))
    }

    static func refresh() {
        for entry in entries {
            let row = PermissionsArea.row(entry.status(), need: entry.need)
            let (text, color): (String, NSColor) = switch row.badge {
                case .allowed: (NSLocalizedString("Allowed", comment: ""), .systemGreen)
                case .missingRequired: (NSLocalizedString("Not allowed", comment: ""), .systemRed)
                case .missingNiceToHave: (NSLocalizedString("Not allowed", comment: ""), .systemOrange)
                case .skipped: (NSLocalizedString("Skipped", comment: ""), .secondaryLabelColor)
            }
            entry.statusLabel.stringValue = "● " + text
            entry.statusLabel.textColor = color
            entry.button.title = row.action == .grant
                ? NSLocalizedString("Grant permission", comment: "Permissions window button")
                : NSLocalizedString("Open System Settings", comment: "")
        }
    }

    static func cleanup() {
        entries.removeAll()
        NotificationCenter.default.removeObserver(&activationObserver)
    }
}
