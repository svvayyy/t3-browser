import SwiftUI

/// The address text field. Shows the page's full address, selects it all on focus, and drops the draft on Escape or blur.
struct AddressField: NSViewRepresentable {
    let url: String
    let focusRequest: Int
    @Binding var isFocused: Bool
    let complete: (String) -> String?
    let edited: (String?) -> Void
    let move: (Int) -> Bool
    let submit: (String) -> Void

    final class Field: NSTextField {
        var onFocus: (() -> Void)?
        override func becomeFirstResponder() -> Bool {
            let accepted = super.becomeFirstResponder()
            if accepted {
                onFocus?()
                // After the click that focused the field, so the click does not clear the selection.
                DispatchQueue.main.async { [weak self] in self?.currentEditor()?.selectAll(nil) }
            }
            return accepted
        }
        override var mouseDownCanMoveWindow: Bool { false }
    }

    @MainActor final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: AddressField
        var lastRequest: Int
        /// A blank tab takes focus when it appears. A tab with a page leaves focus alone.
        init(_ parent: AddressField) { self.parent = parent; lastRequest = parent.url.isEmpty ? -1 : parent.focusRequest }

        private var lastText = ""

        func controlTextDidChange(_ note: Notification) {
            guard let field = note.object as? NSTextField, let editor = field.currentEditor() as? NSTextView, !editor.hasMarkedText() else { return }
            let typed = editor.string
            let grew = typed.count > lastText.count && editor.selectedRange().location == (typed as NSString).length
            lastText = typed
            // Fill in the rest of a known site, selected, so typing on or Delete removes it. Never while deleting.
            if grew, let full = parent.complete(typed) {
                editor.string = full
                let start = (typed as NSString).length
                editor.setSelectedRange(NSRange(location: start, length: (full as NSString).length - start))
                parent.edited(full)
            } else { parent.edited(typed) }
        }

        func controlTextDidEndEditing(_ note: Notification) {
            (note.object as? NSTextField)?.stringValue = parent.url
            parent.isFocused = false
            parent.edited(nil)
            lastText = ""
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                let text = textView.string
                guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return true }
                parent.submit(text)
                control.window?.makeFirstResponder(nil)
                return true
            case #selector(NSResponder.moveDown(_:)): return parent.move(1)
            case #selector(NSResponder.moveUp(_:)): return parent.move(-1)
            case #selector(NSResponder.cancelOperation(_:)):
                control.window?.makeFirstResponder(nil)
                return true
            default: return false
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> Field {
        let field = Field()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 14)
        field.textColor = Theme.nsPair(0x18181B, 0xF5F5F5)
        field.placeholderString = "Search or enter URL"
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.lineBreakMode = .byTruncatingTail
        field.delegate = context.coordinator
        field.setAccessibilityLabel("Address")
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: Field, context: Context) {
        context.coordinator.parent = self
        field.onFocus = { DispatchQueue.main.async { isFocused = true } }
        if field.currentEditor() == nil, field.stringValue != url { field.stringValue = url }
        if context.coordinator.lastRequest != focusRequest {
            context.coordinator.lastRequest = focusRequest
            DispatchQueue.main.async { field.window?.makeFirstResponder(field) }
        }
    }
}
