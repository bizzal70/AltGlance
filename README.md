# AltGlance

All your characters at a glance: level, gold, where they are, rested experience, professions and bag space. An addon for World of Warcraft: Forever (client 1.60.x).

Formerly called AltBoard. It was renamed in 0.2.0 because another Forever addon, Allemano AltBoard, already uses that name and folder on CurseForge. `/alts` still opens it.

## What it does

AltGlance keeps a line on every character on your account and shows them all in one window, from whichever character you are playing:

| Column | |
|---|---|
| Faction | Their faction's crest (Horde or Alliance). The row is faintly tinted red for the Horde, blue for the Alliance |
| Character | Their name, in their class color |
| Realm | What kind of realm they are on: RP PvP, PvP, RP or Normal, in its own color (read from the realm's name; blank if the name does not say) |
| Level | |
| Gold | With a total across all characters at the bottom, and each faction's own total (gold cannot cross between them) |
| Last seen in | The zone they were in |
| Rested | Rested experience, as a share of a level |
| Professions | With skill levels |
| Bank alt | A tick box: tick the character whose name the mailbox fills in (one per realm and faction), untick to clear |
| Bags free | Free slots out of total |
| Last played | How long since you last played them |

On a small screen (a handheld's, say), **Fewer columns** turns itself on the first time the list wouldn't fit (switch it in Options or with `/alts compact`): the list leaves out **Realm**, **Bank alt**, **Last seen in** and **Bags free**, and keeps the rest (choose your bank alt with the **Bank alt** row in Options then).

Click a column heading to sort by it; click again to reverse. Sorting by **Faction** puts all your Alliance characters together and all your Horde ones together, highest level first within each. Hover a row for more detail.

More pages open from the **Reputation** and **Cooldowns** buttons at the top of the list (or `/alts rep` and `/alts cd`): see [Reputation](#reputation) and [Cooldowns](#cooldowns). With SwiftQuest there is a third, [Class quests](#class-quests).

## Using it

Click the AltGlance button on the minimap, or type `/alts` (or `/altglance`).

New here? **How to use**, at the top of the list (or `/alts how`), is one short page with the few things to know. It shows by itself the first time a new player opens the list.

A character appears in the list once you have logged in to them with AltGlance enabled, and their line is brought up to date each time you play them. Characters you have not played since installing it are not listed yet (while only one is known, the list says so).

Every AltGlance window can be dragged by its title bar (the Send materials panel by any empty part), and opens where you left it next time. It is also shrunk to fit a small screen. **Put the AltGlance windows back in the middle**, in Options, undoes it.

AltGlance is also listed in **Esc > Options > AddOns**, and in **Esc > Options > Keybindings > AddOns** you can set a key to open the list and one to open the profession planner.

| Command | What it does |
|---|---|
| `/alts` | Open the list |
| `/alts find <item>` | Which of your characters on this realm and faction has an item, in bags, bank or mail: `/alts find linen` |
| `/alts rep` | The Reputation page: every faction your characters have met, the best standing, everyone's on hover |
| `/alts cd` | The Cooldowns page: transmutes, Mooncloth, the Salt Shaker and dungeon or raid lockouts on all your characters |
| `/alts quests` | The Class quests page: which of your characters can start one now (with SwiftQuest) |
| `/alts cd chat` | The login line saying which cooldowns are ready, on or off (also in Options) |
| `/alts cd list` | The same cooldowns and lockouts, printed in chat |
| `/alts uses <material>` | Every recipe your characters here know that uses it (without a name: the last material you pointed at) |
| `/alts prof` | The profession planner (also the **Professions** button in the list, or right-click the minimap button) |
| `/alts options` | The Options window (also the **Options** button in the list) |
| `/alts tooltip` | Item tooltips showing each character's count, on or off |
| `/alts compact` | Fewer columns in the list, for small screens, on or off (also in Options) |
| `/alts bank <name>` | Your bank alt, whose name the mailbox fills in (`/alts bank off` to clear) |
| `/alts forget <name>` | Remove a character you no longer have |
| `/alts button` | Show or hide the minimap button |
| `/alts debug` | The version and a few key facts, to paste into a bug report |

A character you delete leaves the list by itself the next time you log in on that realm and faction (AltGlance compares the list with the characters the game says you have). You can also remove one with the small **x** at the end of their row; it takes two presses.

## Items in the mail

What one of your characters mails another counts as "in the mail" on the one it went to, until they collect it: item tooltips show it ("7 (bags 3, in the mail 4)"), and so does `/alts find`. Opening the mailbox on a character reads everything waiting there, and taking items out updates it.

## Fully rested

A character away long enough fills up their rested experience (one and a half levels' worth: about 10 days logged out at an inn or in a city, four times as long elsewhere) and gains no more until played. AltGlance says in chat when one of your other characters gets there ("Fully rested: Bob (level 23)"), shows **full** in the Rested column, and each character's tooltip says when they'll be fully rested. Turn the notice off in the Options window.

## Reputation

The **Reputation** page lists every faction any of your characters has met, under the game's own headings (factions nobody has met aren't shown). Each row shows the best standing among your characters, with a small bar in the game's standing color (how far through that standing they are) and who it is. Hover a row, or land the controller's cursor on it, to see every character's standing with that faction, best first ("Honored 3200 / 12000").

The button at the top switches between **All characters** (the best of them) and **This character** (only the one you're playing, with their progress).

Standings are read a few seconds after logging in and whenever they change. Headers you've folded in the game's reputation window are opened for a moment to read what's under them, then folded again (not while that window is open, and never in a fight). A character's standings appear once you've logged in to them with AltGlance 0.25.0 or later.

## Class quests

With [SwiftQuest](https://www.curseforge.com/wow/addons/swiftquest) 0.15.1 or newer, the Class quests page shows for each character the class quests they can start now, the spell a quest teaches, and the level when more open up. Whoever can learn a spell comes first. Land on a quest (or point at it) to see who gives it. On the character you're playing, press a quest and SwiftQuest opens to show the way.

A character is added once you've logged in to them, and brought up to date each time you play them. Quests you hid in SwiftQuest with **Not for me** stay out. Without SwiftQuest the page isn't there.

## Cooldowns

The **Cooldowns** page shows, for each of your characters, what can only be done once every day or few, and when it can be done again:

- **Profession cooldowns:** alchemy transmutes, tailoring's Mooncloth and leatherworking's Salt Shaker. Ready ones come first, in green; the rest count down in plain words ("in 1 day 4 hours"). Transmutes that come ready together are one **Transmute** line.
- **Dungeon and raid lockouts:** "The Deadmines: locked, resets in 2 days" (a raid says how many bosses are done).

A character with nothing to track isn't listed. Times are saved as the clock time they're ready, so you can see another character's from whichever you're playing. A character's cooldowns are read at login, after crafting, when a profession window opens, and a moment after a cooldown changes (never in a fight); their lockouts at login and whenever the game updates them.

At login, one chat line says what's ready ("AltGlance: Transmute is ready on Alyssa."). Switch it off with **Say at login which profession cooldowns are ready** in Options, or `/alts cd chat`. A character with a cooldown ready also says "(cooldown ready)" after their professions in the list, and their tooltip lists them all.

The cooldowns tracked, and how long they are, come from World of Warcraft: Forever's own pages on Wowhead (Forever's cooldowns differ from other versions of the game: Transmute: Arcanite is a little under 2 days, the elemental transmutes 23 hours, Iron to Gold and Mithril to Truesilver 1 hour, Mooncloth a little under 4 days, the Salt Shaker a little under 3 days). Any other recipe with a cooldown of 10 minutes or more is learned when its profession window is opened.

## On your characters

Hover over any item, in your bags, at a vendor, in a link in chat, anywhere, and its tooltip shows how many each of your characters has:

| On your characters: | |
|---|---|
| Mirabel | 26 |
| Tolan | 14 (bags 2, bank 12) |
| Total | 40 |

Each character is shown with their faction's crest, in their class color, most first. To search instead, type `/alts find` and part of the item's name.

- **Bags** are counted whenever they change while you play a character.
- **The bank** can only be read while it is open, so each character's bank is counted the first time they open it with AltGlance 0.5.0 or later, and kept up to date each time after.
- **Mail** sent to a character and not collected yet counts as theirs ("in the mail 4"). Items you are wearing are not counted.
- Tooltips and `/alts find` list your characters on this realm and faction, since nothing crosses realms or factions in Forever; what your others hold is one gray line ("+12 on your other realms or the other faction").

## What a material is for

A crafting material's tooltip also lists the recipes that use it, for every character on this realm and faction, by profession and who knows them:

| Your recipes that use this: | |
|---|---|
| Blacksmithing | You, Tolan |
| Runed Copper Belt, Runed Copper Bracers, Thick War Axe, Copper Claymore | |

The first four of each are shown, best items first. Hold Shift, or type `/alts uses`, for all of them. A character's recipes are known once they have opened that profession with AltGlance on. Turn it off in Options.

## Profession planner

On each character, press **Record my professions** at the top of the planner (or open a profession window yourself once: Tailoring, Enchanting, Alchemy...), and AltGlance records the recipes they know. Once everything is recorded the button reads **Update my ...**: press it to read the profession shown again, for recipes learned since. Each press opens one profession window, reads it and closes it, since the game shows recipes only there. Then type `/alts prof`, or press **Professions** in the list:

- Step through your characters' professions with **<** and **>**; the button beside them, named after the character you are playing, goes back to theirs. The list shows every recipe they know: **green** when they can make it now with what they hold, **yellow \*** when they can with materials from your other characters, with how many.
- Choose a recipe to see each material it takes, how many the crafter has, and which of your characters holds the rest. Characters on the other faction are marked, as mail cannot cross factions. Anything still to buy or gather is listed underneath. Hover over a material for its tooltip.
- Choose how many to make (**Most** sets as many as your characters' materials allow), then **Craft** to make them (on the crafter, with their profession window open; if it is closed the button opens it), or **Add to plan** to gather the materials first.
- Log in to a character holding planned materials and open a mailbox: the Send materials panel is set to send to the crafter, and **Planned for crafting** mails what the plan still needs. Materials the crafter already has enough of stay put.

The filter at the top right shows all recipes, those you can make now, or those you can make with your alts' help. Counts come from each character's bags, and their bank as of their last visit to it.

## Send materials to an alt

Open any mailbox and a **Send materials** panel appears beside it:

1. **To:** step through your other characters on the same realm and faction with **<** and **>** (mail cannot cross factions). It starts on your bank alt, or whoever you sent to last.
2. **What:** turn each kind on or off: **Planned for crafting** (the profession planner's plan, sent to its crafter), **Ore & stone**, **Herbs**, **Leather**, **Cloth**, **Gems**, **Recipes & patterns** (not soulbound), **Fishing catch** (raw fish, other catches and clams), **Other trade goods** (every other crafting material), and **Gear to disenchant** (green, blue and purple weapons and armor that are not soulbound yet). The last five are off until you turn them on. One line above the rows says what's on ("All 10 kinds", "8 of 10 (not Gems, Fishing catch)"): tap it to fold the rows away (**Done**) and the panel is half as tall; tap it again (**Change**) to show them. It remembers which.
3. **Send** (on the mailbox's Send Mail page): everything chosen is mailed, 12 stacks a mail (the game's limit), one mail after another until all of it is on its way. Chat says what went. You pay the usual postage.

Materials a quest in your log asks you to collect stay in your bags too: enough stacks to cover the quest are kept, and the panel says which ("Kept for quests: Linen Cloth 10"). When you press Send, chat says it too, with why ("Kept 10 Linen Cloth in your bags: a quest in your log asks for 6."), and says so if it could not read a quest's goal. Soulbound items, food and everything else stay in your bags. You can also put any items on the Send Mail page yourself and press the panel's Send: that mail goes to your bank alt as it is (not one with money or C.O.D. on it, which is for the mailbox's own Send). Every button is big enough to tap, and works with a gamepad. Mail only ever goes to a character's **full name** (first and last, as Mirelle Stonefield): first names are not unique in Forever. A character is offered once AltGlance knows their full name, which it learns the next time you log in to them, and right before each mail it checks again that it is one of yours on the same realm and faction.

### Your bank alt

Tick their box in the list's **Bank alt** column, press the **Bank alt** row in Options (each press moves on to the next of your characters on this realm and faction, then none; it works with **Fewer columns** on, which hides the column), press **Make this my bank alt** on the mailbox panel, or type `/alts bank <name>`, and that character's name is filled in on the mailbox's **Send Mail** page whenever its To box is empty, so you never have to type it. It is filled in again after each mail you send. One bank alt per realm and faction; `/alts bank off` clears it. A name you have typed yourself is never replaced. In gamepad mode the game does not allow an addon to type into that box, so there the name is not filled in: use Send on the Send materials panel, which mails straight to your bank alt.

## Good to know

- **Rested experience is estimated** for characters you are not playing. AltGlance knows how much they had when you logged out and whether they were in an inn or city, and works out how much has built up since. Estimates are marked with `~`.
- **Nothing is sent anywhere.** The list is saved on your own computer with the game's other saved settings.
- The **Bags free** column counts the bags a character carries, not their bank.
- **Found a bug?** Type `/alts debug` and paste what it prints into a report at [github.com/bizzal70/AltGlance/issues](https://github.com/bizzal70/AltGlance/issues).

## Controller

With a game controller, the game's own cursor goes into AltGlance's windows (the list, Options, the profession planner, the Reputation and Cooldowns pages, and the craft plan card once you open it with `/alts plan`): the **D-pad** moves it and **A** presses what it is on. A character's details, a column's full name or an item's holders show as the cursor reaches them, as they would under the mouse. In the list and on the Reputation and Cooldowns pages, moving past the last row shown scrolls on to the next (headings are skipped); in the planner, a recipe is picked as the cursor reaches it. This page uses the Xbox names: on a PlayStation controller A is Cross, B is Circle, X is Square and Y is Triangle, and on a Nintendo one A and B, and X and Y, are the other way around.

| Button | List | Profession planner | Options | Reputation / Cooldowns |
|---|---|---|---|---|
| **D-pad** | Move the cursor | Move the cursor | Move the cursor | Move the cursor (X shows a row's details) |
| **A** | Sort by a heading, tick Bank alt, remove (press twice) | Press the button you're on | Change the row | Press a tab or All characters / This character |
| **B** | Close | Close | Close | Close |
| **Y** | | Craft (or Record) | | |
| **Left shoulder** | | Add to plan | | Page before |
| **Right shoulder** | | Craft (or Record) | Change the row | Next page |

**Y** presses the button that shows a Y picture: Craft (or Record) in the planner, and Send on the mailbox's Send materials panel. Y is only borrowed while such a button is on screen, and is left alone while another addon's window uses it. If the game's controller menus are off, the D-pad does the old jobs instead: it scrolls the list, picks a recipe (left and right change the profession), picks a row in Options, and on the Reputation and Cooldowns pages picks a row (left and right switch All characters / This character).

**X** is never used. While the loot window is open, and when a fight starts, every button AltGlance borrowed is handed straight back; they are borrowed again once the loot window closes or the fight is over. While a window is open, B closes it; once it is closed, B goes back to whatever you have it set to. (In combat the game does not let addons change a button, so B goes back to normal when the fight ends.)

With a controller, tooltips keep off the window: beside it where there is room. Where there isn't, the button hints say **X Details**; X shows the tooltip under or over the row you're on, and X again puts it away.

## Other languages

AltGlance works on game clients in any language, with one exception: the **Fishing catch** kind in Send materials recognizes fish by their English names. On other languages, fish the game files as trade goods are sent under **Other trade goods** instead, and any other fish stay in your bags.

## Found a bug?

If something goes wrong, AltGlance notes the Lua error and says so in chat once. Type `/alts errors` to see what it noted, or `/alts errors copy` to open it ready to copy (Ctrl+C), then paste it into a comment on the addon's CurseForge page or an [issue on GitHub](https://github.com/bizzal70/AltGlance/issues). Read it first: it can name items or characters. `/alts errors clear` empties the log.

## More from this author

Other small addons for World of Warcraft: Forever, all free:

- **[Bizzal's Forever Toolkit](https://www.curseforge.com/wow/addons/bizzals-forever-toolkit)** installs all of these at once with the CurseForge app, and shows in one window which you have, what each adds to the others, and when one needs updating.
- **[MailMate Forever](https://www.curseforge.com/wow/addons/mailmate-forever)** gives you a clean mail window: take everything in a press, and send to your own characters in a press.
- **[BagMate](https://www.curseforge.com/wow/addons/bagmate)** gives you a clean bank window and clean bags: move things in a press, put materials in all at once, and see what each of your characters keeps. Gear your SecondOpinion plan wants gets its own group.
- **[GatherLog](https://www.curseforge.com/wow/addons/gatherlog)** remembers ore, herbs, fishing pools, skinning spots, chests and rares across all your characters, and guides you back to the best spots.
- **[MouseTip](https://www.curseforge.com/wow/addons/mousetip)** shows tooltips at your mouse cursor, or in a corner of the screen when you use a controller.
- **[JunkMate](https://www.curseforge.com/wow/addons/junkmate)** sells junk and repairs at vendors, makes room for loot when your bags are full, and tidies your bank.
- **[SwiftQuest](https://www.curseforge.com/wow/addons/swiftquest)** accepts quests and hands them in as soon as you talk to the quest giver, without ever choosing a reward for you, and points out which reward is an upgrade.
- **[SessionRecap](https://www.curseforge.com/wow/addons/sessionrecap)** keeps a running tally of your play session: gold, experience per hour, quests, gathering and loot.
- **[MacroKit](https://www.curseforge.com/wow/addons/macrokit)** adds ready-made macros for your class and spec, for all nine classes, and never overwrites your own.
- **[ZoomPad](https://www.curseforge.com/wow/addons/zoompad)** puts big + and - buttons on screen that zoom the camera, made for handheld touchscreens like the Legion Go and Steam Deck.
- **[GamepadMacros](https://www.curseforge.com/wow/addons/gamepadmacros)** adds ready-made macros for controller players, on a PC or a handheld like the Legion Go or Steam Deck: heal yourself, use a quest item, eat and drink, save and wear gear, leave a group, emotes.
- **[FDR - Flight Data Recorder](https://www.curseforge.com/wow/addons/fdr-flight-data-recorder)** times every flight-master flight and counts your next one down to landing.
- **[AuctionMate](https://www.curseforge.com/wow/addons/auctionmate)** gives you a clean auction house window: what to price things at, shopping lists, and which of your auctions are undercut. With SecondOpinion, its Upgrades tab shows the gear for sale that your AI picked.
- **[TalentMate](https://www.curseforge.com/wow/addons/talentmate)** picks a leveling talent build for your class and the tree you want, from Forever community guides, and says which talent to take with each new point, and why.
- **[SecondOpinion](https://www.curseforge.com/wow/addons/secondopinion)** records your fights, shows what to fix first with the evidence, and writes a report your own AI (Claude, ChatGPT, any chat) can coach you from. Its plan picks your gear: first at the auction house with AuctionMate, and grouped first in your bags with BagMate.
- **[RangeShade](https://www.curseforge.com/wow/addons/rangeshade)** shades action buttons red when your target is out of range, and flashes them when they're ready again.
- **[CooldownMate](https://www.curseforge.com/wow/addons/cooldownmate)** shows only your abilities on cooldown, in one bar you can drag anywhere, with a countdown, and your missing buffs above it. It works with macros and in fights.

## Installing

Install it from [CurseForge](https://www.curseforge.com/wow/addons/altglance) with the CurseForge app, or by hand: copy this folder into `World of Warcraft\_forever_\Interface\AddOns\` as `AltGlance`, restart the game, and enable AltGlance on the character select screen.

## Developing

- `tools\Link-Addon.ps1` links this folder into the game's AddOns folder, so edits are live after `/reload`.
- `python tests/run.py` runs the tests (`pip install lupa` once). They run the addon in real Lua 5.1 against a fake of the game's API.
- `tools\Publish.ps1 -Message "..."` runs the tests and pushes to GitHub. GitHub runs the tests again on every push.

## Releasing

`tools\Publish.ps1 -Message "Release x.y.z" -Tag vx.y.z` publishes and tags. The tag makes GitHub package the addon and attach the zip to a GitHub release.

To also upload to CurseForge and Wago, two things are needed once:

1. Create the project on each site, then add its ID to `AltGlance.toc`:
   `## X-Curse-Project-ID: 123456` and `## X-Wago-ID: abc123`.
2. Create an upload token on each site and add it to this repository's secrets (Settings, Secrets and variables, Actions) as `CF_API_KEY` and `WAGO_API_TOKEN`.

Before each release: raise `## Version:` in `AltGlance.toc` and add the version to `CHANGELOG.md`.

## License

MIT. See `LICENSE`.
