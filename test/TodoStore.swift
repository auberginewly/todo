//
//  TodoStore.swift
//  test
//

import Foundation
import Observation

@available(*, deprecated, message: "Use SwiftData with @Query and modelContext directly.")
@Observable
final class TodoStore {
    private(set) var items: [TodoItem] = []
    static let maxTitleLength = 200

    init(userDefaults: UserDefaults = .standard) {
        _ = userDefaults
    }

    /// 返回是否成功添加（空白或超长则失败）
    @discardableResult
    func add(title raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let title = String(trimmed.prefix(Self.maxTitleLength))
        let item = TodoItem(title: title)
        items.insert(item, at: 0)
        return true
    }

    func toggle(id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].isCompleted.toggle()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            guard items.indices.contains(index) else { continue }
            items.remove(at: index)
        }
    }

    func delete(id: UUID) {
        items.removeAll { $0.id == id }
    }
}
