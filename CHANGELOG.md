# Changelog

## 1.1.5 (2026-12-28)

- **Experimental:** tooltips in raids, dungeons and battlegrounds are now styled too. The game hides some
  details there, and TinyTooltip used to leave the whole tooltip alone. It now keeps Blizzard's text and adds
  class/reaction colors, the health bar color and the target line. The 3D model and the custom layout still
  can't be shown for these units. This may not work as intended yet; turn it off under
  **General → Experimental: Raid/Instance/Battleground Tooltips** (requested by ramanov).
- New **General → Never Show IDs**: no item, spell or quest IDs, not even while holding SHIFT, CTRL or ALT.
  Off by default (requested by Benjy_Boi).
- A one-time message explains the experimental tooltips the first time you log in with this version.

## 1.1.4 (2026-12-27)

- New **General → Hide Item Sell Price**: hides Blizzard's "Sell Price" line on items, for when another
  addon such as Auctionator already shows the price. Off by default (requested by Spoolin).

## 1.1.3 (2026-12-17)

- New **General → 3D Model Position**: put the model above the tooltip on the right (as before) or the
  left, or beside it on either side (requested on CurseForge).
- The settings pages could all come up blank while the addon itself worked (reported by
  user_t2by7u6p2aoqv5s6). They were only built from one game event, and an error in any other handler of
  that event (including other addons sharing the same event library) skipped them. They now also build
  the first time you open them, and one bad saved setting no longer stops the rest of the page.

## 1.1.2 (2026-11-18)

- Holding ALT or CTRL no longer adds every hidden line to the tooltip or spins the 3D model, which got
  in the way of healing with ALT (reported by user_37wxirt2d1vippni). To get either back, tick
  **General → Hold ALT/CTRL to Show All Lines** or **Hold ALT/CTRL to Spin the 3D Model**.
- **Fixed Spot in Combat** and **Fixed Spot on Unit Frames** now put the tooltip where Edit Mode puts
  Blizzard's tooltip, instead of the screen's bottom-right corner. If you placed a spot with the
  **Static** anchor, they use that spot (requested by reo360).
- Clearer English names for the position checkboxes: "Hidden In Combat", "Return In Combat" and "Return
  On Unit Frame" are now **Hide in Combat**, **Fixed Spot in Combat** and **Fixed Spot on Unit Frames**.
