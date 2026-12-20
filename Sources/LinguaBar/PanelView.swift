import SwiftUI

private enum Palette: String, CaseIterable {
    case nebula, aurora, ember, mono

    func color(dark: Bool) -> Color {
        switch self {
        case .nebula: dark ? Color(red: 0.53, green: 0.76, blue: 1) : Color(red: 0.1, green: 0.34, blue: 0.78)
        case .aurora: dark ? Color(red: 0.42, green: 0.9, blue: 0.75) : Color(red: 0, green: 0.44, blue: 0.34)
        case .ember: dark ? Color(red: 1, green: 0.62, blue: 0.47) : Color(red: 0.72, green: 0.24, blue: 0.12)
        case .mono: dark ? .white : .black
        }
    }
}

struct PanelView: View {
    @ObservedObject var model: Translator
    let resize: () -> Void
    @Environment(\.colorScheme) private var system
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("themeID") private var palette = Palette.nebula
    @AppStorage("widePanel") private var wide = false
    @AppStorage("textSize") private var size = 16
    @FocusState private var focused: Bool

    private var dark: Bool { appearance == "system" ? system == .dark : appearance == "dark" }
    private var accent: Color { palette.color(dark: dark) }

    var body: some View {
        Group {
            if model.settings { preferences } else { translator }
        }
        .padding(model.settings ? 12 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(.primary.opacity(0.14)))
        .tint(accent)
        .environment(\.colorScheme, dark ? .dark : .light)
        .onChange(of: wide) { _ in resize() }
        .onChange(of: model.settings) { _ in resize() }
        .onChange(of: model.focusRequest) { _ in focused = true }
    }

