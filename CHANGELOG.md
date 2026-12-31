# AltGlance

## 0.29.1

- **Fixed: the controller's yellow arrow could float outside the window** when a list was scrolled with the mouse wheel or the scroll bar. The cursor now moves along to the nearest line you can see.

## 0.29.0

- **New: Class quests.** See which of your characters can start a class quest now, which spell it teaches, and at what level more open up. Good for choosing who to play next. It's a button at the top of the list, a tab beside Reputation and Cooldowns, and `/alts quests`.
- It needs SwiftQuest 0.15.1 or newer, which knows the quests. Without it the page stays hidden and nothing else changes. Log in once on each character to add them.
- Land on a quest to see who gives it, in the line under the list. On the character you're playing, press the quest and SwiftQuest opens to show the way.
- With a controller, the left and right shoulder buttons go one page back or on. The line under the window no longer offers A where it does nothing.

## 0.28.2

- **With a controller, the cursor starts where you want to be:** on the character you're playing in the list, on the recipe you looked at last in the profession planner, and on the first line in Cooldowns, Reputation and Options.
- **Easier to find in the game's addon list:** it now sits under one heading with the other addons, Bizzal's Forever Toolkit.

## 0.28.1

- **Profession planner, easier to read on a handheld:** with large text, a material's two lines ran into each other. Each row now makes room for its text.
- The line above the Craft button is no longer cut short, the Green and Yellow lines no longer run under the buttons, and long recipe names get the whole row.
- The planner, Options, Reputation and Cooldowns windows are solid now: the list behind them showed through.
- How to use only mentions Record while a profession of yours still needs it.

## 0.28.0

- **New: How to use.** One short page with pictures: getting your characters into the list, finding who has an item, crafting, sending materials, and cooldowns. New players see it once, the first time they open the list. Everyone can open it with **How to use** at the top of the list, or `/alts how`.
- New file: needs a full restart of the game (not just /reload).

## 0.27.5

- **Your controller's own button names everywhere.** The button hints in the list, Options, the planner and the Reputation and Cooldowns pages still used Xbox names. A PlayStation controller now shows Cross, Circle, Square and Triangle there, and a Nintendo one its own letters.
- Also with the game's controller menus turned off: the names then follow the controller you hold.

## 0.27.4

- **Recipes are no longer noted under the wrong profession.** If you opened one profession right after another, the first one's recipes could be saved as the second one's (Leatherworking recipes under Cooking). Now AltGlance waits until the game shows the right list. Lists already mixed up are taken out once; open that profession again to record it.

## 0.27.3

- **Send materials leaves alone what you keep:** items with JunkMate's padlock are never mailed.
- American spelling throughout.

## 0.27.2

- **Works with Bizzal's Forever Toolkit 0.10.0:** AltGlance tells the Toolkit's new "What should I do next?" list which profession cooldowns are ready.

## 0.27.1

- **Deleted characters go by themselves on small accounts too.** With only one or two other characters, a deleted one used to stay until you removed it by hand. Now it goes the next day you play, once the addon has seen it on your account.
- **Nothing is kept of a deleted character.** They used to be hidden with their record kept; now it is erased.

## 0.27.0

- **With a controller, tooltips no longer cover the window.** With room beside the window, the tooltip sits there. With no room, as on a handheld, the list stays clear and the line of button hints says **X Details**: X shows the tooltip under or over the row you're on, and keeps showing it as you move. X again puts it away. X keeps its usual job when there is nothing to show.
- **The game's "Equipped" tooltip no longer lies on top of the window** unless you hold Shift or asked for details with X.
- **Deleted characters leave the list by themselves.** AltGlance now compares its list with the characters the game says are on your account, on the realm and faction you're playing. A deleted one goes from the list, the gold total, tooltips and mail, and chat says who. Playing them again brings them back with everything.
- A character you deleted and made again under the same name is listed once.
- New file: needs a full restart of the game (not just /reload).
- **With a controller, a line under the window says what each button does right now,** and changes as you move. The pictures match your controller: Cross and Circle on PlayStation, A and B on Xbox, Nintendo's own letters. They only show while the game's controller cursor is on the window.
- The planner's line of controller hints no longer runs off the window.

