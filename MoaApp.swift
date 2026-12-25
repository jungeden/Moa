import Cocoa
import Carbon

struct ClipEntry: Codable, Identifiable {
    var id = UUID()
    var text: String
    var copiedAt = Date()
    var pinned = false
}

struct QuickNote: Codable, Identifiable {
    var id = UUID()
    var text = ""
    var background = "system"
    var transparency = 0.15
    var textColor = "system"
    var alwaysOnTop = true
    var footerText = "임시 메모 · 닫으면 삭제"
    var width = 390.0
    var height = 340.0
    // 서체: "system"이면 시스템 기본 서체, 그 외에는 PostScript 이름(예: "NanumMyeongjo").
    var fontName = "system"
    var fontSize = 14.0
    // true: 다른 곳에서 복사한 글의 서식(서체·색·굵기 등)을 그대로 붙여넣기 / false: 서식 없이 글자만 붙여넣기.
    // 기존 동작(서식 유지)을 바꾸지 않도록 기본값은 true입니다.
    var keepsPasteFormatting = true
    var createdAt = Date()

    init(id: UUID = UUID(), text: String = "", background: String = "system", transparency: Double = 0.15, textColor: String = "system", alwaysOnTop: Bool = true, footerText: String = "임시 메모 · 닫으면 삭제", width: Double = 390, height: Double = 340, fontName: String = "system", fontSize: Double = 14, keepsPasteFormatting: Bool = true, createdAt: Date = Date()) {
        self.id = id; self.text = text; self.background = background; self.transparency = transparency; self.textColor = textColor; self.alwaysOnTop = alwaysOnTop; self.footerText = footerText; self.width = width; self.height = height; self.fontName = fontName; self.fontSize = fontSize; self.keepsPasteFormatting = keepsPasteFormatting; self.createdAt = createdAt
    }
    private enum CodingKeys: String, CodingKey { case id, text, background, transparency, textColor, alwaysOnTop, footerText, width, height, fontName, fontSize, keepsPasteFormatting, createdAt }
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        text = try values.decodeIfPresent(String.self, forKey: .text) ?? ""
        background = try values.decodeIfPresent(String.self, forKey: .background) ?? "system"
        transparency = try values.decodeIfPresent(Double.self, forKey: .transparency) ?? 0.15
        textColor = try values.decodeIfPresent(String.self, forKey: .textColor) ?? "system"
        alwaysOnTop = try values.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? true
        footerText = try values.decodeIfPresent(String.self, forKey: .footerText) ?? "임시 메모 · 닫으면 삭제"
        width = try values.decodeIfPresent(Double.self, forKey: .width) ?? 390
        height = try values.decodeIfPresent(Double.self, forKey: .height) ?? 340
        fontName = try values.decodeIfPresent(String.self, forKey: .fontName) ?? "system"
        fontSize = try values.decodeIfPresent(Double.self, forKey: .fontSize) ?? 14
        keepsPasteFormatting = try values.decodeIfPresent(Bool.self, forKey: .keepsPasteFormatting) ?? true
        createdAt = try values.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

struct NoteSettings: Codable {
    var background = "system"
    var transparency = 0.15
    var textColor = "system"
    var alwaysOnTop = true
    var footerText = "임시 메모 · 닫으면 삭제"
    var width = 390.0
    var height = 340.0
    var fontName = "system"
    var fontSize = 14.0
    var keepsPasteFormatting = true
    private enum CodingKeys: String, CodingKey { case background, transparency, textColor, alwaysOnTop, footerText, width, height, fontName, fontSize, keepsPasteFormatting }
    init(background: String = "system", transparency: Double = 0.15, textColor: String = "system", alwaysOnTop: Bool = true, footerText: String = "임시 메모 · 닫으면 삭제", width: Double = 390, height: Double = 340, fontName: String = "system", fontSize: Double = 14, keepsPasteFormatting: Bool = true) {
        self.background = background; self.transparency = transparency; self.textColor = textColor; self.alwaysOnTop = alwaysOnTop; self.footerText = footerText; self.width = width; self.height = height; self.fontName = fontName; self.fontSize = fontSize; self.keepsPasteFormatting = keepsPasteFormatting
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        background = try c.decodeIfPresent(String.self, forKey: .background) ?? "system"
        transparency = try c.decodeIfPresent(Double.self, forKey: .transparency) ?? 0.15
        textColor = try c.decodeIfPresent(String.self, forKey: .textColor) ?? "system"
        alwaysOnTop = try c.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? true
        footerText = try c.decodeIfPresent(String.self, forKey: .footerText) ?? "임시 메모 · 닫으면 삭제"
        width = try c.decodeIfPresent(Double.self, forKey: .width) ?? 390
        height = try c.decodeIfPresent(Double.self, forKey: .height) ?? 340
        fontName = try c.decodeIfPresent(String.self, forKey: .fontName) ?? "system"
        fontSize = try c.decodeIfPresent(Double.self, forKey: .fontSize) ?? 14
        keepsPasteFormatting = try c.decodeIfPresent(Bool.self, forKey: .keepsPasteFormatting) ?? true
    }
}

@MainActor
final class MoaStore {
    var entries: [ClipEntry] = [] { didSet { saveHistory(); onChange?() } }
    private(set) var notes: [QuickNote] = []
    var noteSettings = NoteSettings() { didSet { saveNoteSettings() } }
    var recording = true { didSet { onChange?() } }
    var onChange: (() -> Void)?
    private var lastSeen = ""
    private var lastPasteboardChangeCount: Int = 0
    private let folder: URL
    private var historyURL: URL { folder.appendingPathComponent("history.json") }
    private var settingsURL: URL { folder.appendingPathComponent("settings.json") }
    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = base.appendingPathComponent("Moa", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: historyURL), let saved = try? JSONDecoder().decode([ClipEntry].self, from: data) { entries = saved }
        // Note bodies are intentionally session-only. Older notes.json/note.txt
        // files are left untouched, but never loaded into new sessions.
        if let data = try? Data(contentsOf: settingsURL), let savedSettings = try? JSONDecoder().decode(NoteSettings.self, from: data) { noteSettings = savedSettings }
        lastSeen = NSPasteboard.general.string(forType: .string) ?? ""
        lastPasteboardChangeCount = NSPasteboard.general.changeCount
    }
    func capture(_ text: String, force: Bool = false) {
        guard recording, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, force || text != lastSeen else { return }
        lastSeen = text
        entries.insert(ClipEntry(text: text), at: 0)
        if entries.count > 80 { let pinned = entries.filter(\.pinned); entries = pinned + Array(entries.filter {!$0.pinned}.prefix(max(0, 80 - pinned.count))) }
    }
    func captureLatestPasteboard() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastPasteboardChangeCount else { return }
        lastPasteboardChangeCount = pasteboard.changeCount
        if let text = pasteboard.string(forType: .string) { capture(text, force: true) }
    }
    func copied(_ text: String) { lastSeen = text; NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string); lastPasteboardChangeCount = NSPasteboard.general.changeCount }
    func togglePin(_ id: UUID) { guard let i = entries.firstIndex(where: {$0.id == id}) else { return }; entries[i].pinned.toggle(); entries.sort { $0.pinned == $1.pinned ? $0.copiedAt > $1.copiedAt : $0.pinned } }
    func remove(_ id: UUID) { entries.removeAll {$0.id == id} }
    func clearHistory() { entries.removeAll() }
    func makeNote() -> QuickNote { let prefs = noteSettings; let note = QuickNote(background: prefs.background, transparency: prefs.transparency, textColor: prefs.textColor, alwaysOnTop: prefs.alwaysOnTop, footerText: prefs.footerText, width: prefs.width, height: prefs.height, fontName: prefs.fontName, fontSize: prefs.fontSize, keepsPasteFormatting: prefs.keepsPasteFormatting); notes.insert(note, at: 0); return note }
    func updateNote(_ note: QuickNote) { guard let index = notes.firstIndex(where: { $0.id == note.id }) else { return }; notes[index] = note }
    func discardNote(_ id: UUID) { notes.removeAll { $0.id == id } }
    func settings(for note: QuickNote) -> NoteSettings { NoteSettings(background: note.background, transparency: note.transparency, textColor: note.textColor, alwaysOnTop: note.alwaysOnTop, footerText: note.footerText, width: note.width, height: note.height, fontName: note.fontName, fontSize: note.fontSize, keepsPasteFormatting: note.keepsPasteFormatting) }
    private func saveHistory() { if let data = try? JSONEncoder().encode(entries) { try? data.write(to: historyURL, options: .atomic) } }
    private func saveNoteSettings() { if let data = try? JSONEncoder().encode(noteSettings) { try? data.write(to: settingsURL, options: .atomic) } }
}

