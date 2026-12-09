import AppKit
import KeyboardShortcuts

func makeSampleView() -> NSView {
    KeyboardShortcuts.RecorderCocoa(for: KeyboardShortcuts.Name("sample"))
}
