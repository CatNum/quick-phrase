import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: PhraseViewModel

    @AppStorage("compactMode") private var compactMode = true
    @State private var searchText = ""
    @State private var selectedPhraseID: UUID?
    @State private var title = ""
    @State private var content = ""
    @State private var placeholdersEnabled = true
    @State private var showingSettings = false
    @State private var pendingPhrase: Phrase?
    @State private var pendingValues: [String: String] = [:]
    @State private var showingOutputConfirmation = false

    private var selectedPhrase: Phrase? {
        guard let selectedPhraseID else {
            return nil
        }
        return viewModel.phrases.first { $0.id == selectedPhraseID }
    }

    var body: some View {
        Group {
            if compactMode {
                compactView
            } else {
                fullView
            }
        }
        .background(WindowConfigurator())
        .sheet(isPresented: $showingSettings) {
            VariableSettingsView(viewModel: viewModel)
        }
        .sheet(isPresented: $showingOutputConfirmation) {
            OutputConfirmationView(
                phrase: pendingPhrase,
                values: $pendingValues,
                storedValues: viewModel.variables,
                onCancel: cancelOutput,
                onConfirm: confirmOutput(saveChanges:)
            )
        }
        .onAppear {
            selectInitialPhrase()
        }
        .onChange(of: selectedPhraseID) { _ in
            loadSelectedPhrase()
        }
    }

    private var compactView: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "text.quote")
                TextField("搜索快捷语句", text: $searchText)
                    .textFieldStyle(.plain)
                Button {
                    compactMode = false
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                }
                .buttonStyle(.borderless)
                .help("展开完整界面")
            }
            .padding(12)

            Divider()

            List(viewModel.search(searchText), selection: $selectedPhraseID) { phrase in
                phraseRow(phrase, compact: true)
                    .tag(phrase.id)
            }
            .listStyle(.plain)
        }
        .frame(width: 340, height: 330)
    }

    private var fullView: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                TextField("搜索快捷语句", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding()

                List(viewModel.search(searchText), selection: $selectedPhraseID) { phrase in
                    phraseRow(phrase, compact: false)
                        .tag(phrase.id)
                }

                Divider()

                HStack {
                    Button {
                        createPhrase()
                    } label: {
                        Label("新增", systemImage: "plus")
                    }

                    Button {
                        showingSettings = true
                    } label: {
                        Label("变量", systemImage: "list.bullet.rectangle")
                    }

                    Spacer()
                    Text("\(viewModel.phrases.count) 条")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280)
        } detail: {
            editor
        }
        .frame(minWidth: 760, minHeight: 500)
    }

    @ViewBuilder
    private func phraseRow(_ phrase: Phrase, compact: Bool) -> some View {
        let missingNames = missingVariables(for: phrase)
        let available = missingNames.isEmpty

        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(phrase.title)
                    .font(compact ? .body : .headline)
                Text(phrase.content)
                    .lineLimit(compact ? 1 : 2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !available {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
                    .help("缺少预设变量：\(missingNames.joined(separator: "、"))")
            }

            if compact {
                Button("输入") {
                    beginOutput(for: phrase)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!available)
            }
        }
        .padding(.vertical, compact ? 6 : 4)
        .opacity(available ? 1 : 0.45)
        .disabled(!available)
        .help(available ? "" : "缺少预设变量：\(missingNames.joined(separator: "、"))")
    }

    @ViewBuilder
    private var editor: some View {
        if selectedPhrase != nil {
            VStack(alignment: .leading, spacing: 16) {
                TextField("名称", text: $title)
                    .textFieldStyle(.roundedBorder)
                    .font(.title3)

                TextEditor(text: $content)
                    .font(.body)
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.secondary.opacity(0.25))
                    }

                Toggle(
                    "启用占位符",
                    isOn: Binding(
                        get: { placeholdersEnabled || !PlaceholderResolver.names(in: content).isEmpty },
                        set: { placeholdersEnabled = $0 }
                    )
                )
                .disabled(!PlaceholderResolver.names(in: content).isEmpty)
                .help(
                    PlaceholderResolver.names(in: content).isEmpty
                        ? "开启后，输出前会读取预设变量并确认"
                        : "包含占位符的快捷语句必须启用此功能"
                )

                HStack {
                    Button("保存") {
                        saveCurrentPhrase()
                    }
                    .keyboardShortcut("s", modifiers: .command)

                    Button("输入") {
                        if let selectedPhrase {
                            beginOutput(for: selectedPhrase)
                        }
                    }
                    .keyboardShortcut(.return, modifiers: [.command, .shift])
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedPhrase.map { missingVariables(for: $0).isEmpty == false } ?? true)

                    Spacer()

                    Button("缩小版") {
                        compactMode = true
                    }

                    Button("删除", role: .destructive) {
                        deleteCurrentPhrase()
                    }
                }
            }
            .padding(24)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "text.badge.plus")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("还没有快捷语句")
                    .font(.title3)
                Text("点击左下角“新增”创建第一条语句")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func missingVariables(for phrase: Phrase) -> [String] {
        phrase.placeholderNames.filter { viewModel.variables[$0] == nil }
    }

    private func beginOutput(for phrase: Phrase) {
        guard missingVariables(for: phrase).isEmpty else {
            return
        }
        if phrase.placeholderNames.isEmpty {
            AppDelegate.shared?.insert(phrase.content)
            return
        }
        pendingPhrase = phrase
        pendingValues = Dictionary(
            uniqueKeysWithValues: phrase.placeholderNames.map { ($0, viewModel.variables[$0] ?? "") }
        )
        showingOutputConfirmation = true
    }

    private func confirmOutput(saveChanges: Bool) {
        guard let pendingPhrase else {
            return
        }
        if saveChanges {
            for name in pendingPhrase.placeholderNames
                where pendingValues[name] != viewModel.variables[name] {
                viewModel.setVariable(name: name, value: pendingValues[name] ?? "")
            }
        }
        let output = pendingPhrase.placeholdersEnabled
            ? PlaceholderResolver.replacing(pendingPhrase.content, values: pendingValues)
            : pendingPhrase.content
        showingOutputConfirmation = false
        self.pendingPhrase = nil
        AppDelegate.shared?.insert(output)
    }

    private func cancelOutput() {
        showingOutputConfirmation = false
        pendingPhrase = nil
    }

    private func createPhrase() {
        let phrase = viewModel.add(title: "新快捷语句", content: "")
        selectedPhraseID = phrase.id
        loadSelectedPhrase()
    }

    private func selectInitialPhrase() {
        if selectedPhraseID == nil {
            selectedPhraseID = viewModel.phrases.first?.id
        }
        loadSelectedPhrase()
    }

    private func loadSelectedPhrase() {
        guard let phrase = selectedPhrase else {
            title = ""
            content = ""
            placeholdersEnabled = true
            return
        }
        title = phrase.title
        content = phrase.content
        placeholdersEnabled = phrase.placeholdersEnabled
    }

    private func saveCurrentPhrase() {
        guard let selectedPhraseID else {
            return
        }
        viewModel.update(
            id: selectedPhraseID,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content,
            placeholdersEnabled: placeholdersEnabled
        )
    }

    private func deleteCurrentPhrase() {
        guard let selectedPhraseID else {
            return
        }
        viewModel.delete(id: selectedPhraseID)
        self.selectedPhraseID = viewModel.phrases.first?.id
        loadSelectedPhrase()
    }
}