final class HistoryView: NSView, NSSearchFieldDelegate {
    let store: MoaStore
    var choose: (String) -> Void
    var openNote: () -> Void
    private let search = NSSearchField(frame: .zero)
    private let list = NSStackView(frame: .zero)
    private let scroll = NSScrollView(frame: .zero)
    private let stateButton = NSButton(title: "기록 중지", target: nil, action: nil)
    private let status = NSTextField(labelWithString: "")
    init(store: MoaStore, choose: @escaping (String) -> Void, openNote: @escaping () -> Void) { self.store = store; self.choose = choose; self.openNote = openNote; super.init(frame: .zero); build(); store.onChange = { [weak self] in self?.refresh() }; refresh() }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    private func build() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        let icon = NSImageView(image: NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: nil) ?? NSImage())
        icon.contentTintColor = NSColor(calibratedRed: 0.25, green: 0.40, blue: 0.30, alpha: 1)
        let title = NSTextField(labelWithString: "클립보드 기록"); title.font = .boldSystemFont(ofSize: 17)
        let subtitle = NSTextField(labelWithString: "항목을 누르면 복사하고 원래 앱으로 돌아가요 · ⌘V로 붙여넣기"); subtitle.font = .systemFont(ofSize: 11); subtitle.textColor = .secondaryLabelColor
        let titleStack = NSStackView(views: [title, subtitle]); titleStack.orientation = .vertical; titleStack.alignment = .leading; titleStack.spacing = 3
        stateButton.target = self; stateButton.action = #selector(toggleRecording); stateButton.bezelStyle = .rounded
        let note = NSButton(title: "빠른 메모", target: self, action: #selector(openQuickNote)); note.bezelStyle = .rounded
        let clear = NSButton(title: "모두 지우기", target: self, action: #selector(clearAll)); clear.bezelStyle = .inline
        let header = NSStackView(views: [icon, titleStack, NSView(), note, stateButton, clear]); header.alignment = .centerY; header.spacing = 8
        search.placeholderString = "기록 검색"; search.delegate = self
        list.orientation = .vertical; list.alignment = .leading; list.spacing = 7
        // [전체 클립보드 창 크기 버그 수정]
        // list는 오토레이아웃 제약으로 배치하는 뷰입니다. 이 값을 false로 두지 않으면 AppKit이 현재 frame을
        // "너비 고정" 제약(autoresizing-mask constraint)으로 번역해 아래 너비 제약과 충돌하고, 그 결과 창 너비가
        // 첫 레이아웃 크기에 묶여 가로 크기 조정이 되지 않았습니다.
        list.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = list; scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        status.font = .systemFont(ofSize: 10); status.textColor = .secondaryLabelColor
        let shortcuts = NSTextField(labelWithString: "⌥⌘V 열기 · ⌥⌘N 메모"); shortcuts.font = .monospacedSystemFont(ofSize: 10, weight: .regular); shortcuts.textColor = .tertiaryLabelColor
        let footer = NSStackView(views: [status, NSView(), shortcuts]); footer.spacing = 8
        [header, search, scroll, footer].forEach { addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16), header.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16), header.topAnchor.constraint(equalTo: topAnchor, constant: 15), header.heightAnchor.constraint(equalToConstant: 38),
            search.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16), search.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16), search.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 11),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12), scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12), scroll.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 10), scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -8),
            footer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16), footer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16), footer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10), footer.heightAnchor.constraint(equalToConstant: 16),
            // 스크롤 영역의 위·왼쪽·오른쪽에 붙입니다. 높이는 항목 수에 따라 stack이 알아서 정해지므로 스크롤됩니다.
            list.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
            list.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            list.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor, constant: -4)
        ])
    }
    func controlTextDidChange(_ obj: Notification) { refresh() }
    @objc private func toggleRecording() { store.recording.toggle() }
    @objc private func openQuickNote() { openNote() }
    @objc private func clearAll() { store.clearHistory() }
    func refresh() {
        stateButton.title = store.recording ? "기록 중지" : "기록 시작"
        status.stringValue = store.recording ? "●  이 Mac 안에 최근 80개까지 보관" : "●  기록 일시 정지됨"
        status.textColor = store.recording ? .systemGreen : .secondaryLabelColor
        list.arrangedSubviews.forEach { list.removeArrangedSubview($0); $0.removeFromSuperview() }
        let query = search.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = store.entries.filter { query.isEmpty || $0.text.localizedCaseInsensitiveContains(query) }
        if matched.isEmpty {
            let empty = NSTextField(labelWithString: store.entries.isEmpty ? "복사한 내용이 여기에 쌓여요\n다른 앱에서 텍스트를 복사해보세요." : "검색 결과가 없어요")
            empty.alignment = .center; empty.textColor = .secondaryLabelColor; empty.maximumNumberOfLines = 2
            let holder = NSView(); holder.addSubview(empty); empty.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([empty.centerXAnchor.constraint(equalTo: holder.centerXAnchor), empty.centerYAnchor.constraint(equalTo: holder.centerYAnchor), holder.heightAnchor.constraint(equalToConstant: 110)])
            list.addArrangedSubview(holder)
            holder.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
            return
        }
        for entry in matched {
            let textButton = NSButton(title: "", target: self, action: #selector(selectEntry(_:))); textButton.identifier = NSUserInterfaceItemIdentifier(entry.id.uuidString); textButton.bezelStyle = .rounded; textButton.setButtonType(.momentaryPushIn); textButton.alignment = .left
            let content = entry.text.replacingOccurrences(of: "\n", with: " ")
            let snippet = content.count > 260 ? String(content.prefix(260)) + "…" : content
            textButton.title = "\(snippet)\n\(entry.copiedAt.formatted(date: .omitted, time: .shortened))"
            textButton.font = .systemFont(ofSize: 12); textButton.lineBreakMode = .byTruncatingTail; textButton.toolTip = entry.text
            let pin = NSButton(title: entry.pinned ? "고정" : "고정하기", target: self, action: #selector(pinEntry(_:))); pin.identifier = textButton.identifier; pin.bezelStyle = .inline; pin.toolTip = "고정 / 고정 해제"
            let delete = NSButton(title: "×", target: self, action: #selector(deleteEntry(_:))); delete.identifier = textButton.identifier; delete.bezelStyle = .inline; delete.toolTip = "기록에서 삭제"
            let row = NSStackView(views: [textButton, pin, delete]); row.orientation = .horizontal; row.alignment = .centerY; row.spacing = 6; textButton.setContentHuggingPriority(.defaultLow, for: .horizontal); textButton.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            list.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: list.widthAnchor).isActive = true
        }
    }
    @objc private func selectEntry(_ sender: NSButton) { if let id = UUID(uuidString: sender.identifier?.rawValue ?? ""), let entry = store.entries.first(where: {$0.id == id}) { choose(entry.text) } }
    @objc private func pinEntry(_ sender: NSButton) { if let id = UUID(uuidString: sender.identifier?.rawValue ?? "") { store.togglePin(id) } }
    @objc private func deleteEntry(_ sender: NSButton) { if let id = UUID(uuidString: sender.identifier?.rawValue ?? "") { store.remove(id) } }
}

private final class NoteTextView: NSTextView {
    var onCopyOrCut: (() -> Void)?
    /// true면 다른 곳에서 복사한 글의 서식을 그대로 붙여넣고, false면 글자만 붙여넣습니다(메모의 서체·글자색 유지).
    var keepsPasteFormatting = true

    override func paste(_ sender: Any?) {
        if keepsPasteFormatting { super.paste(sender) } else { pasteAsPlainText(sender) }
    }

    // 끌어다 놓기(드래그 앤 드롭)로 들어오는 서식 있는 글도 같은 설정을 따르게 합니다.
    override var readablePasteboardTypes: [NSPasteboard.PasteboardType] {
        keepsPasteFormatting ? super.readablePasteboardTypes : [.string]
    }

    override func copy(_ sender: Any?) {
        super.copy(sender)
        onCopyOrCut?()
    }

    override func cut(_ sender: Any?) {
        super.cut(sender)
        onCopyOrCut?()
    }
}

final class NoteView: NSView, NSTextViewDelegate {
    private var note: QuickNote
    private let update: (QuickNote) -> Void
    private let sendToNotes: (String) -> Void
    private let copyToHistory: () -> Void
    private let textView = NoteTextView(frame: .zero)
    private let backgroundEffect = NSVisualEffectView(frame: .zero)
    private let footerLabel = NSTextField(labelWithString: "")

    init(note: QuickNote, update: @escaping (QuickNote) -> Void, sendToNotes: @escaping (String) -> Void, copyToHistory: @escaping () -> Void) {
        self.note = note; self.update = update; self.sendToNotes = sendToNotes; self.copyToHistory = copyToHistory
        super.init(frame: .zero)
        build()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build() {
        wantsLayer = true
        backgroundEffect.blendingMode = .behindWindow; backgroundEffect.state = .active
        addSubview(backgroundEffect); backgroundEffect.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([backgroundEffect.leadingAnchor.constraint(equalTo: leadingAnchor), backgroundEffect.trailingAnchor.constraint(equalTo: trailingAnchor), backgroundEffect.topAnchor.constraint(equalTo: topAnchor), backgroundEffect.bottomAnchor.constraint(equalTo: bottomAnchor)])
        textView.allowsUndo = true; textView.delegate = self; textView.string = note.text; textView.onCopyOrCut = copyToHistory
        textView.drawsBackground = false
        // 서체 패널은 앱 메뉴(보기 > 서체 > 다른 서체…)에서 직접 처리하므로, 텍스트뷰가 패널을 건드리지 않게 합니다.
        textView.usesFontPanel = false
        textView.keepsPasteFormatting = note.keepsPasteFormatting
        applyTextAppearance()
        textView.textContainerInset = NSSize(width: 8, height: 8)
        let scroll = NSScrollView(); scroll.documentView = textView; scroll.hasVerticalScroller = true; scroll.drawsBackground = false

        footerLabel.stringValue = note.footerText; footerLabel.font = .systemFont(ofSize: 10); footerLabel.textColor = .secondaryLabelColor
        let notesButton = NSButton(title: "메모에 보내기", target: self, action: #selector(exportToNotes)); notesButton.bezelStyle = .inline
        let footer = NSStackView(views: [footerLabel, NSView(), notesButton]); footer.alignment = .centerY; footer.spacing = 8
        [scroll, footer].forEach { addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8), scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8), scroll.topAnchor.constraint(equalTo: topAnchor, constant: 32), scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -5),
            footer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14), footer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14), footer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10), footer.heightAnchor.constraint(equalToConstant: 28)
        ])
        updateMaterial()
    }

    func textDidChange(_ notification: Notification) { note.text = textView.string; update(note) }
    @objc private func exportToNotes() { sendToNotes(note.text) }
    func apply(_ settings: NoteSettings) {
        note.background = settings.background; note.transparency = settings.transparency; note.textColor = settings.textColor
        note.alwaysOnTop = settings.alwaysOnTop; note.footerText = settings.footerText
        note.fontName = settings.fontName; note.fontSize = settings.fontSize; note.keepsPasteFormatting = settings.keepsPasteFormatting
        textView.keepsPasteFormatting = note.keepsPasteFormatting
        applyTextAppearance(); footerLabel.stringValue = note.footerText
        updateMaterial(); update(note)
    }
    /// 선택한 서체·크기·글자색을 기존 글과 앞으로 입력할 글(typingAttributes)에 모두 적용합니다.
    private func applyTextAppearance() {
        let font = noteFont(name: note.fontName, size: note.fontSize)
        let color = noteColor(note.textColor)
        textView.font = font
        textView.textColor = color
        var attributes = textView.typingAttributes
        attributes[.font] = font; attributes[.foregroundColor] = color
        textView.typingAttributes = attributes
    }
    func updateSize(_ size: NSSize) { note.width = Double(size.width); note.height = Double(size.height); update(note) }
    func pasteText(_ text: String) {
        textView.window?.makeFirstResponder(textView)
        textView.insertText(text, replacementRange: textView.selectedRange())
    }
    private func updateMaterial() {
        switch note.background {
        case "light": backgroundEffect.material = .underWindowBackground
        case "dark": backgroundEffect.material = .hudWindow
        default: backgroundEffect.material = .popover
        }
        backgroundEffect.alphaValue = note.background == "system" ? 1 : 1 - min(max(note.transparency, 0), 0.8)
    }
}

