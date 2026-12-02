import SwiftUI

struct InstallerFile: Identifiable, Hashable {
    var id: String { path }
    let path: String
    let bytes: Int64
    let modified: Date

    /// The file name; Homebrew's "<sha256>--name" downloads lose the hash, as in Mole.
    var name: String {
        let name = (path as NSString).lastPathComponent
        guard source == "Homebrew", let r = name.range(of: "^[0-9a-f]{64}--", options: .regularExpression) else { return name }
        return String(name[r.upperBound...])
    }

    /// Where the file was found, like Mole's `get_source_display`, in the user's language.
    var source: String {
        let dir = (path as NSString).deletingLastPathComponent
        let home = NSHomeDirectory()
        let places: [(String, String)] = [
            (home + "/Downloads", String(localized: "Downloads")), (home + "/Desktop", String(localized: "Desktop")),
            (home + "/Documents", String(localized: "Documents")), (home + "/Public", String(localized: "Public")),
            (home + "/Library/Downloads", String(localized: "Library")), ("/Users/Shared", String(localized: "Shared")),
            (home + "/Library/Caches/Homebrew", "Homebrew"),
            (home + "/Library/Mobile Documents/com~apple~CloudDocs/Downloads", "iCloud"),
            (home + "/Library/Containers/com.apple.mail", String(localized: "Mail")),
        ]
        if let place = places.first(where: { dir.hasPrefix($0.0) }) { return place.1 }
        if dir.contains("Telegram Desktop") { return "Telegram" }
        return (dir as NSString).lastPathComponent
    }
}

/// Finds installer files the way Mole's `installer` command does (bin/installer.sh).
enum InstallerScanner {
    /// Mole's `INSTALLER_SCAN_PATHS`, each searched two levels deep.
    static let folders = [
        "~/Downloads", "~/Desktop", "~/Documents", "~/Public", "~/Library/Downloads",
        "/Users/Shared", "/Users/Shared/Downloads", "~/Library/Caches/Homebrew",
        "~/Library/Mobile Documents/com~apple~CloudDocs/Downloads",
        "~/Library/Containers/com.apple.mail/Data/Library/Mail Downloads",
        "~/Library/Application Support/Telegram Desktop", "~/Downloads/Telegram Desktop",
    ].map { ($0 as NSString).expandingTildeInPath }

    static let kinds: Set<String> = ["dmg", "pkg", "mpkg", "iso", "xip"]

    nonisolated static func isInstaller(_ path: String) -> Bool {
        let ext = (path as NSString).pathExtension.lowercased()
        if kinds.contains(ext) { return true }
        return ext == "zip" && zipCarriesInstaller(path)
    }

    /// Mole's `is_installer_zip`: one of the first 50 entries is an app, package, disk image or xip.
    /// An unreadable zip, or one that takes over 3 seconds to list (an iCloud file still to
    /// download), does not count.
    nonisolated static func zipCarriesInstaller(_ path: String) -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/zipinfo")
        p.arguments = ["-1", path]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return false }
        let timer = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 3, execute: timer)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        timer.cancel()
        guard p.terminationStatus == 0 else { return false }
        return String(decoding: data, as: UTF8.self).split(separator: "\n").prefix(50)
            .contains { $0.range(of: "\\.(app|pkg|dmg|xip)(/|$)", options: .regularExpression) != nil }
    }

    nonisolated static func scan() -> [InstallerFile] {
        var seen = Set<String>()
        var found: [InstallerFile] = []
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey, .isSymbolicLinkKey]
        for folder in folders {
            // Like `find -maxdepth 2 -type f`: hidden files count; folders, links and deeper files do not.
            guard let e = FileManager.default.enumerator(at: URL(fileURLWithPath: folder), includingPropertiesForKeys: keys) else { continue }
            for case let url as URL in e {
                if e.level >= 2 { e.skipDescendants() }
                guard let v = try? url.resourceValues(forKeys: Set(keys)), v.isRegularFile == true, v.isSymbolicLink != true,
                      !seen.contains(url.path), isInstaller(url.path) else { continue }
                seen.insert(url.path)
                found.append(.init(path: url.path, bytes: Int64(v.fileSize ?? 0), modified: v.contentModificationDate ?? .distantPast))
            }
        }
        return found.sorted { $0.bytes > $1.bytes }
    }
}

@MainActor
final class InstallerStore: ObservableObject {
    @Published var files: [InstallerFile]?
    @Published var scanning = false
    private(set) var checkedAt: Date?
    var onBusyChange: ((Bool) -> Void)?

