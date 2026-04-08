//
//  testTests.swift
//  testTests
//
//  Created by aubergine on 2026/4/6.
//

import Foundation
import Testing
import SwiftData
@testable import test

struct TodoItemSwiftDataTests {

    private func makeContainer(isStoredInMemoryOnly: Bool = true) throws -> ModelContainer {
        let schema = Schema([TodoItem.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: isStoredInMemoryOnly)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @Test func insertAndFetch() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        context.insert(TodoItem(title: "买牛奶", notes: "全脂 2L"))

        let descriptor = FetchDescriptor<TodoItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let items = try context.fetch(descriptor)

        #expect(items.count == 1)
        #expect(items[0].title == "买牛奶")
        #expect(items[0].notes == "全脂 2L")
        #expect(items[0].isCompleted == false)
    }

    @Test func toggleCompletion() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let item = TodoItem(title: "任务")
        context.insert(item)
        item.isCompleted.toggle()

        let items = try context.fetch(FetchDescriptor<TodoItem>())
        #expect(items.count == 1)
        #expect(items[0].isCompleted == true)
    }

    @Test func deleteItem() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let first = TodoItem(title: "a")
        let second = TodoItem(title: "b")
        context.insert(first)
        context.insert(second)

        context.delete(second)

        let descriptor = FetchDescriptor<TodoItem>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let items = try context.fetch(descriptor)
        #expect(items.count == 1)
        #expect(items[0].title == "a")
    }

    @Test func persistenceRoundTrip() throws {
        let container = try makeContainer()
        let context1 = ModelContext(container)
        context1.insert(TodoItem(title: "持久化", notes: "描述也要保存"))
        try context1.save()

        let context2 = ModelContext(container)
        let items = try context2.fetch(FetchDescriptor<TodoItem>())
        #expect(items.count == 1)
        #expect(items[0].title == "持久化")
        #expect(items[0].notes == "描述也要保存")
    }
}