private final class WindowOutlineOverlay: NSView {
    private let radius: CGFloat
    init(frame: NSRect, radius: CGFloat) { self.radius = radius; super.init(frame: frame); autoresizingMask = [.width, .height] }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func setFrameSize(_ size: NSSize) { super.setFrameSize(size); needsDisplay = true }
    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        path.lineWidth = 0.75
        NSColor.white.withAlphaComponent(0.42).setStroke()
        path.stroke()
    }
}

private func installWindowOutline(on window: NSWindow, radius: CGFloat) {
    guard let frameView = window.contentView?.superview else { return }
    let outline = WindowOutlineOverlay(frame: frameView.bounds, radius: radius)
    frameView.addSubview(outline, positioned: .above, relativeTo: nil)
    outline.needsDisplay = true
}

private func noteColor(_ value: String) -> NSColor {
    switch value { case "white": return .white; case "black": return .black; case "blue": return .systemBlue; case "red": return .systemRed; case "green": return .systemGreen; default: break }
    guard value.hasPrefix("#"), value.count == 7 else { return .labelColor }
    let hex = String(value.dropFirst())
    guard let rgb = UInt32(hex, radix: 16) else { return .labelColor }
    return NSColor(red: CGFloat((rgb >> 16) & 0xff) / 255, green: CGFloat((rgb >> 8) & 0xff) / 255, blue: CGFloat(rgb & 0xff) / 255, alpha: 1)
}

