# ``PlateaPaging``

Coordinate independent sections and paginated lists with client-owned requests.

## Overview

Choose ``SectionLoadingPolicy`` to select the concurrency limit and presentation timing. Use ``SectionState`` for a block that replaces its entire value. A failed refresh retains the last successful content.

Keep one ``PageState`` value per list. Give concurrently active lists distinct IDs. The caller owns task scheduling, cancellation, network transport, decoding and error messages. This module has no UI or network dependencies.

1. Send an appearance event. Execute the returned request.
2. Feed the original request token back with its result. Stale responses and repeated near-end signals leave the current request intact.
3. Execute every returned follow-up. A page with only edits or no visible products can return a fresh cursor. A repeated cursor stops the chain.
4. Send a retry event after a failure. The operation retains its cursor and receives a new serial number.

A refresh supersedes a pending append and preserves the visible items until success. A cancellation invalidates the response token. Cancel the task separately. If a continuation was cancelled before any cards arrived, `isEmpty` stays false while a cursor remains. Send `.appeared` to resume with a fresh request token. A reset also clears items and cursor history. Reuse the same value after a reset to preserve its serial sequence.

## Topics

### Load a screen

- <doc:LoadingSections>
- ``SectionState``
- ``SectionLoadingPolicy``
- ``SectionLoadingPolicy/Execution``
- ``SectionLoadingPolicy/Presentation``

### Drive a list

- ``PageState``
- ``PageState/Event``
- ``PageState/Request``
- ``PageState/Load``
- ``PageState/Phase``
