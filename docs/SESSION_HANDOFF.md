# Stonebridge · 0.125.4

[Windows 0.125.4](https://github.com/tylerhamilton888/stellar-holds-first-fortune/releases/tag/v0.125.4) is published from `d996e81623a3`. [Source PR](https://github.com/tylerhamilton888/stellar-holds-first-fortune/pull/202) · [Release verification](https://github.com/tylerhamilton888/stellar-holds-first-fortune/actions/runs/45088282778) · [Published hashes](CURRENT_STATUS.md)

Source work for the next build adds save-failure recovery and an editor-authored communal forge. Edit `rooms/communal_forge.tscn` to place fixtures and interaction markers. New fortunes seed furniture from those markers. Existing fortunes retain their saved furniture. Run `forge147` and `firstvisit99` for interaction and save-failure regressions. The optional Windows timing run is in [Testing](TESTING.md).

The walking animation uses eight distance-driven poses for the player’s empty hands and six equipped tool states. The existing costume, beard and hand grips come from each character’s registered upper painting. Check the actual soles in tests/appearance74.gd. The [side-by-side recording](stonebridge-playtest/walk-0.125.4.mp4) shows keyboard travel with the starting pick equipped and stowed. Carrying stone or timber and dedicated story-character drawings have their own animations.

New games still open with Skarrin’s challenge and Ivar’s first job to inspect Borin’s cold hearth. Follow the south door and then the forge marker. See the [playtest guide](PLAYTEST_GUIDE.md) and [backlog](BACKLOG.md).