    private func icon(_ name: String, _ hint: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 13, weight: .medium))
                .foregroundStyle(active ? accent : Color.primary.opacity(0.65))
                .frame(width: 26, height: 26).contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(hint).accessibilityLabel(hint)
    }

    private var surface: Color {
        dark ? Color(red: 0.095, green: 0.102, blue: 0.13) : Color(white: 0.997)
    }

    private func language(_ selected: Language, from: Bool) -> some View {
        Menu {
            ForEach(languages, id: \.code) { language in
                Button { model.choose(language, from: from) } label: {
                    if selected == language { Label(language.name, systemImage: "checkmark") }
                    else { Text(language.name) }
                }
            }
        } label: {
            Text(selected.name)
        }
        .menuStyle(.borderlessButton).fixedSize()
        .font(.system(size: 12, weight: .semibold))
        .padding(.horizontal, 7).frame(height: 25)
        .background(accent.opacity(0.11), in: Capsule())
        .accessibilityLabel(from ? "Язык оригинала" : "Язык перевода")
    }

    private var history: some View {
        Menu {
            if model.history.isEmpty { Text("История пуста") }
            else {
                ForEach(model.history, id: \.createdAt) { item in
                    Button(String(item.title.prefix(65))) { model.restore(item) }
                }
                Divider()
                Button("Очистить историю", action: model.clearHistory)
            }
        } label: {
            Image(systemName: "clock.arrow.circlepath")
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .frame(width: 26, height: 26).help("История").accessibilityLabel("История")
    }

    private var sourcePane: some View {
        VStack(spacing: 10) {
            HStack(spacing: 2) {
                language(model.source, from: true)
                Spacer()
                icon("doc.on.clipboard", "Вставить и перевести", action: model.paste)
                icon("text.viewfinder", "Распознать изображение из буфера · ⌘⇧V", action: model.scanClipboard)
                Divider().frame(height: 13).padding(.horizontal, 4)
                history
                icon(model.pinned ? "pin.fill" : "pin", "Закрепить поверх окон", active: model.pinned) { model.pinned.toggle() }
                icon("gearshape", "Настройки · ⌘,") { model.settings = true }
            }
            HStack(alignment: .top, spacing: 2) {
                ZStack(alignment: .topLeading) {
                    if model.input.isEmpty {
                        Text("Введите текст…").foregroundStyle(.secondary).padding(.leading, 5).allowsHitTesting(false)
                    }
                    TextEditor(text: Binding(get: { model.input }, set: { model.edit($0) }))
                        .scrollContentBackground(.hidden).focused($focused)
                        .onAppear { focused = true }
                }.font(.system(size: CGFloat(size), design: .rounded))
                if !model.input.isEmpty {
                    icon("xmark", "Очистить · ⌘K") { model.edit(""); focused = true }
                }
            }
        }
        .padding(.horizontal, 13).padding(.top, 12).padding(.bottom, 15)
        .frame(maxHeight: .infinity)
    }

    private var primaryAction: some View {
        let ready = !model.output.isEmpty
        let disabled = model.busy || model.input.isEmpty
        return Button {
            if ready { model.copy() } else { model.translate() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: model.copied ? "checkmark" : (ready ? "doc.on.doc" : "arrow.right"))
                Text(model.copied ? "Скопировано" : (ready ? "Копировать" : "Перевести"))
            }
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 10).frame(height: 26)
            .foregroundStyle(disabled ? Color.secondary : (dark ? surface : Color.white))
            .background(disabled ? Color.primary.opacity(0.06) : accent, in: Capsule())
        }.buttonStyle(.plain).disabled(disabled).help("Перевести или скопировать · ⌘↩")
    }

    private var resultPane: some View {
        VStack(spacing: 10) {
            HStack(spacing: 4) {
                language(model.target, from: false)
                Spacer()
                if !model.output.isEmpty {
                    icon("speaker.wave.2", "Озвучить или остановить", action: model.speak)
                }
                primaryAction
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    if !model.error.isEmpty {
                        Text(model.error).font(.caption).foregroundStyle(.red)
                    }
                    if model.error.isEmpty || !model.output.isEmpty {
                        Text(model.output.isEmpty ? (model.busy ? "Обработка…" : "Перевод") : model.output)
                            .font(.system(size: CGFloat(size), weight: .medium, design: .rounded))
                            .foregroundStyle(model.output.isEmpty ? Color.secondary : Color.primary)
                            .textSelection(.enabled)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.id(model.output).padding(.horizontal, 5)
        }
        .padding(.horizontal, 13).padding(.top, 16).padding(.bottom, 10)
        .frame(maxHeight: .infinity)
        .background(LinearGradient(colors: [accent.opacity(0.115), accent.opacity(0.045)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private var translator: some View {
        VStack(spacing: 0) {
            sourcePane
            resultPane
        }
        .overlay {
            ZStack {
                Divider()
                icon("arrow.up.arrow.down", "Поменять языки · ⌘R", active: true, action: model.swap)
                    .padding(2).background(surface, in: Circle())
                    .overlay(Circle().strokeBorder(accent.opacity(0.28)))
                    .shadow(color: .black.opacity(0.09), radius: 3, y: 1)
            }
        }
    }

    private var preferences: some View {
        VStack(spacing: 9) {
            HStack {
                icon("chevron.left", "Назад · Esc") { model.settings = false }
                Text("Настройки").font(.headline)
                Spacer()
                Text("⌥⌘T").foregroundStyle(.secondary)
            }
            Picker("Оформление", selection: $appearance) {
                Text("Авто").tag("system")
                Text("Светлое").tag("light")
                Text("Тёмное").tag("dark")
            }.pickerStyle(.segmented).labelsHidden()
            HStack {
                Text("Акцент")
                Spacer()
                ForEach(Palette.allCases, id: \.self) { theme in
                    Button { palette = theme } label: {
                        Circle().fill(theme.color(dark: dark)).frame(width: 19, height: 19)
                            .overlay { if palette == theme { Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(dark ? Color.black : Color.white) } }
                    }.buttonStyle(.plain).help(theme.rawValue.capitalized)
                }
            }
            HStack {
                Toggle("Широкое окно", isOn: $wide)
                Spacer()
                Stepper("Текст  \(size) пт", value: $size, in: 13...22)
            }
            Divider()
            Option("Автоперевод при вводе", "autoTranslate")
            Option("Направление по алфавиту", "smartDirection")
            Option("Вставлять из буфера при открытии", "pasteClipboardOnOpen")
            Option("Копировать результат", "copyAfterTranslation")
            Option("Сохранять историю", "keepHistory")
            Option("Скрывать при потере фокуса", "autoHide")
            Option("Открывать при запуске", "showOnLaunch")
            Text("Для онлайн-перевода текст отправляется в MyMemory.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .toggleStyle(.switch).tint(palette == .mono ? Color.gray : accent).controlSize(.small).padding(.horizontal, 5)
    }
}

private struct Option: View {
    let title: String
    @AppStorage private var value: Bool

    init(_ title: String, _ key: String) {
        self.title = title
        _value = AppStorage(wrappedValue: UserDefaults.standard.bool(forKey: key), key)
    }

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: $value).labelsHidden()
        }
    }
}
