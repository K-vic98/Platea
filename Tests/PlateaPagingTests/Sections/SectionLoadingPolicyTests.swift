// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

struct SectionLoadingTests {
    @Test func updateRunsOnTheCallingActor() async {
        let result = await SectionConsumer().run()
        #expect(result == [3, 1, 2])
    }

    @Test("A nonisolated caller receives a complete batch, including nil results and duplicate inputs")
    nonisolated func nonisolatedUpdate() async {
        var updates = 0
        await SectionLoadingPolicy(presentation: .together).load([2, 1, 2]) { id -> Int? in
            id == 1 ? nil : id * 10
        } onUpdate: { batch in
            let isolation: (any Actor)? = #isolation
            #expect(isolation == nil)
            #expect(batch.map(\.request) == [2, 1, 2])
            #expect(batch.map(\.result) == [20, nil, 20])
            updates += 1
        }
        #expect(updates == 1)
    }

    @Test(arguments: [SectionLoadingPolicy.Presentation.asReady, .together])
    @MainActor func boundedParallel(_ mode: SectionLoadingPolicy.Presentation) async throws {
        let requests = Requests()
        let policy = SectionLoadingPolicy(execution: .parallel(maxConcurrent: 2), presentation: mode)
        var batches: [[Int]] = []
        let task = Task {
            await policy.load([1, 2, 3]) { id in
                await requests.fetch(id)
            } onUpdate: { batch in
                MainActor.preconditionIsolated()
                batches.append(batch.map(\.result))
                for pair in batch { #expect(pair.result == pair.request * 10) }
            }
        }
        defer { task.cancel() }
        try await requests.waitForStart(1)
        try await requests.waitForStart(2)
        await requests.finish(2)
        try await requests.waitForStart(3)
        #expect(batches == (mode == .asReady ? [[20]] : []))
        await requests.finish(1)
        await requests.finish(3)
        await task.value
        #expect(await requests.maxInFlight == 2)
        if mode == .together {
            #expect(batches == [[10, 20, 30]])
        } else {
            #expect(batches.count == 3)
            #expect(batches.flatMap { $0 }.sorted() == [10, 20, 30])
        }
    }

    @Test(
        arguments: [
            SectionLoadingPolicy.Execution.sequential, .parallel(maxConcurrent: 1), .parallel(maxConcurrent: 0),
            .parallel(maxConcurrent: Int.min),
        ],
        [SectionLoadingPolicy.Presentation.asReady, .together])
    func serialOrderAndIndependentFailures(
        _ mode: SectionLoadingPolicy.Execution,
        _ presentation: SectionLoadingPolicy.Presentation
    ) async {
        enum Failure: Error { case offline }
        let policy = SectionLoadingPolicy(execution: mode, presentation: presentation)
        var delivered: [[Int]] = []
        await policy.load([1, 2, 3]) { id -> Result<Int, Failure> in
            id == 2 ? .failure(.offline) : .success(id)
        } onUpdate: { values in
            delivered.append(values.map { (try? $0.result.get()) ?? -1 })
        }
        #expect(delivered == (presentation == .asReady ? [[1], [-1], [3]] : [[1, -1, 3]]))
        await policy.load([Int]()) {
            $0
        } onUpdate: { _ in
            Issue.record("Empty batch")
        }
    }
}