## 0.26.1

- **B, A, X and Y no longer stop working after you close a window by touching the screen.** Back on the controller, the closed window still held them.

## 0.26.0

- **A material's tooltip shows what it's for.** Point at a crafting material to see the recipes your characters know that use it, by profession and who knows them, best items first. Hold Shift for the whole list, or type `/alts uses`. It can be turned off in Options.

## 0.25.3

- Send materials leaves out gear your SecondOpinion plan wants you to wear, even with "Gear to disenchant" ticked.

## 0.25.2

- "On your characters here" no longer shows on gray items, or on white and green gear. Materials and blue gear and better keep it.
- The craft plan card keeps up as you send and collect, says when things are still in your mail or bank, and names MailMate's Quick send when you use MailMate.
- The bottom hint no longer runs over the gold totals.

## 0.25.1

- The minimap button's tooltip goes away when you press the button, so it no longer covers the window it opens (seen with a controller).

## 0.25.0

- **New Reputation page** (the **Reputation** button at the top of the list, or `/alts rep`): every faction your characters have met, under the game's own headings, with the best standing among them, who has it, and a small bar in the game's standing color. Hover a faction (or land the controller's cursor on it) to see every character's standing with it, best first. The button at the top switches between **All characters** and **This character**. Standings are read as you log in and whenever they change; folded headings in the game's reputation window are read too, and folded again afterwards.
- **New Cooldowns page** (the **Cooldowns** button, or `/alts cd`): for each character, transmutes, Mooncloth and the Salt Shaker, with what's ready first ("Ready" in green) and the rest counting down ("in 1 day 4 hours"), plus the dungeons and raids they're locked to ("The Deadmines: locked, resets in 2 days"). Transmutes that come ready together show as one **Transmute** line. A character with nothing to track isn't listed.
- **Cooldowns are read without crafting first:** at login AltGlance now checks the cooldown recipes each character knows, and the Salt Shaker in their bags, so a ready one shows as Ready straight away. The cooldowns and their lengths come from WoW Forever's own pages on Wowhead (Forever's are different from other versions of the game).
- **One chat line at login** says what's ready ("AltGlance: Transmute is ready on Alyssa."), once a session (it used to repeat every five minutes). Off with the Options row or `/alts cd chat`. `/alts cd list` still prints everything in chat.
- **With a controller:** the D-pad's cursor walks the rows of both pages (headings are skipped, the list scrolls as it goes), the shoulder buttons switch between the two pages, and B closes.
- New files: needs a full restart of the game (not just /reload).

## 0.24.2

- Under the hood: the shared controller cursor (DPad.lua) is now the same in every addon of the suite.
- Under the hood: README refreshed: the Controller section says what Y presses (Craft or Record in the planner, Send on the Send materials panel) and when it's borrowed; "More from this author" list refreshed.
- Under the hood: when something inside the addon goes wrong, the error log keeps every answer the code was giving back (a function returning a gap, like 1, nil, 3, lost the 3).

## 0.24.1

- **Taking mail is smoother:** the game sends a burst of mailbox updates for each mail you open or take from, and AltGlance read the whole mailbox for every one of them. It now reads it once, just after the last update.
- **Removing a character says how to undo it:** chat now says "Removed <name> from the list. To bring them back, log in to them once." (from the x in the list and from `/alts forget`).

## 0.24.0

