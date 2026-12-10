# The Crafted People · internal story notes

Campaign spoilers. Starting point on 9 December 2026 was `6a7899bcd3ec` on `codex/stonebridge-first-morning`. The trial already followed the defense of Keldrath and Skarrin's capture. The former verdict was death. The story now uses that same court appearance for the Stillness.

## What is true

An ancient civilization fashioned Dwarfs for arduous work. With each generation the masters grew more dependent and decadent. They disappeared. The workers kept the furnaces going and inherited the works. No single revolt or emancipation is required.

After maturity a Dwarf does not age toward death. Injury, sickness, suffocation and deprivation can kill. They need food, water and rest. Memory has limits. Shaping, gathering and improving things give real pleasure. A well-stocked pantry means possibilities. A Dwarf can also choose to leave the tools on the bench and spend the day with family. Keep leisure, faith, art and feasts valuable in their own right, even in a future stellar age.

## What the player can know

The Eight are real. Their image in the old teachings and the disputed Makers of the work rolls are matters of interpretation. A copied word proves little. Never identify the Makers or explain their departure through a definitive codex entry.

- `worker_lodge100.gd` and `households.gd` connect Sigrid's memory to the Hall of Names, where the dead leave work for others to finish.
- `quest_scene181.gd` gives Borin a reason to miss his forge. `hearth.gd` gives the bread and ale a place at the table. Existing times, recipes, yields and recovery stand.
- `frontier103.gd` adds two optional readings to the Upper Archive. The old furnace roll and court fragment confer no evidence, research or quest credit. The register still names Skarrin as a capable builder.

## The sentence and the reveal

Reserve the Stillness for extraordinary harm to kin. Skarrin opened the gates of Keldrath to invaders. Rivalry, a disputed allowance or declining service could never suffice. The King hears justice, mercy or lament. Each opinion retains its own reputation effect. The casting bears the single word **TRAITOR.** The bridge memorial faces the eye slit. Its slain are Odrik Granitehand, Svala Copperbraid and Kjeld Deepmantle. Its wounded are Halda Granitehand, Harek Copperbraid and Thora Deepmantle. Stone binds him permanently, conscious and unable to create.

`invasion131.gd` still requires stage 4 and Eirik present. `thane_lines131.gd` and `thane_scene131.gd` keep beats 0–3 in court. From beat 4, `hall_of_the_still.gd` shows the tablet opposite one seamless casting. Skarrin is the first prisoner here. Only his eyes can move. Two banks of glass vessels and brass pipework flank the stone. Blue carries water and gold carries nourishment. Custodians know inherited procedures. This is the first explicit glimpse of advanced technology. The encounter teaches no recipe or research.

## Rooms

`settlement/kin_halls.gd` draws the family loom, feast and nine hearths. Each bay belongs to one clan. The upper survey room shows the forge and storehouse on a model using their existing completion flags. A customized loft retains its layout. After a recorded verdict, the eastern door in the Hall of Names leads to `room:still`. Inspect the casting for a closer view or read the names at the plinth. The visit uses ordinary room and return positions. It cannot start another court scene.

An in-progress trial uses its saved beat and testimony. Skip stops at unanswered testimony. Stage 5 still requires a separate investiture. Completed saves keep their original chronicle and cannot replay the verdict. Regression cases are `lodge100`, `forge147`, `mountain104` and `invasion131`, with `room_proportions` and `keldrath77` covering room access and the register.

## Leave open

The Makers' identities and fate may remain unknown forever. Leave physiology, ages of maturity, the link between faith and origins, and the Perpetual Engine's inventor, power, manufacture and first purpose undecided. The chamber and engine names are working names. Later archaeology can offer a clue about materials. First ask playtesters what they think the two channels do and whether the sentence felt just.
