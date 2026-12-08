# Running an established hold

| View | Before | After |
| --- | --- | --- |
| Your Homestead beside an owned cottage | [Book](stonebridge-playtest/established-hold/book-before.png) | [Book](stonebridge-playtest/established-hold/book-after.png) |
| Survey hall upper landing | [Archive](stonebridge-playtest/established-hold/archive-before.png) | [Archive](stonebridge-playtest/established-hold/archive-after.png) |

[Identify the room with the location label hidden](stonebridge-playtest/established-hold/archive-unlabelled.png).

Both revisions loaded copies of one isolated developed fortune at 08:00 on the first day. The replay used the same camera positions and 1280 × 720 viewport. The baseline selected a building plan, placed a bed and extended a cottage. The revised book repeated those transactions and opened household freight. Keyboard Enter and Tab reached Build and Furnish. A pointer click selected Renovate and backing out restored focus to its card.

The upper archive has no assigned clerk. An open ruled register, a chair behind the desk, a reading light and a reference shelf identify the visitor station. The replay walked upstairs, approached the register, opened the records and walked back downstairs. Only the exact old fixed municipal furniture arrangement is eligible for the update in an existing fortune.

The five affected cases passed 858 assertions (frontier103, mountain104, architecture, architecture_style and freight162). The interaction replay passed another 16 checks. For a repeat in isolated user data, run tests/hold_review.gd with a capture directory and seed, then repeat with load and tasks on a copy of that save.

HUD recommendation: fade the bottom control reminder after a few idle seconds in quiet interiors and restore it when an interaction becomes available. On the landing the full-width strip draws attention even while the dwarf stands still.
