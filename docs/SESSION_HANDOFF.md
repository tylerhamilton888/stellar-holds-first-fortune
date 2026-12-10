# Stonebridge · 0.125.4

[The Crafted People](lore/THE_CRAFTED_PEOPLE.md) covers the trial and save gates. Check the clerk’s desk and miniature upstairs, three clan hearth bays in the Hall of Names and the small east door after judgment. Run `room_proportions`, `keldrath77` and `invasion131`. Inspect both the TRAITOR. casting and the six-name bridge memorial after a reload. Keep the Makers unresolved.

Borin’s chisels add one stone per load next morning. The west bench pays the player and the east stocks the crew bench. Existing restored forges qualify. See `firstshift` and `tests/record_stonebreaker.gd`.

[Building book and archive comparisons](ESTABLISHED_HOLD.md). The replay selected a plan, placed a bed, extended the named cottage, opened household freight and walked through the archive. Keyboard and mouse Back restored card focus. In quiet interiors, fade the bottom control reminder after a few idle seconds and bring it back on approach to an interaction. Compare the landing with its location label hidden.

Review the player [before and after](stonebridge-playtest/player-contact.mp4). The two takes use the same 24 fps input replay. The `mining`, `forge147` and `frontier103` cases cover contact, loaded reversals, and cancelable arrival poses at the hearth, Borin and the cottage door.

Next-build scene art uses the communal forge’s grip and smith markers, two depth layers for timber crossings, contact shadows in the Old Workings and painted wear along Pinewood’s existing routes. The four firing poses are captured in `forge147`, the near-rail walk in `frontier103`, and both mine and forest entrances in `opening146`.

[Windows 0.125.4](https://github.com/tylerhamilton888/stellar-holds-first-fortune/releases/tag/v0.125.4) is published from `d996e81623a3`. [Source PR](https://github.com/tylerhamilton888/stellar-holds-first-fortune/pull/202) · [Release verification](https://github.com/tylerhamilton888/stellar-holds-first-fortune/actions/runs/45088282778) · [Published hashes](CURRENT_STATUS.md)

Source work for the next build adds save-failure recovery and an editor-authored communal forge. Edit `rooms/communal_forge.tscn` to place fixtures and interaction markers. New fortunes seed furniture from those markers. Existing fortunes retain their saved furniture. Run `forge147` and `firstvisit99` for interaction and save-failure regressions. The optional Windows timing run is in [Testing](TESTING.md).

The next source build also follows the first day from Borin’s cold forge through mining and the first visit home. The journal, forge and Ledger share coal totals. The first firing changes the street frontage. The starter cottage offers an optional bedside lantern through normal placement. Periodic saves copy the current fortune before writing in the background. Run `forge147`, `ledger137`, `mining`, `frontier103`, `firstvisit99`, `opening146` and `freight162` for this route.

The [eight-pose walk](stonebridge-playtest/walk-0.125.4.mp4) covers empty hands and six tools with registered costume, beard and grips. Check soles in `tests/appearance74.gd`. Loads and story characters have separate animation.

New fortunes start with no tracked lead. Finish the welcome for Ivar’s questions, or skip and use J. The forge uses the existing partial coal ledger, the family visit ends at the cottage, and the paid stone job pays at the western bench. The 1280 × 720 walking replay reached all four payoffs, including the skipped-welcome shift, and opened the cottage bed and chest. The west wall supplies ordinary stone on every new mine seed. Opening146, forge147, firstvisit99, lodge100 and ledger137 cover milestones and reloads. [Playtest guide](PLAYTEST_GUIDE.md)