- **The controller's cursor goes into every AltGlance window:** the list, Options, the profession planner, and the craft plan card when you open it with `/alts plan`. The D-pad moves it and A presses, so the column headings (sort), the Bank alt boxes, the remove x and the buttons at the top can all be reached now. A character's details pop up as the cursor reaches their row, as they would under the mouse.
- **The list scrolls as you go:** moving the cursor past the last row shown brings the next one into sight.
- **The planner:** a recipe is picked as the cursor reaches it; the shoulder buttons still add to the plan and craft, and Y still crafts.
- **Choose your bank alt in Options:** a new **Bank alt** row shows who it is; each press moves on to the next of your characters on this realm and faction, then none. It matches the list's Bank alt boxes, and works with Fewer columns on (which hides that column, so a handheld player couldn't choose one before).
- **Plainer words:** the list's footer says "Horde on this realm: 6 characters, 123g" (it said "Horde here 6: 123g"), and "Click a heading to sort." only shows for the mouse; with a controller it says what A and B do.
- **The remove x shows it's waiting:** after the first press it turns red and its tooltip says "Press again to remove", for six seconds.

## 0.23.5

- **Its page in the game's Options > AddOns is back:** the game refused to place the page's button (an error at every login), so the page wasn't listed. Fixed.

## 0.23.4

- **The controller cursor does less in the background:** it only looks the window over while a controller is in use, and once a second (not four times) while it stays on one button.

## 0.23.3

- **No more "Interface action failed" when you loot during a fight.** AltGlance used to try to hand back the controller buttons as the loot window opened mid-fight, which the game refuses. They were already handed back when the fight started.
- **Depositing or sorting at the bank is smoother.** The bank sends one update per slot, and AltGlance recounted everything for each one. It now counts once, after the last of them.
- **Errors from other addons cost less.** AltGlance only looks closely at an error when it could be its own.

## 0.23.2

- **The button on the game's Settings page closes that window cleanly.** It now presses the Settings window's own Close button, as you would, instead of closing it from the addon. Closing it from an addon could leave the controller stuck afterwards.

## 0.23.1

- **The controller's Y:** a grayed-out button no longer takes the Y (pressing it did nothing, and the game took the press for its own), and the game's yellow pointer is put away if it stays on screen after a window closes (it held the stick and D-pad until the screen was tapped).

## 0.23.0

