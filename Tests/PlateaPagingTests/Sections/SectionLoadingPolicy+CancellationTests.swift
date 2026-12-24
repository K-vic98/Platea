// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import Testing

extension SectionLoadingTests {
    @Test(arguments: [SectionLoadingPolicy.Presentation.asReady, .together])
    func cancelledBeforeAdmission(_ mode: SectionLoadingPolicy.Presentation) async {
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await SectionLoadingPolicy(presentation: mode).load([1]) { id in
                Issue.record("Started after cancellation")
                return id
            } onUpdate: { _ in
                Issue.record("Delivered after cancellation")
            }
        }
        await task.value
    }

    @Test(arguments: [SectionLoadingPolicy.Presentation.asReady, .together])
    func cancelWhileWaitingDiscardsTheUncommittedBatch(_ mode: SectionLoadingPolicy.Presentation) async throws {
        let requests = Requests()
        let policy = SectionLoadingPolicy(execution: .sequential, presentation: mode)
        let task = Task {
            await policy.load([1, 2]) { id in
                await requests.fetch(id)
            } onUpdate: { _ in
                Issue.record("Delivered after cancellation")
            }
        }
        defer { task.cancel() }
        try await requests.waitForStart(1)
        task.cancel()
        await requests.finish(1)
        await task.value
    }

    @Test(arguments: [SectionLoadingPolicy.Presentation.asReady, .together])
    @MainActor func cancellationWaitsForUncooperativeFetches(_ mode: SectionLoadingPolicy.Presentation) async {
        let transport = CancellingTransport()
        let policy = SectionLoadingPolicy(execution: .parallel(maxConcurrent: 2), presentation: mode)
        transport.parent = Task {
            await policy.load([1, 2, 3]) { id in
                await transport.fetch(id)
            } onUpdate: { _ in
                Issue.record("Delivered a cancelled result")
            }
            #expect(transport.completed.sorted() == [1, 2])
        }
        await transport.parent?.value
    }

    @Test("Cancellation with only the final result outstanding discards the entire batch")
    @MainActor func cancelBeforeCommit() async {
        let transport = CancellingTransport()
        let policy = SectionLoadingPolicy(execution: .sequential, presentation: .together)
        transport.parent = Task {
            await policy.load([1, 2]) { id in
                if id == 1 { return 10 }
                return await transport.fetch(id)
            } onUpdate: { _ in
                Issue.record("Committed after cancellation")
            }
        }
        await transport.parent?.value
        #expect(transport.completed == [2])
    }

    @Test("Cancellation inside the final update does not retract or repeat the batch")
    func cancelDuringCommit() async {
        let task = Task {
            var updates: [[Int]] = []
            await SectionLoadingPolicy(presentation: .together).load([2, 1]) {
                $0
            } onUpdate: { batch in
                withUnsafeCurrentTask { $0?.cancel() }
                await Task.yield()
                #expect(Task.isCancelled)
                updates.append(batch.map(\.result))
            }
            #expect(Task.isCancelled)
            #expect(updates == [[2, 1]])
        }
        await task.value
    }
}
