import SwiftUI
import AppKit
import PasswordCore

@main
struct JataApp: App {
    init() { NSApplication.shared.setActivationPolicy(.regular); NSApplication.shared.activate(ignoringOtherApps: true) }
    var body: some Scene {
        // A standard title bar: the window buttons sit in their own strip, so content can never scroll under them.
        WindowGroup("Jata") { ContentView() }
            .windowToolbarStyle(.unified(showsTitle: true))
            .windowResizability(.contentSize)
            .commands { JataCommands() }
        Window("Jata Help", id: "help") { HelpView() }
            .windowResizability(.contentSize)
            .commandsRemoved()  // opened from Help, so it isn't listed again in the Window menu
    }
}

// MARK: - Menu bar

/// What the menu bar can do in the front window. The window publishes it with `focusedSceneValue`.
struct JataActions {
    var newPassword: () -> Void
    var copy: () -> Void
    var markUsed: () -> Void
    var clearHistory: () -> Void
    var hasPassword: Bool
    var usedCount: Int
    var options: Binding<PasswordOptions>
}

private struct JataActionsKey: FocusedValueKey { typealias Value = JataActions }

extension FocusedValues {
    var jata: JataActions? {
        get { self[JataActionsKey.self] }
        set { self[JataActionsKey.self] = newValue }
    }
}

/// File, Edit, View, Tools, Window and Help. SwiftUI supplies the standard Edit, View and Window items; these
/// add Jata's own.
struct JataCommands: Commands {
    @FocusedValue(\.jata) private var jata
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        // File
        CommandGroup(replacing: .newItem) {
            Button("New Password") { jata?.newPassword() }
                .keyboardShortcut("n")
                .disabled(jata == nil)
        }

        // Edit
        CommandGroup(after: .pasteboard) {
            Divider()
            Button("Copy Password") { jata?.copy() }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(!(jata?.hasPassword ?? false))
        }

        // View
        CommandGroup(before: .toolbar) {
            Toggle("Avoid Look-Alike Characters", isOn: option(\.excludeAmbiguous))
                .disabled(jata == nil)
            Divider()
        }

        // Tools
        CommandMenu("Tools") {
            Button("Mark Password as Used") { jata?.markUsed() }
                .keyboardShortcut("u")
                .disabled(!(jata?.hasPassword ?? false))
            Button("Clear Used-Password History…") { jata?.clearHistory() }
                .disabled((jata?.usedCount ?? 0) == 0)
            Divider()
            Toggle("Lowercase Letters", isOn: option(\.useLower)).disabled(jata == nil)
            Toggle("Uppercase Letters", isOn: option(\.useUpper)).disabled(jata == nil)
            Toggle("Digits", isOn: option(\.useDigits)).disabled(jata == nil)
            Toggle("Special Characters", isOn: option(\.useSpecial)).disabled(jata == nil)
            Divider()
            Button("Make Longer") { jata?.options.wrappedValue.length += 1 }
                .keyboardShortcut("=", modifiers: .command)
                .disabled(jata == nil || (jata?.options.wrappedValue.length ?? 0) >= PasswordOptions.maxLength)
            Button("Make Shorter") { jata?.options.wrappedValue.length -= 1 }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(jata == nil || (jata?.options.wrappedValue.length ?? 0) <= PasswordOptions.minLength)
            Divider()
            Button("Reset Settings to Defaults") { jata?.options.wrappedValue = PasswordOptions() }
                .disabled(jata == nil)
        }

        // Help
        CommandGroup(replacing: .help) {
            Button("Jata Help") { openWindow(id: "help") }.keyboardShortcut("?")
        }
    }

    private func option(_ key: WritableKeyPath<PasswordOptions, Bool>) -> Binding<Bool> {
        Binding(get: { jata?.options.wrappedValue[keyPath: key] ?? false },
                set: { jata?.options.wrappedValue[keyPath: key] = $0 })
    }
}

struct HelpView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Jata").font(.largeTitle.bold())
            Text("An offline password generator. Nothing leaves this Mac.").foregroundStyle(.secondary)
            section("Making a password", [
                "A new password appears as soon as Jata opens and whenever you change a setting.",
                "New Password (⌘N or Return) makes another. Copy (⇧⌘C) copies it; the clipboard clears itself after 30 seconds.",
                "Digits are shown in blue and special characters in orange, so the password is easier to read.",
            ])
            section("Settings", [
                "Choose the length and which kinds of characters to use, with a minimum count for each.",
                "Avoid Look-Alike Characters leaves out I, l, 1, O, 0 and |.",
                "Repeats sets how many different characters must appear before any character repeats.",
                "Settings are kept between launches. Tools ▸ Reset Settings to Defaults starts over.",
            ])
            section("Used passwords", [
                "Mark Password as Used (⌘U) remembers a password so it's never suggested again.",
                "Only a salted hash is stored, never the password itself.",
                "Tools ▸ Clear Used-Password History… forgets them all.",
            ])
        }
        .padding(28)
        .frame(width: 520, alignment: .leading)
    }

    private func section(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.title3.bold())
            ForEach(lines, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•")
                    Text(line).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

// MARK: - Look

/// A rounded card on the window background, like a settings group.
private struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)
            }
            VStack(alignment: .leading, spacing: 0) { content }
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08)))
        }
    }
}

