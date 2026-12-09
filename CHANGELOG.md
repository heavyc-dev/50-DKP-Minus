# Changelog

## 1.1.2

- Guild sync is gentler. When you log in, guildmates answer a few seconds apart instead of all at once, and only once each.
- The weekly announcement follows the same rules as the rest of the sync, so it no longer tries to send from inside an instance.
- A sync message too long for the game is no longer sent broken; it is skipped with a note in chat.

## 1.1.1

- Fewer settings. Removed "Also announce Petty fines" (Petty fines always stay private), "Show your balance on your own tooltip" and the separate toast sound switch (the sound now follows the toast).

## 1.1.0

- `!dkp <name>` and `!shame <name>` now work in party, raid and guild chat. Only the named user's addon answers, in the same channel, at most once a minute.
- Type a bare `!dkp` or `!shame` in party, raid or guild chat to announce your own.
- New look, built from the game's own art: the ledger sits in the spellbook frame with side tabs and page arrows, the toast is a tooltip-style card in the fine's tier colour, and settings moved to a classic dialog box (`/minus options`, or the gear tab).
- Hover an offence to read its full text.

## 1.0.0

First public release. Same ledger as 0.1.0, now open to the whole guild.

## 0.1.0

First ledger opened.

- Engine with data-driven feats: counters, tiers, sliding windows, streaks, per-session counters and an anti-cheese cooldown on chat keywords.
- 329 feats in ten packs, each pack toggleable.
- Signals for deaths, chat, emotes, interface habits, error messages, movement, vendors, mail, trade, quests, groups, guilds, time and class abilities. No combat data is read.
- Herald for guild and party chat with a one-line-per-minute throttle, burst summaries, an instance queue and merging of simultaneous announcements.
- Guild sync, leaderboard, weekly "most in debt" line and tooltip line.
- Whisper replies to `!dkp` and `!shame`.
- Ledger window, toast and minimap button.
- Click the toast to announce a fine in /say (or General, guild or party).

Lightly tested in game. C-rated feats are off by default.
