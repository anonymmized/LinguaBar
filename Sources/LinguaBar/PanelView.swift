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
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(dark ? Color(white: 0.115) : Color(white: 0.995))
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

    private func language(_ selected: Language, from: Bool) -> some View {
        Menu {
            ForEach(languages, id: \.code) { language in
                Button { model.choose(language, from: from) } label: {
                    if selected == language { Label(language.name, systemImage: "checkmark") }
                    else { Text(language.name) }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Text(selected.name).fontWeight(.semibold)
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 7).frame(height: 27)
            .background(.primary.opacity(0.06), in: Capsule())
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
    }

    private var translator: some View {
        VStack(spacing: 8) {
            HStack(spacing: 3) {
                language(model.source, from: true)
                icon("arrow.left.arrow.right", "Поменять языки · ⌘R", active: true, action: model.swap)
                language(model.target, from: false)
                Spacer(minLength: 0)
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
                    Image(systemName: "clock.arrow.circlepath").frame(width: 24, height: 26)
                }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("История")
                icon(model.pinned ? "pin.fill" : "pin", "Закрепить поверх окон", active: model.pinned) { model.pinned.toggle() }
                icon("gearshape", "Настройки · ⌘,") { model.settings = true }
            }
            Divider()
            HStack(alignment: .top, spacing: 4) {
                ZStack(alignment: .topLeading) {
                    if model.input.isEmpty {
                        Text("Введите текст…").foregroundStyle(.secondary).padding(.leading, 5).allowsHitTesting(false)
                    }
                    TextEditor(text: Binding(get: { model.input }, set: { model.edit($0) }))
                        .scrollContentBackground(.hidden).focused($focused)
                        .onAppear { focused = true }
                }.font(.system(size: CGFloat(size)))
                if !model.input.isEmpty {
                    icon("xmark.circle.fill", "Очистить · ⌘K") { model.edit(""); focused = true }
                }
            }.padding(.leading, 3)
            HStack(alignment: .top, spacing: 2) {
                ScrollView {
                    Text(model.output.isEmpty ? (model.busy ? "Перевожу…" : "Перевод") : model.output)
                        .font(.system(size: CGFloat(size), weight: .medium))
                        .foregroundStyle(model.output.isEmpty ? Color.secondary : Color.primary)
                        .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                }.id(model.output)
                if !model.output.isEmpty {
                    icon("speaker.wave.2", "Озвучить или остановить", action: model.speak)
                }
            }
            .padding(10).frame(maxHeight: .infinity)
            .background(accent.opacity(0.105), in: RoundedRectangle(cornerRadius: 12))
            HStack(spacing: 6) {
                Button(action: model.paste) { Label("Вставить", systemImage: "doc.on.clipboard") }
                    .buttonStyle(.plain).foregroundStyle(.secondary).help("Вставить из буфера и перевести")
                icon("text.viewfinder", "Распознать текст на изображении из буфера · ⌘⇧V", action: model.scanClipboard)
                Spacer(minLength: 0)
                if !model.error.isEmpty {
                    Text(model.error).font(.caption).foregroundStyle(.red).lineLimit(2).help(model.error)
                } else if model.copied {
                    Image(systemName: "checkmark").foregroundStyle(accent)
                }
                Button {
                    if model.output.isEmpty { model.translate() } else { model.copy() }
                } label: {
                    HStack(spacing: 7) {
                        Text(model.copied ? "Скопировано" : (model.output.isEmpty ? "Перевести" : "Копировать")).fontWeight(.semibold)
                        Text("⌘↩").opacity(0.7)
                    }
                    .padding(.horizontal, 11).frame(height: 28)
                    .foregroundStyle(dark ? Color.black : Color.white).background(accent, in: Capsule())
                }.buttonStyle(.plain).disabled(model.busy || model.input.isEmpty)
            }.font(.system(size: 12)).padding(.leading, 7)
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
            }.pickerStyle(.segmented).tint(.blue)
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