- **Y presses the main button,** with a controller: Craft in the profession planner (or Record when there's nothing to craft), and Send on the mail panel. That button shows a Y.

## 0.22.0

- **Craft plan reminders:** plan a craft on the character who'll make it (with AuctionMate, press "Plan this craft here" beside the profession window; or Add to plan in /alts prof), then log in to your other characters: on any that holds something the crafter still needs (same realm and faction), a card says exactly what to send ("Craft plan for Mirelle Stonefield. Making: Spiced Wolf Meat x5. Send from you: Stringy Wolf Meat 3, Mild Spices 2"), what your other characters hold, and what nobody has yet, with a button to put that on AuctionMate's shopping list. At any mailbox, Send materials already sends it. On the crafter, the card says what's still on its way and from whom, then "You have everything" with Clear plan. `/alts plan` shows it any time; drag it where you like.
- New file: needs a full restart of the game (not just /reload).

## 0.21.2

- Tells AuctionMate's crafting panel which of your characters (on this realm and faction only) hold a recipe's reagents, so it can say who can make it.

## 0.21.1

- **All on / All off** on the Send materials panel, beside "WHAT TO SEND": turns every kind on or off in one tap, instead of one row at a time.

## 0.21.0

- **Send materials panel half as tall:** the ten on/off rows under "What to send" fold into one line that says what's on ("All 10 kinds", "8 of 10 (not Gems, Fishing catch)"). Tap it to fold them away (Done) or show them again (Change); it remembers which. They start shown, so fold them once you've made your choices. Folded, the panel leaves plenty of room on a handheld's screen for who it goes to, what's kept and why, and Send.

## 0.20.3

- **Send materials panel stays on screen:** when the panel grows (a long kept note), it is fitted to the screen again, and on a short screen like a handheld's it moves up instead of running off the bottom.

## 0.20.2

- **Send materials panel fits its note:** when the list of what's kept for quests and your professions wraps to several lines, the Send button and the panel's bottom edge now move down to make room, instead of the note running under the button and out of the panel.

## 0.20.1

- **Every failure goes in the error log:** when a part of AltGlance runs into trouble and carries on (the ones it used to catch quietly), that's now noted in the error log too, with which part it was, as well as Lua errors. `/alts errors` shows them; with your saved data shared, they can be read from either device.

## 0.20.0

- **Send materials keeps what you craft with:** materials this character's own professions use stay in your bags instead of going to your bank alt, and the panel says so ("Kept for your Blacksmithing: Copper Bar x16"). With JunkMate 0.44.0 installed, AltGlance uses JunkMate's answer (it also knows what levels a profession and recipes still to learn); without it, the recipes AltGlance has recorded for this character.
- **Easier to read on a handheld:** column headings switch to short names when the full ones don't fit ("Side", "Bank", "Bags", "Played"); hover any heading for its full name. Quest and crafting notes read "Crisp Spider Meat x5", so the count never wraps onto a line of its own.

## 0.19.0

- **Found a bug? Copy it:** when AltGlance hits a Lua error it now notes it (the last 25, repeats counted rather than repeated) and says so in chat once. `/alts errors` lists them, `/alts errors copy` opens them ready to copy into a comment on CurseForge or an issue on GitHub, and `/alts errors clear` empties the log. The game's own error handling is unchanged.

## 0.18.0

A check-up of how AltGlance works with JunkMate and AuctionMate.

- **This realm and faction first:** item tooltips and `/alts find` list your characters on this realm and faction (they're the ones who can mail it); what characters elsewhere hold is one gray line, "+12 on your other realms or the other faction", instead of being added into the total. The list's faction totals are this realm's ("Alliance here 3: 12g").
- **Forgetting is complete:** `/alts forget` also drops that character's recipes, bank-alt choice and plan, and JunkMate 0.40.0 forgets them too, so it stops suggesting mail to a character you've deleted. Played again, they come back as usual.
- **Bank alt tick box keeps the rules:** ticking the character you're playing, or one on another realm or faction, now says why it can't be the bank alt instead of ticking a box that does nothing (the same as `/alts bank`).
- **The planner says why materials can't be sent:** "+8 on other realms", "+8 on the other faction" or "+8 waiting on the crafter's full name", instead of calling all of them the other faction.
- **Fits a handheld by itself:** the first time the list is wider than your screen, Fewer columns turns on (and says so); your own choice in Options or `/alts compact` is kept from then on.
- **Lighter while crafting:** recipes are read when the profession window opens and at most every 5 seconds while you craft a batch, not after every craft.
- Professions now record their skill line, so JunkMate tells gathering professions apart in any language.
- The README now covers mail counts and `/alts cd`; `/alts find` help mentions mail.

## 0.17.3

- On a French game client, items a quest asks for ("Tissu de lin : 4/6") are now recognized and kept in your bags when you send materials; the space French puts before the colon used to get in the way.

## 0.17.2

- Controller button hints (in the planner, its record prompt, and the Options window) show only once you use a controller, not just because the game's gamepad mode is on; mouse players don't see them.

## 0.17.1

- The profession planner now counts items in the mail too, as 0.17.0 said: materials mailed to your crafter count as theirs before they collect them.

## 0.17.0

- **New: items in the mail still count.** What one of your characters mails another (with the game's Send button or AltGlance's Send materials) counts as "in the mail" on the one it went to until they collect it, in item tooltips ("7 (bags 3, in the mail 4)") and in `/alts find`. So the planner and your totals no longer lose things on their way to your bank alt.
- Opening the mailbox on a character reads everything waiting there (from anyone), and taking items out updates it.

## 0.16.0

- **New: the "fully rested" notice.** A character away long enough fills up their rested experience (one and a half levels' worth, about 10 days at an inn or in a city, four times that outdoors) and gains no more until played. AltGlance says in chat when one of your other characters gets there, once each ("Fully rested: Bob (level 23)"), at login and every few minutes while you play.
- The list's Rested column says **full** for them, and every character's tooltip says when they'll be fully rested (and that it's faster at an inn or in a city, when they logged out elsewhere).
- Turn the notice off in the Options window. Characters at the highest level are left out.

## 0.15.0

- **New: profession cooldowns across your characters.** Transmutes, Mooncloth and other crafts you can only make once every day or few: AltGlance notes when each character's will be ready again, whether you craft one or just open the profession window.
- At login, chat says which have come ready ("Ready to craft: Transmute: Arcanite on Alyssa"), once each; it checks again every few minutes while you play. Turn this off in the Options window.
- In the list, a character with a cooldown ready says so in green after their professions, and their tooltip lists every cooldown with how long is left.
- `/alts cd` lists them all, soonest first.

## 0.14.0

- **Controller buttons never clash with the loot window any more.** While the loot window is open, AltGlance hands back every controller button it borrowed (so A, X and B do their usual looting jobs), and borrows them again once it closes. AltGlance also stopped using A, X and Y altogether: in the profession planner the **left shoulder** adds to the plan and the **right shoulder** crafts (or records); in Options the **right shoulder** changes the chosen row. The D-pad and B work as before.
- **Every window remembers where you put it.** Drag the list, the profession planner, the Options window or the Send materials panel, and it opens there next time. Each is still shrunk to fit a small screen. **Put the AltGlance windows back in the middle** (in Options) puts them all back, and the Send materials panel back beside the mailbox.
- **Fewer columns, for small screens:** a new setting in Options (or `/alts compact`) leaves out the **Realm**, **Bank alt**, **Last seen in** and **Bags free** columns, so the list fits a handheld's screen. Faction, character, level, gold, rested, professions and last played stay.
- **Listed in Esc > Options > AddOns**, with buttons that open AltGlance's Options window and the character list.
- **Key bindings:** in Esc > Options > Keybindings > AddOns you can set a key to open the character list and one to open the profession planner.
- **Kept back for quests, said in chat:** when you press Send at the mailbox, chat says which materials stay in your bags for a quest and why ("Kept 10 Linen Cloth in your bags: a quest in your log asks for 6."). If AltGlance cannot read a quest's goal, it says that too, so if something gets mailed that a quest needed, you can tell why.
- **The "Played" column is now "Last played"**, which is what it shows.
- **With only one character known**, the list says: "Log in on your other characters once and they'll appear here."
- **A welcome line** the first time AltGlance is installed (players who already had it don't see it).
- **`/alts debug`** prints the version and a few key facts to paste into a bug report; the `/alts help` list ends with where to report bugs: github.com/bizzal70/AltGlance/issues.

## 0.13.0

- **Realm type column:** the list shows what kind of realm each character is on (**RP PvP**, **PvP**, **RP** or **Normal**), each in its own color, read from the realm's name. Click the heading to sort by it; hover the row for the realm's full name. Blank when the realm's name does not say.

## 0.12.3

- **A character with nothing recorded gets a big Record button** in the middle of the profession planner ("Tamsin Stonefield has no recipes recorded yet."), instead of someone else's recipes. Each press records one profession; once one is recorded the planner shows it. **Look at my other characters** puts it aside until the planner is next opened. With a controller, Y presses it.

## 0.12.2

- **The profession planner always opens on the character you are playing**, on the profession and recipe you were last looking at for them (remembered for each character, between sessions). Browsing another character's professions no longer makes it reopen on theirs. A character with no recipes recorded yet still opens on whatever you looked at last.

## 0.12.1

- **Shorter profession names in the list** ("Herb 34, Skin 75, FA 23"), so every profession fits; hover over a character for them in full.
- **Lighter on the game:** a change of money, experience, zone, professions or bags now reads only that, not the whole character, and links remembered for items no character holds any more are dropped once per session, so the saved data stops growing.

## 0.12.0

- **Options window:** the new **Options** button in the list (or `/alts options`) gathers AltGlance's settings: the minimap button, the item tooltip counts, how old bank counts are shown, and a button that puts every AltGlance window back in the middle of the screen (if one was dragged off a small screen). It also says who your bank alt is here. With a controller, the D-pad picks a row, A changes it and B closes.
- **Bank counts say how old they are:** the bank can only be read while it is open, so a count from a visit more than a day ago now says so in tooltips: "14 (bags 2, bank 12, 5 days ago)". It can be turned off in Options.
- **Right-click the minimap button** to open the profession planner (left-click still opens the list).

## 0.11.3

- **The profession planner remembers where you were:** it reopens on the character, profession and recipe you were last looking at, scrolled where you left it, even after logging out or switching characters. The button with your character's name still takes you to your own professions. (It still opens on All recipes.)

## 0.11.2

- The profession planner always opens on **All recipes**. The filter button still narrows the list while it is open.

## 0.11.1

- **The scroll bar's handle can be dragged**, and the mouse wheel scrolls over the bar too, not only over the list.
- **Controller in the planner:** while it is open, D-pad up and down pick a recipe (the list scrolls along), left and right change character and profession, **X** adds to the plan, **Y** crafts, **B** closes. A line at the bottom says so when you play with a controller. With only the list open, the D-pad scrolls it.
- **Borrowed controller buttons are handed back the moment a fight starts**, so your D-pad and face buttons always do their usual jobs in combat, even with an AltGlance window open. They are borrowed again once the fight is over.

## 0.11.0

- **Fits any screen and text size.** The list, the profession planner and the Send materials panel now keep their layout whatever text size you play with: with bigger text the whole window is drawn bigger, so text never runs into its neighbors, and a window that would not fit your screen (a handheld's, say) is shrunk to fit.
- **Scroll bars** on the character list and the planner's recipe list, with up and down buttons you can press with a controller's cursor; click above or below the bar's handle to jump a page. Only shown when the list is longer than the window.
- **Send materials says why nobody is offered**, instead of just "No alt to send to yet": your other characters are on the other faction or another realm, or AltGlance still needs to learn a name (log in to them once more), or no other character is recorded yet.

## 0.10.4

- **Controller:** the B button now closes the AltGlance list and the profession planner, like the X and Escape. While one is open, B closes it; once it is closed, B does whatever you have it set to again. (The Send materials panel still closes with the mailbox.)

## 0.10.3

- Profession planner: a button beside the **<** and **>** arrows, named after the character you are playing ("Rowan"), goes straight back to their professions after browsing your other characters. It is dimmed while you are already there.

## 0.10.2

- The **Record** button is now always there. Once your professions are recorded it reads **Update my Cooking** (or whichever of your professions is shown): press it to read that profession again, so recipes learned since show up. Its tooltip says when it was last read. On another character's profession it is grayed and says who to log in to.

## 0.10.1

- **Record** now records one profession per press, and then shows the next one ("Record my First Aid"). The game lets an addon open a profession window only straight after a click, so opening the second one by itself was blocked ("Interface action failed because of an AddOn").

## 0.10.0

- **Record my professions:** a button at the top of the profession planner, shown while the character you are playing has a profession with recipes that is not recorded yet. Press it and AltGlance opens each of those profession windows in turn, records the recipes and closes it again: no need to open them yourself. Gathering professions without recipes (Herbalism, Skinning, Fishing) are skipped, and one found to have nothing to record is not offered again. If the game will not open a window for an addon, AltGlance says so, and opening it once yourself still works.

## 0.9.2

- **Fix, take two:** whether two characters are on the same realm now goes by the realm's server number, which every character carries, not by the realm's name. On the affected character the game gave a different name, or none, so 0.9.1 was not enough. The bank alt is found the same way. 0.9.1 also saved the character's last name as its realm on that character (Forever gives the last name where the game normally gives the realm); that is no longer read, and is cleared.

## 0.9.1

- **Fix: Send materials said "No alt to send to yet" on some characters.** Forever's game sometimes gives an empty realm name, so that character looked as if it were on a different realm from all your alts, and the bank alt was not found. AltGlance now never saves an empty realm name, tries the game's other ways of reading it, and otherwise works out the realm from your other characters on the same realm server. The profession planner's "who can mail it" uses the same fix.

## 0.9.0

- **Send materials keeps what your quests need.** Cloth, ore, herbs and other materials a quest in your log asks you to collect ("Linen Cloth: 4/6") now stay in your bags instead of being mailed to your bank alt. Enough stacks are kept to cover what the quest wants, and the rest still go. The panel says what it kept ("Kept for quests: Linen Cloth 10"). Once the quest is handed in, they are sent as usual.

## 0.8.2

- Profession planner tidied up: **Craft** and **Add to plan** are now two large buttons along the bottom (Craft no longer overlaps Most), with the reason Craft can't be pressed shown just above it. Each material's line reads "Elowen has 2 - Alts: Rowan 8, Mirelle 8 +7 on the other faction": the characters who can mail it come first, the other faction is summed up. The window is a little taller, showing more recipes and materials.

## 0.8.1

- **Craft** in the profession planner: makes the chosen recipe, the number set under Make (as many as the materials in your bags allow). It works on the character who knows the recipe; if their profession window is closed, the button opens it, then press Craft. Open each profession window once after updating so AltGlance learns how to craft each recipe.

## 0.8.0

- **Profession planner** (`/alts prof`, or the new **Professions** button in the list). Open a profession window once on each character and AltGlance records their recipes. Then, for any of your characters' professions:
  - every recipe they know, green when they can make it now with what they hold, yellow with a * when they can with materials from your other characters, and how many;
  - for the chosen recipe: each material, how many it takes, how many the crafter has, which of your characters holds the rest (a character on the other faction is marked, as mail cannot cross factions), and what is still to buy or gather;
  - Make: choose how many, or Most for as many as your characters' materials allow.
- **Add to plan**, then **Planned for crafting** on the Send materials panel: at the mailbox on your other characters, the materials the plan needs are sent to the crafter (the panel switches to them and says so). Materials the crafter already has enough of stay put. **Clear plan** in the planner empties it.

## 0.7.2

- Fixed: the first time a mailbox was opened, the Send materials panel could appear at the far side of the screen instead of beside it. Blizzard puts the mail window in place a moment after it opens; the panel now follows its edge.

## 0.7.1

- **Other trade goods** on the Send materials panel (off until you turn it on): every crafting material no other kind covers, such as parts, elemental reagents, meat and spices for cooking, and enchanting materials. Gems, fish and the rest stay with their own kinds.
- **Your own mail to the bank alt:** put items on the Send Mail page yourself, then press Send on the panel, and that mail goes to your bank alt as it is (then any materials follow). Handy in gamepad mode, where the bank alt's name is not filled in. A mail with money or C.O.D. on it is left for the mailbox's own Send button.

## 0.7.0

- **Fishing catch** on the Send materials panel (off until you turn it on): raw fish, the other catches such as Oily Blackmouth, Firefin Snapper, Stonescale Eel and Deviate Fish, and clams and clam meat. Meat from hunting stays behind.

## 0.6.9

- More gamepad-mode fixes at the mailbox: AltGlance no longer hooks into Blizzard's Send Mail page or ties its panel to the mail window (both could make the game block the mailbox's gamepad steps, also when closing it). The Send materials panel now has a close (x) button and always hides when the mailbox closes.

## 0.6.8

- Fixed: in gamepad mode, "Interface action failed because of an AddOn" and "AltGlance has been blocked" at the mailbox. The cause was AltGlance typing the bank alt's name into the Send Mail To box, which the game does not allow in gamepad mode. There it no longer fills the box; the Send materials panel's Send still mails straight to your bank alt. With mouse and keyboard the name is filled in as before.

## 0.6.7

- Fixed: in gamepad mode the mailbox could bring up "Interface action failed because of an AddOn" and "AltGlance has been blocked from an action only available to the Blizzard UI", even without pressing Send. The Send materials panel was part of the mail window, so Blizzard's gamepad navigation of that window ran into it; it is now a window of its own beside the mailbox.

## 0.6.6

- Fixed: pressing Send on the Send materials panel brought up "AltGlance has been blocked from an action only available to the Blizzard UI" (the mail still went). AltGlance no longer switches the mailbox to the Send Mail page itself; if you are on the Inbox, it asks you to open Send Mail first.

## 0.6.5

- Fixed: Gems on the Send materials panel did not pick up Malachite, Tigerseye or Shadowgem. Forever files gems under trade goods, Other, together with all sorts of reagents, so they are now known by item: the original game's gems and pearls.

## 0.6.4

- Two more kinds on the Send materials panel, both off until you turn them on: **Gems** (Malachite, Tigerseye, Shadowgem and the like) and **Recipes & patterns** (ones not yet soulbound).

## 0.6.3

- A **Bank alt** column in the list: tick a character to make them the bank alt for their realm and faction (the one ticked before is unticked), untick to clear. Works from any character, whenever you change your mind; the mailbox panel and `/alts bank` still work too.

## 0.6.2

- The Send materials panel is tidier and easier to read: wider, so full names fit; headings for Send to and What to send; a colored box and On or Off on each kind; a short Make this my bank alt button (it turned green as Your bank alt); and the stacks and mails to send on their own line above a larger Send button, no longer hidden behind the last row.

## 0.6.1

- **Full names.** Forever characters have a first and a last name, and first names are not unique, so AltGlance now records each character's full name (as Mirelle Stonefield) and shows it in the list and tooltips. It is learned the next time you log in to each character.
- **Safer mail.** Send materials and the bank alt now use full names only: a character appears on the panel once their full name is known. Right before each mail goes, AltGlance checks again that it is one of your characters on the same realm and faction, and sends nothing otherwise.

## 0.6.0

- **Send materials:** opening a mailbox shows a panel beside it that mails your ore and stone, herbs, leather and cloth to another of your characters on the same realm and faction, 12 stacks a mail, one after another until all are sent. Pick who with the < and > buttons, turn each kind on or off, then press Send. Soulbound items, food and everything else stay in your bags. Made to be easy with a gamepad or touchscreen.
- **Gear to disenchant:** a fifth kind on that panel, off until you turn it on: green, blue and purple weapons and armor that are not soulbound yet, for a bank alt who disenchants.
- **Bank alt:** mark one character as your bank alt (the button on that panel, or `/alts bank <name>`), and their name is filled in on the Send Mail page whenever its To box is empty, so you need not type it. `/alts bank off` clears it.

## 0.5.0

- **On your characters:** hover over any item and its tooltip lists how many each of your characters has, in their bags and in their bank, with a total. Bags are counted as you play each character; a bank is counted when that character opens it.
- `/alts find <item>` lists which characters hold an item, by any part of its name: `/alts find linen`.
- `/alts tooltip` turns the tooltip lines off or on.

## 0.4.0

- Sort by faction: the crests now have their own **Faction** column. Click its heading to list the Alliance first, again for the Horde first; within each faction the highest level comes first.

## 0.3.0

- Horde or Alliance at a glance: each character has their faction's crest before their name, and their row is faintly tinted red (Horde) or blue (Alliance). The tooltip shows the faction with its crest, and the footer shows how many characters and how much gold each faction has, since gold cannot cross between them.

## 0.2.1

- Fixed: gold, experience, rested, bag space and professions showed 0 for every character. AltGlance read the character one last time as you logged out, when the game has already cleared those to 0. It no longer does, and reads the character again a few seconds after logging in. Each character's figures come back the next time you play them.

## 0.2.0

- **AltBoard is now AltGlance.** Another Forever addon on CurseForge, Allemano AltBoard, installs into the same AltBoard folder and uses `/altboard`, so the two could not be installed side by side. `/alts` still opens it (`/altglance` too), the folder is `AltGlance`, and the saved data is `AltGlanceDB`. Nothing else changes. Entries below this one use the old name.

## 0.1.1

- Fixed: the minimap button could keep following the mouse after a drag, and then move together with another addon's button sitting on top of it. It now stops the moment you let go.

## 0.1.0

- First version.
