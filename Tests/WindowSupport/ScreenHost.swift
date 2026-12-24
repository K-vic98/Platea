// Copyright © 2026 Victor Kudelin
// SPDX-License-Identifier: MIT

import UIKit

@MainActor
final class ScreenHost: UIViewController {
    private(set) var appeared = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        appeared = true
    }
}