private struct OutputConfirmationView: View {
    let phrase: Phrase?
    @Binding var values: [String: String]
    let storedValues: [String: String]
    let onCancel: () -> Void
    let onConfirm: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("确认输入")
                .font(.title2)

            if let phrase {
                Text(phrase.title)
                    .foregroundStyle(.secondary)
                ForEach(phrase.placeholderNames, id: \.self) { name in
                    TextField(name, text: binding(for: name))
                }
                Text(PlaceholderResolver.replacing(phrase.content, values: values))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            HStack {
                Spacer()
                Button("取消", action: onCancel)
                if hasChanges {
                    Button("仅本次输入") {
                        onConfirm(false)
                    }
                    Button("输入并更新预设") {
                        onConfirm(true)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("输入") {
                        onConfirm(false)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    private var hasChanges: Bool {
        guard let phrase else {
            return false
        }
        return phrase.placeholderNames.contains { name in
            values[name] != storedValues[name]
        }
    }

    private func binding(for name: String) -> Binding<String> {
        Binding(
            get: { values[name] ?? "" },
            set: { values[name] = $0 }
        )
    }
}

private struct VariableSettingsView: View {
    @ObservedObject var viewModel: PhraseViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    @State private var newValue = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("预设变量")
                    .font(.title2)
                Spacer()
                Button("完成") {
                    dismiss()
                }
            }

            List {
                ForEach(viewModel.variables.keys.sorted(), id: \.self) { name in
                    HStack {
                        Text("{{\(name)}}")
                            .frame(width: 160, alignment: .leading)
                        TextField(
                            "变量值",
                            text: Binding(
                                get: { viewModel.variables[name] ?? "" },
                                set: { viewModel.setVariable(name: name, value: $0) }
                            )
                        )
                        Button(role: .destructive) {
                            viewModel.removeVariable(name: name)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            HStack {
                TextField("变量名", text: $newName)
                TextField("变量值", text: $newValue)
                Button("添加") {
                    viewModel.setVariable(name: newName, value: newValue)
                    newName = ""
                    newValue = ""
                }
                .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 620, height: 420)
    }
}