- Complete Simplified Chinese (zhCN) translation of the Forever options (thanks to lich-wang, PR #4).
- The War Party Kodo's 3D model is zoomed out so it fits.
- With the spin turned on, holding ALT/CTRL over your own unit frame spins the 3D model smoothly. It
  used to jerk back to the start several times a second, because the unit frame keeps rebuilding its
  tooltip.

## 1.1.1 (2026-11-04)

- Fixed mob and quest level colours to follow the vanilla rules (reported by damaz). Forever used the
  retail colours, so at level 22 a level 16 mob showed gray when it still gives XP. Gray now starts at
  the vanilla gray level (15 at level 22), and yellow covers only ±2 levels.

## 1.1.0 (2026-10-05)

- Tooltips now disappear as soon as you mouse off a unit, object or unit frame (reported by user_m59…).
  Blizzard's own fade keeps them on screen for about 2 seconds, and since 1.0.6 that also applied to the
  **Cursor** position. To keep the fade, turn on **General → Fade Out Tooltips**.
- This should also fix tooltips that stayed up until you hovered something else (reported by Dorrian).
- Fixed item and spell IDs never showing on items and action buttons. Forever adds "Press F6 to submit an
  issue for this Item/Spell" to every tooltip, and TinyTooltip took that line for the ID line.
- Party members' zone and "Offline" should no longer show twice (reported by ixlone).
- Smaller fixes: the "Target:" line can't appear on an item or spell tooltip while you're also mousing over
  a unit; the **Cursor** position no longer stops following the mouse after 5 minutes on one tooltip; and
  the "same connected realm" filter works on Forever.

## 1.0.6 (2026-10-04)

- Fixed tooltips flickering when the position is set to **Cursor**. The game and TinyTooltip were both
  moving the tooltip and kept undoing each other. Cursor Right was not affected.
- Tooltips set to **Cursor** now fade out when you mouse off a unit, instead of staying on screen.

## 1.0.5 (2026-10-03)

- Fixed the creature type showing twice on NPC tooltips, e.g. "7 Beast" and then "Beast" (reported by
  Zaro1996). Forever puts the creature type, and the elite/rare classification, on lines of their own.
  These are now hidden like the player class line in 1.0.4.
- Choosing **Static** as a tooltip position now opens the anchor box straight away if it has never been
  placed. Until the box is dragged, a static tooltip stays in the default bottom-right spot, which looked
  like the setting wasn't working.
- Fixed the "PvP" line staying on PvP-flagged players' tooltips. Forever's own name for it is "Player vs.
  Player", so TinyTooltip never matched the line.
- GearScore (the grey "(0)" after a player's class) is now off by default, including for existing settings.
  It's a TBC/Wrath-era score with no data on Forever. If you turn it back on under Player → GearScore, it
  only shows when there's a score.
- `/tt debug` now works on NPCs as well as players.

## 1.0.4 (2026-10-02)

- Fixed the class showing twice on player tooltips (reported by ixlone and IAmDetonate). Forever puts the
  class, and sometimes "PvP", on lines of their own, which TinyTooltip didn't hide. These default lines are
  now hidden wherever they appear.
- Fixed the "Target:" line flickering and the tooltip height jumping over unit frames that refresh the
  tooltip on their own timer, such as EllesmereUI (reported by skauert). The line is now added whenever
  the tooltip is rebuilt.
- Fixed a Lua error when opening the static anchor window for one tooltip type after another that uses a
  different corner (reported by user_r29lu4y42fhwsysg; fix by msromike). The window also no longer leaves
  the previous corner highlighted.
- New anchor choices **default top left / bottom left / top right / bottom right**: the tooltip stays in
  Blizzard's tooltip area but is pinned by the chosen corner, so it can hang down from an area moved to the
  top of the screen (left corners by msromike).
- The guild realm (e.g. "ClassicBetaPvP" after the guild name) is now off by default, including for
  existing settings. Forever shows a single realm, so it only revealed which hidden server realm a
  guild was on. You can turn it back on under Player → Guild Realm.
- New `/tt debug`: prints the next player tooltip's lines to chat, for bug reports.
- Fixed an invalid escape sequence in a texture path (msromike). No change in game.

## 1.0.3 (2026-09-22)

- Fixed static ("anchor") tooltip positioning (reported by SwiftyBag). This client attaches the default
  tooltip to its Edit Mode container rather than UIParent, so TinyTooltip never moved it and tooltips
  always showed bottom right. Anchored tooltips now go to the configured point and offset.

## 1.0.2 (2026-09-22)

- Fixed an error when changing the player/NPC background alpha or the tooltip scale in the options
  (reported by ammoJD). The sliders saved these as text (e.g. `"0.90"`), which this client's
  `SetBackdropColor` / `SetScale` reject. They now save numbers, and values already saved as text
  (or imported through the Variables page) are converted when used.

## 1.0.1 (2026-09-19)

- Forever surnames: the full name (first name + surname) is shown once, in class color. Before, the surname
  also appeared as a title and in the realm slot.
- The own realm name is no longer appended to every player (Forever unit names don't carry a realm).
- Title detection uses plain matching and still shows titles when the PvP name has only the first name.

## 1.0.0 (2026-09-19)

First release for WoW Forever (interface 16001), based on Road-block/TinyTooltip 9.0.11.

- Single TOC for Forever; removed the Vanilla/TBC/Wrath TOCs.
- New `Compat.lua`: wrappers for removed APIs, secret-value helpers, Settings panel registration.
- Unit, item, spell and aura tooltip hooks moved to `TooltipDataProcessor`.
- Secret-value guards throughout. Restricted units fall back to the default tooltip; health text is passed
  through secret-safe APIs.
- Options: Settings API, modern `ColorPickerFrame`, `ThinBorderTemplate` replaced with a backdrop frame.
- Fixed `SetFont` errors from the `"NONE"` / `"NORMAL"` font flags, which this client rejects.
- LibGearScore: fixed load errors from the missing `LE_ITEM_QUALITY_*` and `MAX_PLAYER_LEVEL_TABLE`; uses vanilla brackets.
- Mount source on aura tooltips and link IDs now come from tooltip data (aura spell IDs).
