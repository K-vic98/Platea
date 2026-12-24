// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import Foundation
import PlateaPaging

@MainActor
final class DiscoverLoader {
    enum Failure: Error, Equatable { case offline }
    typealias Shelf = SectionState<[Coffee], Failure>

    private(set) var shelves = ["Filter coffee", "Espresso", "Decaf"].map(Shelf.init(sectionID:))
    private(set) var policy = SectionLoadingPolicy(execution: .parallel(maxConcurrent: 3))
    private var jobs: [UUID: Task<Void, Never>] = [:]
    var onChange: (@MainActor () -> Void)?

    func cancelLoads() {
        for job in jobs.values { job.cancel() }
        jobs.removeAll()
        for index in shelves.indices { _ = shelves[index].reduce(.cancel) }
    }

    func reload(policy next: SectionLoadingPolicy? = nil, failMiddle: Bool = false) {
        cancelLoads()
        if let next { policy = next }
        let requests = shelves.indices.compactMap { index -> Shelf.Request? in
            _ = shelves[index].reduce(.reset)
            return shelves[index].reduce(.appeared)
        }
        run(requests, failMiddle: failMiddle)
    }

    func failEspresso() {
        guard let index = shelves.firstIndex(where: { $0.sectionID == "Espresso" }),
            let request = shelves[index].reduce(.refresh)
        else { return }
        run([request], failMiddle: true)
    }

    func retry(_ id: String) {
        guard let index = shelves.firstIndex(where: { $0.sectionID == id }),
            let request = shelves[index].reduce(.retry)
        else { return }
        run([request], failMiddle: false)
    }

    private func run(_ requests: [Shelf.Request], failMiddle: Bool) {
        onChange?()
        let key = UUID()
        jobs[key] = Task { [weak self, policy] in
            await policy.load(requests) { request -> Result<[Coffee], Failure> in
                let brew: Selection
                let delay: Int
                switch request.sectionID {
                case "Espresso": (brew, delay) = (.espresso, 850)
                case "Decaf": (brew, delay) = (.decaf, 400)
                default: (brew, delay) = (.filter, 1400)
                }
                do { try await Task.sleep(for: .milliseconds(delay)) } catch { return .failure(.offline) }
                if failMiddle && brew == .espresso { return .failure(.offline) }
                return .success(Coffee.all.filter { $0.brew == brew })
            } onUpdate: { batch in
                guard let self, !Task.isCancelled else { return }
                for (request, result) in batch {
                    guard let index = self.shelves.firstIndex(where: { $0.sectionID == request.sectionID }) else {
                        continue
                    }
                    switch result {
                    case .success(let coffee): _ = self.shelves[index].reduce(.loaded(request, coffee))
                    case .failure(let failure): _ = self.shelves[index].reduce(.failed(request, failure))
                    }
                }
                self.onChange?()
            }
            self?.jobs[key] = nil
        }
    }
}