/// One row inside a card: an icon, a title, and whatever controls go on the right.
private struct Row<Trailing: View>: View {
    var icon: String
    var title: String
    var subtitle: String?
    var enabled = true
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(enabled ? Color.accentColor : Color.secondary.opacity(0.5)))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }
}

private struct RowDivider: View {
    var body: some View { Divider().padding(.leading, 50) }
}

private extension Strength {
    var color: Color {
        switch self {
        case .weak: return .red
        case .fair: return .orange
        case .strong: return .green
        case .veryStrong: return .mint
        }
    }
}

// MARK: - Window

struct ContentView: View {
    // The settings chosen last time, so character types and their minimum counts are kept between launches.
    @State private var options = Settings.load().options
    @State private var password = ""
    @State private var error: String?
    @State private var copied = false
    @State private var copyGeneration = 0
    @State private var fullCycle = Settings.load().fullCycle
    @State private var cycle = Settings.load().cycle
    @State private var store = UsedPasswordStore(fileURL: UsedPasswordStore.defaultURL())
    @State private var usedCount = 0
    @State private var confirmClear = false

    private var maxCycle: Int { max(options.poolSize, 1) }

    // Layout: the password stays pinned at the top and the history line at the bottom; only the
    // settings between them scroll, and they scroll inside their own clipped area.
    var body: some View {
        VStack(spacing: 0) {
            passwordCard
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    lengthCard
                    charactersCard
                    repeatCard
                }
                .padding(20)
            }
            .clipped()
            Divider()
            footer
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
        }
        .frame(width: 500, height: 700)
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationSubtitle("Offline password generator")
        .onAppear { usedCount = store.count; generate() }
        .onChange(of: options) { _ in save(); generate() }
        .onChange(of: fullCycle) { _ in save(); generate() }
        .onChange(of: cycle) { _ in save(); generate() }
        .focusedSceneValue(\.jata, JataActions(
            newPassword: generate, copy: copy, markUsed: markUsed, clearHistory: { confirmClear = true },
            hasPassword: error == nil && !password.isEmpty, usedCount: usedCount, options: $options))
    }

    // MARK: the password

    private var passwordCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Group {
                if let error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.system(size: 14, weight: .medium))
                } else {
                    Text(colored(password))
                        .font(.system(size: 19, weight: .medium, design: .monospaced))
                        .textSelection(.enabled)
                        .lineSpacing(3)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)

            strengthBar

            HStack(spacing: 10) {
                Button(action: copy) {
                    Label(copied ? "Copied · clears in 30s" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(error != nil || password.isEmpty)

                Button(action: generate) {
                    Label("New", systemImage: "arrow.clockwise").frame(minWidth: 70)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .keyboardShortcut(.return)
                .help("Generate a new password (Return)")

                Button(action: markUsed) {
                    Image(systemName: "checkmark.seal")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .help("Mark as used: remember this password (as a salted hash) so it is never suggested again")
                .disabled(error != nil || password.isEmpty)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.08)))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }

    /// Digits and special characters in their own colors, so the password is easier to read and copy by eye.
    private func colored(_ text: String) -> AttributedString {
        var out = AttributedString()
        for ch in text {
            var piece = AttributedString(String(ch))
            if ch.isNumber {
                piece.foregroundColor = .blue
            } else if !ch.isLetter {
                piece.foregroundColor = .orange
            }
            out.append(piece)
        }
        return out
    }

    private var strengthBar: some View {
        let strength = options.strength
        let bits = Int(options.entropyBits.rounded())
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                ForEach(Strength.allCases, id: \.self) { level in
                    Capsule()
                        .fill(level <= strength ? strength.color : Color.secondary.opacity(0.2))
                        .frame(height: 5)
                }
            }
            HStack {
                Text(strength.label).font(.caption.weight(.semibold)).foregroundStyle(strength.color)
                Spacer()
                Text("\(bits) bits · \(options.poolSize) possible characters")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: settings

    private var lengthCard: some View {
        Card(title: "Length") {
            HStack(spacing: 12) {
                Slider(value: Binding(get: { Double(options.length) }, set: { options.length = Int($0) }),
                       in: Double(PasswordOptions.minLength)...Double(PasswordOptions.maxLength), step: 1)
                TextField("", value: $options.length, format: .number)
                    .multilineTextAlignment(.center)
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 52)
                    .textFieldStyle(.roundedBorder)
                Stepper("", value: $options.length,
                        in: PasswordOptions.minLength...PasswordOptions.maxLength).labelsHidden()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private var charactersCard: some View {
        Card(title: "Characters") {
            classRow("textformat.abc", "Lowercase", "a–z", $options.useLower, $options.minLower)
            RowDivider()
            classRow("textformat", "Uppercase", "A–Z", $options.useUpper, $options.minUpper)
            RowDivider()
            classRow("number", "Digits", "0–9", $options.useDigits, $options.minDigits)
            RowDivider()
            classRow("asterisk", "Special", nil, $options.useSpecial, $options.minSpecial)
            if options.useSpecial {
                TextField("Special characters", text: $options.specialSet)
                    .font(.system(.body, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                    .padding(.leading, 50)
                    .padding(.trailing, 12)
                    .padding(.bottom, 10)
            }
            RowDivider()
            Row(icon: "eye.slash", title: "Avoid look-alikes", subtitle: "Leaves out I l 1 O 0 |") {
                Toggle("", isOn: $options.excludeAmbiguous).toggleStyle(.switch).labelsHidden()
            }
        }
    }

    private func classRow(_ icon: String, _ title: String, _ subtitle: String?, _ on: Binding<Bool>,
                          _ min: Binding<Int>) -> some View {
        Row(icon: icon, title: title, subtitle: subtitle, enabled: on.wrappedValue) {
            if on.wrappedValue {
                HStack(spacing: 4) {
                    Text("at least").font(.caption).foregroundStyle(.secondary)
                    Text("\(min.wrappedValue)")
                        .font(.system(.body, design: .monospaced))
                        .frame(minWidth: 22, alignment: .trailing)
                    Stepper("", value: min, in: 0...PasswordOptions.maxLength).labelsHidden()
                }
            }
            Toggle("", isOn: on).toggleStyle(.switch).labelsHidden()
        }
    }

    /// The count shown and edited in the repeat card. In the default mode it shows the whole pool. Changing
    /// it (stepper or typing) always works: it switches to the set-number mode and keeps the value in range.
    private var cycleBinding: Binding<Int> {
        Binding(get: { fullCycle ? maxCycle : Swift.min(Swift.max(cycle, 1), maxCycle) },
                set: { newValue in
                    cycle = Swift.min(Swift.max(newValue, 1), maxCycle)
                    if fullCycle { fullCycle = false }
                })
    }

    private var repeatCard: some View {
        Card(title: "Repeats") {
            VStack(alignment: .leading, spacing: 12) {
                Picker("A character can repeat", selection: $fullCycle) {
                    Text("After all \(maxCycle) are used").tag(true)
                    Text("After a set number").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                HStack(spacing: 12) {
                    Text("Distinct characters before a repeat")
                    Spacer()
                    TextField("", value: cycleBinding, format: .number)
                        .multilineTextAlignment(.center)
                        .font(.system(.body, design: .monospaced))
                        .frame(width: 52)
                        .textFieldStyle(.roundedBorder)
                    Stepper("", value: cycleBinding, in: 1...maxCycle).labelsHidden()
                }
                Text(fullCycle
                     ? "Every one of the \(maxCycle) possible characters is used once before any repeats, so a password "
                       + "of \(maxCycle) characters or fewer never repeats one."
                     : "No character repeats within each run of \(cycleBinding.wrappedValue) characters.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
        }
    }

    private var footer: some View {
        HStack {
            Label("\(usedCount) used password\(usedCount == 1 ? "" : "s") remembered (hashes only) · nothing leaves this Mac",
                  systemImage: "lock.shield")
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button("Clear history…", role: .destructive) { confirmClear = true }
                .buttonStyle(.borderless)
                .font(.caption)
                .disabled(usedCount == 0)
        }
        .padding(.horizontal, 4)
        .confirmationDialog("Forget all used passwords?", isPresented: $confirmClear) {
            Button("Clear history", role: .destructive) { try? store.clear(); usedCount = store.count }
        } message: { Text("Previously used passwords could be suggested again.") }
    }

    // MARK: actions

    private func save() {
        var settings = Settings()
        settings.options = options
        settings.fullCycle = fullCycle
        settings.cycle = cycle
        settings.save()
    }

    private func generate() {
        options.length = Swift.min(Swift.max(options.length, PasswordOptions.minLength), PasswordOptions.maxLength)
        var o = options
        o.cycleSize = fullCycle ? nil : Swift.min(cycle, maxCycle)
        do { password = try PasswordGenerator.generateUnused(o, store: store); error = nil }
        catch { password = ""; self.error = "\(error)" }
        copied = false
    }

    private func markUsed() {
        do { try store.markUsed(password); usedCount = store.count; generate() }
        catch { self.error = "Could not save: \(error.localizedDescription)" }
    }

    private func copy() {
        let pb = NSPasteboard.general
        pb.clearContents(); pb.setString(password, forType: .string)
        let count = pb.changeCount
        copied = true
        copyGeneration += 1
        let generation = copyGeneration
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            if NSPasteboard.general.changeCount == count { NSPasteboard.general.clearContents() }
            if generation == copyGeneration { copied = false }
        }
    }
}
