import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: PhraseViewModel

    @State private var searchText = ""
    @State private var selectedPhraseID: UUID?
    @State private var title = ""
    @State private var content = ""

    private let insertionService = TextInsertionService()

    private var selectedPhrase: Phrase? {
        guard let selectedPhraseID else {
            return nil
        }
        return viewModel.phrases.first { $0.id == selectedPhraseID }
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                TextField("搜索快捷语句", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .padding()

                List(viewModel.search(searchText), selection: $selectedPhraseID) { phrase in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(phrase.title)
                            .font(.headline)
                        Text(phrase.content)
                            .lineLimit(2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .tag(phrase.id)
                }

                Divider()

                HStack {
                    Button {
                        createPhrase()
                    } label: {
                        Label("新增", systemImage: "plus")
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
        .onAppear {
            selectInitialPhrase()
        }
        .onChange(of: selectedPhraseID) { _ in
            loadSelectedPhrase()
        }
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

                HStack {
                    Button("保存") {
                        saveCurrentPhrase()
                    }
                    .keyboardShortcut("s", modifiers: .command)

                    Button("插入当前光标") {
                        insertionService.insert(content)
                    }
                    .keyboardShortcut(.return, modifiers: [.command, .shift])
                    .buttonStyle(.borderedProminent)

                    Spacer()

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
            return
        }
        title = phrase.title
        content = phrase.content
    }

    private func saveCurrentPhrase() {
        guard let selectedPhraseID else {
            return
        }
        viewModel.update(
            id: selectedPhraseID,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content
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