    func load() async {
        guard !scanning else { return }
        scanning = true
        onBusyChange?(true)
        files = await Task.detached { InstallerScanner.scan() }.value
        checkedAt = Date()
        scanning = false
        onBusyChange?(false)
    }
}

struct InstallersPage: View {
    @ObservedObject var store: InstallerStore
    @ViewState private var selected = Set<String>()
    @ViewState private var confirm: ConfirmAction?
    @ViewState private var failed: [String] = []

    private var files: [InstallerFile]? { store.files }
    private var total: Int64 { (files ?? []).map(\.bytes).reduce(0, +) }
    private var selectedBytes: Int64 { (files ?? []).filter { selected.contains($0.path) }.map(\.bytes).reduce(0, +) }
    private var allSelected: Bool { !selected.isEmpty && selected.count == (files?.count ?? 0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HeroCard(glow: .ember, label: "Installer files", bytes: files.map { _ in total },
                     detail: files.map { $0.isEmpty ? String(localized: "No disk images or packages in Downloads, Desktop, Documents, iCloud, Mail and more.")
                                                    : String(localized: "\($0.count) disk images and packages in Downloads, Desktop, Documents, iCloud, Mail and more.") }
                        ?? "Looks in Downloads, Desktop, Documents, iCloud, Mail and more.",
                     scanning: store.scanning, progress: "Looking in Downloads, Desktop, Documents, iCloud, Mail and more",
                     checked: store.checkedAt) {
                Button("Rescan") { Task { await load() } }.buttonStyle(.pillSecondary).disabled(store.scanning)
                    .keyboardShortcut("r", modifiers: .command)
                Button(L(allSelected ? "Select none" : "Select all")) {
                    selected = allSelected ? [] : Set((files ?? []).map(\.path))
                }
                .buttonStyle(.pillSecondary)
                .disabled((files ?? []).isEmpty)
            }

            if !failed.isEmpty {
                Label(String(localized: "\(failed.count) files could not be moved to the Trash: ")
                      + failed.map { ($0 as NSString).lastPathComponent }.prefix(3).joined(separator: ", "),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12.5)).foregroundStyle(Theme.danger)
            }

            if let files, files.isEmpty {
                EmptyState(symbol: "checkmark.seal", text: "No installer files left behind.")
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 360), spacing: 14)], spacing: 14) {
                ForEach(files ?? []) { file in
                    SelectTile(selected: selected.contains(file.path), glow: .ember) { toggle(file) } content: {
                        AppIcon(path: file.path, size: 38)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(file.name).font(.system(size: 13, weight: .medium)).lineLimit(1).truncationMode(.middle)
                            Text("\(file.source) · \(file.modified.formatted(.relative(presentation: .named)))").caption().lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text(file.bytes.bytesText).font(.system(size: 12)).monospacedDigit()
                            .frame(width: 78, alignment: .trailing)
                    }
                    .contextMenu {
                        Button("Show in Finder") { NSWorkspace.shared.selectFile(file.path, inFileViewerRootedAtPath: "") }
                    }
                }
            }
        }
        .bottomBar(!selected.isEmpty) {
            SelectionBar(glow: .ember, title: selected.count == 1 ? String(localized: "1 file · \(selectedBytes.bytesText)")
                                                                 : String(localized: "\(selected.count) files · \(selectedBytes.bytesText)"),
                         subtitle: "They go to the Trash, so you can put them back.", clear: { selected.removeAll() }) {
                Button("Move to Trash") { askToTrash() }.buttonStyle(.pill)
            }
        }
        .confirmation($confirm)
        .onAppear { if store.files == nil { Task { await load() } } }
    }

    private func toggle(_ file: InstallerFile) {
        if selected.contains(file.path) { selected.remove(file.path) } else { selected.insert(file.path) }
    }

    private func load() async {
        await store.load()
        selected.formIntersection(Set((store.files ?? []).map(\.path)))
    }

    private func askToTrash() {
        confirm = .init(title: selected.count == 1 ? String(localized: "Move 1 installer to the Trash?")
                                                    : String(localized: "Move \(selected.count) installers to the Trash?"),
                        message: String(localized: "\(selectedBytes.bytesText). You can restore them from the Trash."),
                        button: "Move to Trash") {
            failed = Trash.move(Array(selected))
            selected.removeAll()
            Task { await load() }
        }
    }
}
