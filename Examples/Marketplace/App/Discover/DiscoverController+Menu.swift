// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import PlateaPaging
import UIKit

extension DiscoverController {
    func updateMenu(policy: SectionLoadingPolicy) {
        func choice(_ label: String, _ option: SectionLoadingPolicy) -> UIAction {
            UIAction(title: label, state: option == policy ? .on : .off) { [weak self] _ in
                self?.reload(policy: option)
            }
        }
        let loading = UIMenu(
            title: "Requests", options: .displayInline,
            children: [
                choice("Parallel", .init(execution: .parallel(maxConcurrent: 3), presentation: policy.presentation)),
                choice("One at a time", .init(execution: .sequential, presentation: policy.presentation)),
            ])
        let showing = UIMenu(
            title: "Display", options: .displayInline,
            children: [
                choice("As ready", .init(execution: policy.execution, presentation: .asReady)),
                choice("All at once", .init(execution: policy.execution, presentation: .together)),
            ])
        let replay = UIAction(title: "Replay loading", image: UIImage(systemName: "arrow.clockwise")) { [weak self] _ in
            self?.reload()
        }
        let fail = UIAction(title: "Fail one shelf", image: UIImage(systemName: "wifi.slash")) { [weak self] _ in
            self?.failEspresso()
        }
        let insert = UIAction(
            title: inserted ? "Remove guest coffee" : "Insert guest coffee",
            image: UIImage(systemName: inserted ? "minus.circle" : "plus.circle")
        ) { [weak self] _ in
            self?.toggleGuest()
        }
        let menu = UIMenu(children: [loading, showing, replay, fail, insert])
        let button = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"), menu: menu)
        button.accessibilityLabel = "Loading options"
        navigationItem.rightBarButtonItems = [button, counter]
    }
}