/// 저장된 서체 이름을 NSFont로 바꿉니다. "system"이거나 이 Mac에 없는 서체면 시스템 기본 서체로 대체합니다.
private func noteFont(name: String, size: Double) -> NSFont {
    let pointSize = CGFloat(min(max(size, 8), 96))
    if name != "system", let font = NSFont(name: name, size: pointSize) { return font }
    return .systemFont(ofSize: pointSize)
}

private func noteColorKey(_ color: NSColor) -> String {
    guard let rgbColor = color.usingColorSpace(.deviceRGB) else { return "system" }
    let red = Int((rgbColor.redComponent * 255).rounded())
    let green = Int((rgbColor.greenComponent * 255).rounded())
    let blue = Int((rgbColor.blueComponent * 255).rounded())
    return String(format: "#%02X%02X%02X", red, green, blue)
}

final class ClipboardPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class ClipboardPaletteView: NSView, NSSearchFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private let store: MoaStore
    private let choose: (String) -> Void
    private let closePalette: () -> Void
    private let search = NSSearchField(frame: .zero)
    private let scroll = NSScrollView(frame: .zero)
    private let table = NSTableView(frame: NSRect(x: 0, y: 0, width: 500, height: 360))
    private let emptyMessage = NSTextField(labelWithString: "")
    private var visibleEntries: [ClipEntry] = []
    private var isRefreshing = false
    init(frame: NSRect, store: MoaStore, choose: @escaping (String) -> Void, close: @escaping () -> Void) {
        self.store = store; self.choose = choose; self.closePalette = close
        super.init(frame: frame); build()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    private func build() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.91).cgColor
        layer?.cornerRadius = 12
        layer?.masksToBounds = true
        search.placeholderString = "클립보드 검색"; search.delegate = self
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("clipboard")); column.title = ""; column.resizingMask = .autoresizingMask
        table.addTableColumn(column); table.headerView = nil; table.rowHeight = 42; table.intercellSpacing = NSSize(width: 0, height: 2)
        table.usesAlternatingRowBackgroundColors = false; table.backgroundColor = .clear; table.selectionHighlightStyle = .regular; table.dataSource = self; table.delegate = self
        scroll.documentView = table; scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        let footer = NSTextField(labelWithString: "항목 선택 시 붙여넣기  ·  Esc 닫기")
        footer.font = .systemFont(ofSize: 10); footer.textColor = .secondaryLabelColor
        emptyMessage.textColor = .secondaryLabelColor; emptyMessage.alignment = .center; emptyMessage.maximumNumberOfLines = 2
        [search, scroll, footer, emptyMessage].forEach { addSubview($0); $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            widthAnchor.constraint(greaterThanOrEqualToConstant: 500), heightAnchor.constraint(greaterThanOrEqualToConstant: 360),
            // Keep the search field below the transparent title bar and its traffic-light controls.
            search.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18), search.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -18), search.topAnchor.constraint(equalTo: topAnchor, constant: 52),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12), scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12), scroll.topAnchor.constraint(equalTo: search.bottomAnchor, constant: 10), scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -8),
            footer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 18), footer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            table.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            emptyMessage.centerXAnchor.constraint(equalTo: scroll.centerXAnchor), emptyMessage.centerYAnchor.constraint(equalTo: scroll.centerYAnchor)
        ])
        refresh()
    }
    func controlTextDidChange(_ obj: Notification) { refresh() }
    func refresh() {
        isRefreshing = true
        let q = search.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        visibleEntries = store.entries.filter { q.isEmpty || $0.text.localizedCaseInsensitiveContains(q) }
        emptyMessage.stringValue = store.entries.isEmpty ? "복사하거나 잘라낸 텍스트가 여기에 나타납니다." : "검색 결과가 없습니다."
        emptyMessage.isHidden = !visibleEntries.isEmpty
        table.reloadData()
        // Reopening the palette must not keep the previously selected row;
        // selection immediately pastes, so clear it whenever results refresh.
        table.deselectAll(nil)
        table.setFrameSize(NSSize(width: max(500, scroll.contentView.bounds.width), height: CGFloat(max(1, visibleEntries.count)) * 44)); isRefreshing = false
    }
    func numberOfRows(in tableView: NSTableView) -> Int { visibleEntries.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard visibleEntries.indices.contains(row) else { return nil }
        let entry = visibleEntries[row]
        let cell = NSTableCellView(frame: .zero)
        let label = NSTextField(wrappingLabelWithString: "")
        label.maximumNumberOfLines = 2; label.lineBreakMode = .byTruncatingTail; label.font = .systemFont(ofSize: 13)
        let content = entry.text.replacingOccurrences(of: "\n", with: " ")
        label.stringValue = "\(content)   ·   \(entry.copiedAt.formatted(date: .omitted, time: .shortened))"
        label.toolTip = entry.text; label.textColor = .labelColor
        cell.addSubview(label); label.translatesAutoresizingMaskIntoConstraints = false; cell.textField = label
        NSLayoutConstraint.activate([label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 12), label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -12), label.centerYAnchor.constraint(equalTo: cell.centerYAnchor)])
        return cell
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !isRefreshing else { return }
        let row = table.selectedRow
        guard visibleEntries.indices.contains(row) else { return }
        choose(visibleEntries[row].text)
    }
    func focusSearch() { window?.makeFirstResponder(search) }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) { closePalette(); return }
        super.keyDown(with: event)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let store = MoaStore()
    private var historyWindow: NSWindow!
    private var historyView: HistoryView!
    private var paletteWindow: NSPanel!
    private var paletteView: ClipboardPaletteView!
    private var noteWindows: [UUID: NSWindow] = [:]
    private var noteViews: [UUID: NoteView] = [:]
    private var selectedNoteID: UUID?
    private var followsDefaults = UserDefaults.standard.bool(forKey: "MoaNoteFollowsDefaults")
    private var alwaysOnTopMenuItem: NSMenuItem!
    private var defaultMenuItem: NSMenuItem!
    private var backgroundItems: [String: NSMenuItem] = [:]
    private var sizeItems: [String: NSMenuItem] = [:]
    private var fontItems: [String: NSMenuItem] = [:]
    private var fontSizeItems: [Double: NSMenuItem] = [:]
    private var otherFontMenuItem: NSMenuItem!
    private var pasteFormatMenuItem: NSMenuItem!
    /// 보기 > 서체 메뉴에 나열할 서체(표시 이름, PostScript 이름). 이 Mac에 설치되지 않은 서체는 메뉴에서 자동으로 빠집니다.
    /// 목록에 없는 서체는 "다른 서체…"(macOS 서체 패널)에서 고를 수 있습니다.
    private static let fontChoices: [(String, String)] = [
        ("시스템 기본", "system"),
        ("Apple SD 산돌고딕 Neo", "AppleSDGothicNeo-Regular"),
        ("애플 명조", "AppleMyungjo"),
        ("나눔고딕", "NanumGothic"),
        ("나눔명조", "NanumMyeongjo"),
        ("나눔 붓글씨", "NanumBrush"),
        ("나눔 펜 글씨", "NanumPen"),
        ("Helvetica Neue", "HelveticaNeue"),
        ("Georgia", "Georgia"),
        ("Times New Roman", "TimesNewRomanPSMT"),
        ("Menlo (고정폭)", "Menlo-Regular")
    ]
    private static let fontSizeChoices: [Double] = [11, 12, 13, 14, 16, 18, 20, 24, 28, 32]
    private var transparencySlider: NSSlider!
    private var paletteOpacitySlider: NSSlider!
    private var targetApp: NSRunningApplication?
    private var targetNoteID: UUID?
    private var pollTimer: Timer?
    private var hotKeys: [EventHotKeyRef?] = []
    private var carbonHandler: EventHandlerRef?
    private var started = false
    func applicationDidFinishLaunching(_ notification: Notification) {
        startIfNeeded()
    }
    func startIfNeeded() {
        guard !started else { return }
        started = true
        NSApp.setActivationPolicy(.regular); makeMainMenu(); makeWindows(); registerHotKeys()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in Task { @MainActor in self?.store.captureLatestPasteboard() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self else { return }
            NSApp.activate(ignoringOtherApps: true)
            self.showPalette()
        }
    }
    private func makeWindows() {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        // Use a fresh autosave key so a previously saved compact frame cannot
        // keep the history window unusably narrow after an upgrade.
        let width = min(1180, max(600, screen.width - 48)); let height = min(820, max(400, screen.height - 48))
        historyWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: height), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        historyWindow.title = "모아 · 전체 클립보드 기록"; historyWindow.minSize = NSSize(width: 600, height: 400); historyWindow.level = .floating; historyWindow.isReleasedWhenClosed = false
        historyWindow.contentView = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height)); historyWindow.setContentSize(NSSize(width: width, height: height))
        // V2에는 비정상적으로 좁은 크기가 저장됐을 수 있어서 새 키(V3)를 씁니다.
        historyWindow.setFrameAutosaveName("MoaFullHistoryV3")
        if historyWindow.frame.width < 600 || historyWindow.frame.height < 400 {
            historyWindow.setFrame(NSRect(x: 0, y: 0, width: width, height: height), display: false)
        }
        historyWindow.center()
        paletteWindow = ClipboardPanel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 440), styleMask: [.nonactivatingPanel, .titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        paletteWindow.isFloatingPanel = true; paletteWindow.hidesOnDeactivate = false; paletteWindow.level = .statusBar; paletteWindow.isOpaque = false; paletteWindow.backgroundColor = .clear; paletteWindow.hasShadow = true; paletteWindow.isMovableByWindowBackground = true
        // Join the active full-screen app's Space as a system-style overlay.
        // Activating Moa would switch to Moa's own Space, so the panel stays nonactivating.
        paletteWindow.collectionBehavior = [.canJoinAllApplications, .ignoresCycle]
        paletteWindow.standardWindowButton(.zoomButton)?.isHidden = true
        paletteWindow.minSize = NSSize(width: 500, height: 360); paletteWindow.contentMinSize = NSSize(width: 500, height: 360); paletteWindow.title = "클립보드 빠른 선택"; paletteWindow.titleVisibility = .hidden; paletteWindow.titlebarAppearsTransparent = true; paletteWindow.setFrameAutosaveName("MoaQuickSelectFrameV2")
        paletteView = ClipboardPaletteView(frame: NSRect(x: 0, y: 0, width: 640, height: 440), store: store, choose: { [weak self] text in self?.pasteImmediately(text) }, close: { [weak self] in self?.paletteWindow.orderOut(nil) }); paletteWindow.contentView = paletteView; paletteWindow.setContentSize(NSSize(width: 640, height: 440))
        installWindowOutline(on: paletteWindow, radius: 12)
        if !UserDefaults.standard.bool(forKey: "MoaPaletteFrameConfiguredV2"), let screen = NSScreen.main?.visibleFrame { paletteWindow.setFrameOrigin(NSPoint(x: screen.midX - 320, y: screen.midY - 220)) }
        paletteWindow.delegate = self
        let opacity = UserDefaults.standard.double(forKey: "MoaPaletteOpacity"); paletteWindow.alphaValue = opacity == 0 ? 0.94 : opacity
        store.onChange = { [weak self] in self?.historyView?.refresh(); self?.paletteView.refresh() }
    }
    /// 이 AppDelegate를 target으로 하는 메뉴 항목을 만듭니다. action이 nil이면 회색 안내 문구(소제목)가 됩니다.
    private func menuItem(_ title: String, _ action: Selector?, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key); item.target = self; return item
    }
    private func makeMainMenu() {
        let mainMenu = NSMenu()

        // ── 1) 모아 메뉴: 창 열기와 종료만 둡니다. (보기 설정은 아래 "보기" 메뉴로 이동)
        let appItem = NSMenuItem(); let appMenu = NSMenu()
        appMenu.addItem(menuItem("클립보드 빠른 선택  ⌥⌘V", #selector(showPalette)))
        appMenu.addItem(menuItem("전체 클립보드 기록…", #selector(showHistory)))
        appMenu.addItem(menuItem("새 빠른 메모  ⌥⌘N", #selector(showNote)))
        appMenu.addItem(.separator())
        appMenu.addItem(menuItem("모아 종료", #selector(quit), key: "q"))
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        // ── 2) 보기 메뉴: "모아" 바로 옆. 예전 "모아 > 빠른 메모 표시"의 항목과 새 항목(서체·붙여넣기 서식)이 들어 있습니다.
        let viewItem = NSMenuItem(); let viewMenu = NSMenu(title: "보기")
        viewMenu.addItem(menuItem("빠른 선택창 투명도", nil))
        let paletteSliderItem = NSMenuItem()
        let paletteSliderContainer = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 28))
        let savedOpacity = UserDefaults.standard.double(forKey: "MoaPaletteOpacity")
        paletteOpacitySlider = NSSlider(value: savedOpacity == 0 ? 0.94 : savedOpacity, minValue: 0.55, maxValue: 1, target: self, action: #selector(paletteOpacityChanged(_:)))
        paletteOpacitySlider.isContinuous = true
        paletteOpacitySlider.frame = NSRect(x: 24, y: 2, width: 192, height: 24)
        paletteSliderContainer.addSubview(paletteOpacitySlider)
        paletteSliderItem.view = paletteSliderContainer
        viewMenu.addItem(paletteSliderItem)
        viewMenu.addItem(.separator())

        viewMenu.addItem(menuItem("빠른 메모 (선택한 메모에 적용)", nil))
        alwaysOnTopMenuItem = menuItem("항상 위", #selector(toggleAlwaysOnTop)); viewMenu.addItem(alwaysOnTopMenuItem)

        let bgParent = NSMenuItem(title: "배경", action: nil, keyEquivalent: ""); let bgMenu = NSMenu(title: "배경")
        for (name, value) in [("시스템", "system"), ("반투명 밝게", "light"), ("반투명 어둡게", "dark")] {
            let item = menuItem(name, #selector(selectBackground(_:))); item.representedObject = value; backgroundItems[value] = item; bgMenu.addItem(item)
        }
        bgParent.submenu = bgMenu; viewMenu.addItem(bgParent)

        viewMenu.addItem(menuItem("투명도", nil))
        let sliderItem = NSMenuItem()
        let noteSliderContainer = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 28))
        transparencySlider = NSSlider(value: 0.15, minValue: 0, maxValue: 0.8, target: self, action: #selector(transparencyChanged(_:)))
        transparencySlider.isContinuous = true
        transparencySlider.frame = NSRect(x: 24, y: 2, width: 192, height: 24)
        noteSliderContainer.addSubview(transparencySlider)
        sliderItem.view = noteSliderContainer
        viewMenu.addItem(sliderItem)

        viewMenu.addItem(menuItem("글자 색상…", #selector(chooseTextColor)))

        // 서체: 자주 쓰는 서체 목록 + macOS 서체 패널("다른 서체…")
        let fontParent = NSMenuItem(title: "서체", action: nil, keyEquivalent: ""); let fontMenu = NSMenu(title: "서체")
        for (name, value) in AppDelegate.fontChoices where value == "system" || NSFont(name: value, size: 13) != nil {
            let item = menuItem(name, #selector(selectFont(_:))); item.representedObject = value; fontItems[value] = item
            // 각 서체를 자기 서체로 미리 보여 줍니다.
            if value != "system", let preview = NSFont(name: value, size: 13) { item.attributedTitle = NSAttributedString(string: name, attributes: [.font: preview]) }
            fontMenu.addItem(item)
        }
        fontMenu.addItem(.separator())
        otherFontMenuItem = menuItem("다른 서체…", #selector(chooseOtherFont)); fontMenu.addItem(otherFontMenuItem)
        fontParent.submenu = fontMenu; viewMenu.addItem(fontParent)

        let fontSizeParent = NSMenuItem(title: "글자 크기", action: nil, keyEquivalent: ""); let fontSizeMenu = NSMenu(title: "글자 크기")
        for size in AppDelegate.fontSizeChoices {
            let item = menuItem("\(Int(size))pt", #selector(selectFontSize(_:))); item.representedObject = size; fontSizeItems[size] = item; fontSizeMenu.addItem(item)
        }
        fontSizeParent.submenu = fontSizeMenu; viewMenu.addItem(fontSizeParent)

        pasteFormatMenuItem = menuItem("붙여넣을 때 서식 유지", #selector(togglePasteFormatting)); viewMenu.addItem(pasteFormatMenuItem)
        viewMenu.addItem(menuItem("아래 표시 문구…", #selector(editFooterText)))

        let sizeParent = NSMenuItem(title: "창 크기", action: nil, keyEquivalent: ""); let sizeMenu = NSMenu(title: "창 크기")
        for (title, key, w, h) in [("작게", "small", 340.0, 260.0), ("기본", "medium", 390.0, 340.0), ("크게", "large", 520.0, 440.0)] {
            let item = menuItem(title, #selector(selectNoteSize(_:))); item.representedObject = [key, w, h] as [Any]; sizeItems[key] = item; sizeMenu.addItem(item)
        }
        sizeParent.submenu = sizeMenu; viewMenu.addItem(sizeParent)

        // 이 체크가 켜져 있으면, 위의 모든 설정(서체·붙여넣기 서식 포함)이 이후 새 메모의 기본값이 됩니다.
        defaultMenuItem = menuItem("현재 설정을 새 메모 기본값으로", #selector(toggleDefaultSettings)); viewMenu.addItem(.separator()); viewMenu.addItem(defaultMenuItem)
        viewItem.submenu = viewMenu
        mainMenu.addItem(viewItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "편집")
        let undoItem = NSMenuItem(title: "실행 취소", action: #selector(undoQuickMemo(_:)), keyEquivalent: "z")
        undoItem.target = self
        editMenu.addItem(undoItem)
        let redoItem = NSMenuItem(title: "다시 실행", action: #selector(redoQuickMemo(_:)), keyEquivalent: "Z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        redoItem.target = self
        editMenu.addItem(redoItem)
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "잘라내기", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "복사", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "붙여넣기", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "전체 선택", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.title = "편집"; editItem.submenu = editMenu; mainMenu.addItem(editItem)
        NSApp.mainMenu = mainMenu
    }
    private func registerHotKeys() {
        let callback: EventHandlerProcPtr = { _, event, context in
            guard let event, let context else { return noErr }; var id = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard result == noErr else { return noErr }; let app = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
            DispatchQueue.main.async { if id.id == 1 { app.showPalette() } else if id.id == 2 { app.showNote() } }; return noErr
        }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let handlerStatus = InstallEventHandler(GetApplicationEventTarget(), callback, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &carbonHandler)
        let signature = OSType(0x4D4F4131); let historyID = EventHotKeyID(signature: signature, id: 1); let noteID = EventHotKeyID(signature: signature, id: 2); var historyRef: EventHotKeyRef?; var noteRef: EventHotKeyRef?
        let modifiers = UInt32(cmdKey | optionKey)
        let historyStatus = RegisterEventHotKey(UInt32(kVK_ANSI_V), modifiers, historyID, GetApplicationEventTarget(), 0, &historyRef)
        let noteStatus = RegisterEventHotKey(UInt32(kVK_ANSI_N), modifiers, noteID, GetApplicationEventTarget(), 0, &noteRef)
        if handlerStatus != noErr || historyStatus != noErr || noteStatus != noErr {
            NSLog("Moa global shortcut registration failed: handler=%d clipboard=%d note=%d", handlerStatus, historyStatus, noteStatus)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                let alert = NSAlert()
                alert.messageText = "모아 단축키를 등록하지 못했어요."
                alert.informativeText = "이전 모아 앱이 실행 중이거나 다른 앱이 같은 단축키를 사용 중일 수 있습니다. 이전 모아를 종료한 뒤 이 앱을 다시 열어 주세요."
                alert.addButton(withTitle: "확인")
                alert.runModal()
            }
        }
        hotKeys = [historyRef, noteRef]
    }
    @objc private func showPalette() {
        rememberTargetApp(); paletteView.refresh()
        paletteWindow.layoutIfNeeded()
        paletteWindow.orderFrontRegardless()
        paletteWindow.makeKey()
        paletteView.focusSearch()
    }
    @objc private func showHistory() {
        rememberTargetApp(); NSApp.activate(ignoringOtherApps: true)
        if historyView == nil {
            // HistoryView를 창의 contentView로 직접 넣지 않고, 크기를 창이 정하는 일반 컨테이너 안에 넣습니다.
            // 이렇게 하면 내부 오토레이아웃 제약이 창 크기를 가로로 고정하는 일이 없습니다.
            let container = historyWindow.contentView ?? NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 720))
            historyView = HistoryView(store: store, choose: { [weak self] text in self?.copyAndReturn(text) }, openNote: { [weak self] in self?.showNote() })
            historyView.frame = container.bounds; historyView.autoresizingMask = [.width, .height]
            container.addSubview(historyView)
            installWindowOutline(on: historyWindow, radius: 12)
        }
        historyWindow.makeKeyAndOrderFront(nil)
    }
    @objc private func undoQuickMemo(_ sender: Any?) {
        guard let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return }
        textView.undoManager?.undo()
    }
    @objc private func redoQuickMemo(_ sender: Any?) {
        guard let textView = NSApp.keyWindow?.firstResponder as? NSTextView else { return }
        textView.undoManager?.redo()
    }
    @objc private func paletteOpacityChanged(_ sender: NSSlider) { paletteWindow.alphaValue = CGFloat(sender.doubleValue); UserDefaults.standard.set(sender.doubleValue, forKey: "MoaPaletteOpacity") }
    @objc private func showNote() {
        rememberTargetApp()
        let note = store.makeNote()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: note.width, height: note.height), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = ""; window.titleVisibility = .hidden; window.titlebarAppearsTransparent = true
        window.minSize = NSSize(width: 340, height: 260)
        window.level = note.alwaysOnTop ? .floating : .normal; window.isReleasedWhenClosed = false; window.isOpaque = false; window.backgroundColor = .clear; window.delegate = self
        let view = NoteView(note: note, update: { [weak self] updated in self?.store.updateNote(updated) }, sendToNotes: { [weak self] text in self?.sendToNotes(text) }, copyToHistory: { [weak self] in self?.store.captureLatestPasteboard() })
        window.contentView = view; window.setContentSize(NSSize(width: note.width, height: note.height))
        installWindowOutline(on: window, radius: 12)
        noteWindows[note.id] = window
        noteViews[note.id] = view
        if let frame = NSScreen.main?.visibleFrame { let offset = CGFloat((noteWindows.count - 1) % 8) * 26; window.setFrameTopLeftPoint(NSPoint(x: frame.maxX - CGFloat(note.width) - 24 - offset, y: frame.maxY - 60 - offset)) }
        NSApp.activate(ignoringOtherApps: true); window.makeKeyAndOrderFront(nil)
    }
    @objc private func toggleAlwaysOnTop() {
        guard let id = selectedNoteID, var note = store.notes.first(where: { $0.id == id }), let window = noteWindows[id] else { return }
        note.alwaysOnTop.toggle(); window.level = note.alwaysOnTop ? .floating : .normal; store.updateNote(note); updateNoteMenu()
        if followsDefaults { var settings = store.settings(for: note); settings.width = Double(window.contentView?.bounds.width ?? window.frame.width); settings.height = Double(window.contentView?.bounds.height ?? window.frame.height); store.noteSettings = settings }
    }
    @objc private func selectBackground(_ sender: NSMenuItem) { changeSelectedSettings { $0.background = sender.representedObject as? String ?? "system" } }
    @objc private func transparencyChanged(_ sender: NSSlider) { changeSelectedSettings { $0.transparency = sender.doubleValue } }
    @objc private func selectFont(_ sender: NSMenuItem) { changeSelectedSettings { $0.fontName = sender.representedObject as? String ?? "system" } }
    @objc private func selectFontSize(_ sender: NSMenuItem) { guard let size = sender.representedObject as? Double else { return }; changeSelectedSettings { $0.fontSize = size } }
    @objc private func togglePasteFormatting() { changeSelectedSettings { $0.keepsPasteFormatting.toggle() } }
    /// 보기 > 서체 > 다른 서체…: macOS 서체 패널을 열고, 패널에서 고른 서체·크기를 선택한 메모에 적용합니다.
    @objc private func chooseOtherFont() {
        guard let note = selectedNote else { return }
        let manager = NSFontManager.shared
        manager.target = self; manager.action = #selector(fontPanelChanged(_:))
        manager.setSelectedFont(noteFont(name: note.fontName, size: note.fontSize), isMultiple: false)
        manager.orderFrontFontPanel(nil)
    }
    @objc private func fontPanelChanged(_ sender: Any?) {
        guard let note = selectedNote else { return }
        let manager = (sender as? NSFontManager) ?? NSFontManager.shared
        let converted = manager.convert(noteFont(name: note.fontName, size: note.fontSize))
        changeSelectedSettings { $0.fontName = converted.fontName; $0.fontSize = Double(converted.pointSize) }
    }
    @objc private func chooseTextColor() {
        guard selectedNoteID != nil else { return }
        let panel = NSColorPanel.shared; panel.setTarget(self); panel.setAction(#selector(noteColorChanged(_:))); panel.color = selectedNote.flatMap { noteColor($0.textColor) } ?? .labelColor; panel.orderFront(nil)
    }
    @objc private func noteColorChanged(_ sender: NSColorPanel) { changeSelectedSettings { $0.textColor = noteColorKey(sender.color) } }
    @objc private func editFooterText() {
        guard selectedNoteID != nil else { return }
        let alert = NSAlert(); alert.messageText = "메모 아래에 표시할 문구"; alert.informativeText = "자동 저장 여부나 간단한 안내 문구를 입력하세요. 메모 내용은 앱을 종료하면 저장되지 않습니다."
        let field = NSTextField(string: selectedNote?.footerText ?? ""); field.frame = NSRect(x: 0, y: 0, width: 300, height: 24); alert.accessoryView = field; alert.addButton(withTitle: "적용"); alert.addButton(withTitle: "취소")
        if alert.runModal() == .alertFirstButtonReturn { changeSelectedSettings { $0.footerText = field.stringValue } }
    }
    @objc private func selectNoteSize(_ sender: NSMenuItem) {
        guard let values = sender.representedObject as? [Any], values.count == 3, let w = values[1] as? Double, let h = values[2] as? Double, let id = selectedNoteID, let window = noteWindows[id] else { return }
        window.setContentSize(NSSize(width: w, height: h)); noteViews[id]?.updateSize(window.contentView?.bounds.size ?? window.frame.size)
        var lastSize = store.noteSettings; lastSize.width = w; lastSize.height = h; store.noteSettings = lastSize
        updateNoteMenu()
    }
    @objc private func toggleDefaultSettings() {
        followsDefaults.toggle(); UserDefaults.standard.set(followsDefaults, forKey: "MoaNoteFollowsDefaults")
        if followsDefaults, let id = selectedNoteID, let note = store.notes.first(where: { $0.id == id }), let window = noteWindows[id] { var settings = store.settings(for: note); settings.width = Double(window.contentView?.bounds.width ?? window.frame.width); settings.height = Double(window.contentView?.bounds.height ?? window.frame.height); store.noteSettings = settings }
        updateNoteMenu()
    }
    private var selectedNote: QuickNote? { guard let id = selectedNoteID else { return nil }; return store.notes.first(where: { $0.id == id }) }
    private func changeSelectedSettings(_ change: (inout NoteSettings) -> Void) {
        guard let id = selectedNoteID, let note = selectedNote else { return }
        var settings = store.settings(for: note); change(&settings)
        if let view = noteViews[id] { view.apply(settings) }
        if let window = noteWindows[id] { window.level = settings.alwaysOnTop ? .floating : .normal }
        if followsDefaults { store.noteSettings = settings }
        updateNoteMenu()
    }
    private func updateNoteMenu() {
        guard let note = selectedNote else { alwaysOnTopMenuItem?.isEnabled = false; defaultMenuItem?.isEnabled = false; return }
        alwaysOnTopMenuItem.isEnabled = true; alwaysOnTopMenuItem.state = note.alwaysOnTop ? .on : .off
        defaultMenuItem.isEnabled = true; defaultMenuItem.state = followsDefaults ? .on : .off
        backgroundItems.forEach { key, item in item.state = note.background == key ? .on : .off; item.isEnabled = true }
        transparencySlider?.doubleValue = note.transparency; transparencySlider?.isEnabled = true
        fontItems.forEach { key, item in item.state = note.fontName == key ? .on : .off }
        fontSizeItems.forEach { size, item in item.state = abs(note.fontSize - size) < 0.01 ? .on : .off }
        // 목록에 없는 서체(서체 패널에서 고른 서체)를 쓰는 중이면 "다른 서체…"에 체크와 서체 이름을 표시합니다.
        let usesOtherFont = fontItems[note.fontName] == nil
        otherFontMenuItem?.state = usesOtherFont ? .on : .off
        otherFontMenuItem?.title = usesOtherFont ? "다른 서체: \(NSFont(name: note.fontName, size: 13)?.displayName ?? note.fontName)…" : "다른 서체…"
        pasteFormatMenuItem?.state = note.keepsPasteFormatting ? .on : .off
        let sizeKey = note.width < 360 ? "small" : note.width > 460 ? "large" : "medium"
        sizeItems.forEach { key, item in item.state = key == sizeKey ? .on : .off }
    }
    func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, let id = noteWindows.first(where: { $0.value === window })?.key else { return }
        selectedNoteID = id; updateNoteMenu()
    }
    func windowDidResignKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === paletteWindow else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.paletteWindow.isKeyWindow else { return }
            self.paletteWindow.orderOut(nil)
        }
    }
    func windowDidResize(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window === paletteWindow {
            paletteWindow.saveFrame(usingName: "MoaQuickSelectFrameV2")
            UserDefaults.standard.set(true, forKey: "MoaPaletteFrameConfiguredV2")
            return
        }
        if let window = notification.object as? NSWindow, window === historyWindow {
            historyWindow.saveFrame(usingName: "MoaFullHistoryV3")
            return
        }
        guard let window = notification.object as? NSWindow, let id = noteWindows.first(where: { $0.value === window })?.key else { return }
        let size = window.contentView?.bounds.size ?? window.frame.size; noteViews[id]?.updateSize(size)
        if let note = store.notes.first(where: { $0.id == id }) {
            if followsDefaults { var settings = store.settings(for: note); settings.width = Double(size.width); settings.height = Double(size.height); store.noteSettings = settings }
            else { var settings = store.noteSettings; settings.width = Double(size.width); settings.height = Double(size.height); store.noteSettings = settings }
        }
    }
    func windowDidMove(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === paletteWindow {
            paletteWindow.saveFrame(usingName: "MoaQuickSelectFrameV2")
            UserDefaults.standard.set(true, forKey: "MoaPaletteFrameConfiguredV2")
        } else if window === historyWindow {
            historyWindow.saveFrame(usingName: "MoaFullHistoryV3")
        }
    }
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, let id = noteWindows.first(where: { $0.value === window })?.key else { return }
        noteWindows.removeValue(forKey: id); noteViews.removeValue(forKey: id); store.discardNote(id)
        if selectedNoteID == id { selectedNoteID = nil }; updateNoteMenu()
    }
    @objc private func quit() { NSApp.terminate(nil) }
    private func rememberTargetApp() {
        let processID = ProcessInfo.processInfo.processIdentifier
        guard let frontmost = NSWorkspace.shared.frontmostApplication else { targetApp = nil; targetNoteID = nil; return }
        if frontmost.processIdentifier == processID {
            targetNoteID = noteWindows.first(where: { $0.value === NSApp.keyWindow })?.key
            targetApp = nil
        } else {
            targetNoteID = nil
            targetApp = frontmost
        }
    }
    private func copyAndReturn(_ text: String) { pasteImmediately(text) }
    private func pasteImmediately(_ text: String) {
        store.copied(text); paletteWindow.orderOut(nil); historyWindow.orderOut(nil)
        if let id = targetNoteID, let window = noteWindows[id], let noteView = noteViews[id] {
            targetNoteID = nil; targetApp = nil
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            noteView.pasteText(text)
            return
        }
        guard let targetApp else { NSSound.beep(); return }
        let hasPostAccess = CGPreflightPostEventAccess() || CGRequestPostEventAccess()
        targetApp.activate(options: [])
        guard hasPostAccess else {
            let alert = NSAlert()
            alert.messageText = "텍스트는 복사했지만 자동 붙여넣기는 허용되지 않았어요."
            alert.informativeText = "macOS 시스템 설정의 개인정보 보호 및 보안 > 손쉬운 사용에서 모아를 허용한 뒤 다시 선택해 주세요. 지금은 텍스트가 복사되어 있으니 대상 앱에서 ⌘V를 누르면 붙여넣을 수 있습니다."
            alert.addButton(withTitle: "손쉬운 사용 설정 열기")
            alert.addButton(withTitle: "나중에")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if alert.runModal() == .alertFirstButtonReturn,
                   let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            targetApp.activate(options: [])
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                guard let source = CGEventSource(stateID: .hidSystemState),
                      let down = CGEvent(keyboardEventSource: source, virtualKey: UInt16(kVK_ANSI_V), keyDown: true),
                      let up = CGEvent(keyboardEventSource: source, virtualKey: UInt16(kVK_ANSI_V), keyDown: false) else { return }
                down.flags = .maskCommand; up.flags = .maskCommand
                down.post(tap: .cghidEventTap); up.post(tap: .cghidEventTap)
            }
        }
    }
    private func sendToNotes(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            let alert = NSAlert(); alert.messageText = "보낼 메모가 비어 있어요."; alert.runModal(); return
        }
        let lines = text.components(separatedBy: .newlines).map { line in "\"" + line.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\"" }
        let body = lines.joined(separator: " & return & ")
        let source = "tell application \"Notes\"\nactivate\nmake new note at folder \"Notes\" with properties {body:" + body + "}\nend tell"
        var error: NSDictionary?
        if let script = NSAppleScript(source: source) {
            _ = script.executeAndReturnError(&error)
            if error == nil { return }
        }
        let alert = NSAlert(); alert.messageText = "메모 앱으로 보내지 못했어요."; alert.informativeText = (error?[NSAppleScript.errorMessage] as? String) ?? "메모 앱 접근을 허용했는지 확인해 주세요."; alert.runModal()
    }
}

@main
@MainActor
struct MoaMain {
    private static var retainedDelegate: AppDelegate?
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        retainedDelegate = delegate
        application.delegate = delegate
        delegate.startIfNeeded()
        application.run()
    }
}
