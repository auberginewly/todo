//
//  ContentView.swift
//  test
//
//  Created by aubergine on 2026/4/6.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TodoItem.createdAt, order: .reverse) private var items: [TodoItem]
    @Namespace private var detailNamespace

    @State private var isPresentingCreateSheet = false
    @State private var createTitle = ""
    @State private var createNotes = ""
    @State private var selectedDetailID: UUID?

    @State private var addFeedbackTrigger = 0
    @State private var toggleFeedbackTrigger = 0
    @State private var detailFeedbackTrigger = 0

    private static let maxTitleLength = 200
    private static let maxNotesLength = 2000

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .navigationTitle("待办")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                addBar
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
        .sheet(isPresented: $isPresentingCreateSheet) {
            createTodoSheet
        }
        .overlay { detailOverlay }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.8), trigger: addFeedbackTrigger)
        .sensoryFeedback(.selection, trigger: toggleFeedbackTrigger)
        .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.6), trigger: detailFeedbackTrigger)
    }

    private var addBar: some View {
        HStack {
            Spacer()
            Button {
                openCreateSheet()
            } label: {
                Label("添加待办", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
            }
            .modifier(AddButtonStyleModifier())
            Spacer()
        }
    }

    private var listContent: some View {
        List {
            ForEach(items) { item in
                let isExpanded = selectedDetailID == item.id
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        item.isCompleted.toggle()
                        toggleFeedbackTrigger += 1
                    } label: {
                        Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isCompleted ? .green : .secondary)
                            .font(.title2)
                            .padding(.top, 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.isCompleted ? "标记为未完成" : "标记为已完成")

                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.title)
                            .font(.headline)
                            .strikethrough(item.isCompleted)
                            .foregroundStyle(item.isCompleted ? .secondary : .primary)
                        if !item.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(item.notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .modifier(TodoCardStyleModifier())
                .matchedGeometryEffect(id: item.id, in: detailNamespace)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.45) {
                    withAnimation(.spring(response: 0.44, dampingFraction: 0.88)) {
                        selectedDetailID = item.id
                    }
                    detailFeedbackTrigger += 1
                }
                .opacity(isExpanded ? 0.01 : 1.0)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .onDelete(perform: deleteItems)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .scrollDismissesKeyboard(.interactively)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("暂无待办", systemImage: "checklist")
        } description: {
            Text("点击下方“添加待办”创建第一条任务")
        }
    }

    private var createTodoSheet: some View {
        NavigationStack {
            Form {
                Section("标题") {
                    TextField("例如：准备周会", text: $createTitle)
                        .textInputAutocapitalization(.sentences)
                }
                Section("详细描述") {
                    TextField("可选：记录补充说明", text: $createNotes, axis: .vertical)
                        .lineLimit(4...8)
                }
            }
            .navigationTitle("新建待办")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        isPresentingCreateSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") {
                        createTodo()
                    }
                    .disabled(trimmedCreateTitle.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var trimmedCreateTitle: String {
        createTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @ViewBuilder
    private var detailOverlay: some View {
        if let item = selectedDetailItem {
            ZStack {
                Color.black.opacity(0.20)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { closeDetail() }

                TodoExpandedDetailCard(
                    item: item,
                    namespace: detailNamespace,
                    onClose: closeDetail
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 32)
                .transition(.opacity)
            }
            .zIndex(100)
        }
    }

    private var selectedDetailItem: TodoItem? {
        guard let selectedDetailID else { return nil }
        return items.first(where: { $0.id == selectedDetailID })
    }

    private func openCreateSheet() {
        createTitle = ""
        createNotes = ""
        isPresentingCreateSheet = true
    }

    private func createTodo() {
        let title = String(trimmedCreateTitle.prefix(Self.maxTitleLength))
        guard !title.isEmpty else { return }
        let notes = String(createNotes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxNotesLength))
        modelContext.insert(TodoItem(title: title, notes: notes))
        addFeedbackTrigger += 1
        isPresentingCreateSheet = false
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(items[index])
        }
    }

    private func closeDetail() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.92)) {
            selectedDetailID = nil
        }
    }
}

private struct TodoCardStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

private struct AddButtonStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .buttonStyle(.glass)
        } else {
            content
                .buttonStyle(.borderedProminent)
        }
    }
}

private struct TodoExpandedDetailCard: View {
    @Environment(\.modelContext) private var modelContext
    let item: TodoItem
    let namespace: Namespace.ID
    let onClose: () -> Void

    @State private var isEditing = false
    @State private var draftTitle = ""
    @State private var draftNotes = ""

    private static let maxTitleLength = 200
    private static let maxNotesLength = 2000

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("待办详情")
                    .font(.headline)
                Spacer()
                Button("关闭") {
                    onClose()
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }

            if isEditing {
                TextField("请输入标题", text: $draftTitle)
                    .textFieldStyle(.roundedBorder)
                    .font(.headline)
                TextField("可选：补充说明", text: $draftNotes, axis: .vertical)
                    .lineLimit(4...8)
                    .textFieldStyle(.roundedBorder)
            } else {
                Text(item.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)

                if item.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("暂无详细描述")
                        .foregroundStyle(.secondary)
                } else {
                    Text(item.notes)
                        .foregroundStyle(.primary)
                }
            }

            Divider()

            HStack {
                Label("创建时间", systemImage: "clock")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }

            Toggle("已完成", isOn: completionBinding)

            HStack(spacing: 10) {
                Button(isEditing ? "取消" : "编辑") {
                    if isEditing {
                        cancelEditing()
                    } else {
                        startEditing()
                    }
                }
                .buttonStyle(.bordered)

                Spacer(minLength: 0)

                Button("保存") {
                    saveChanges()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isEditing || trimmedTitle.isEmpty)
                .opacity(isEditing ? 1 : 0)
                .allowsHitTesting(isEditing)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(TodoCardStyleModifier())
        .matchedGeometryEffect(id: item.id, in: namespace)
        .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        .onAppear {
            draftTitle = item.title
            draftNotes = item.notes
        }
    }

    private var completionBinding: Binding<Bool> {
        Binding(
            get: { item.isCompleted },
            set: { newValue in
                item.isCompleted = newValue
                try? modelContext.save()
            }
        )
    }

    private var trimmedTitle: String {
        draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func saveChanges() {
        let title = String(trimmedTitle.prefix(Self.maxTitleLength))
        guard !title.isEmpty else { return }
        let notes = String(draftNotes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxNotesLength))

        item.title = title
        item.notes = notes
        try? modelContext.save()
        isEditing = false
    }

    private func startEditing() {
        draftTitle = item.title
        draftNotes = item.notes
        isEditing = true
    }

    private func cancelEditing() {
        draftTitle = item.title
        draftNotes = item.notes
        isEditing = false
    }
}

#Preview {
    ContentView()
        .modelContainer(for: TodoItem.self, inMemory: true)
}
