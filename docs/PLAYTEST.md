# Playtest with friends (development build)

Status 2026-12-15: all four chapters are playable from the main menu (Chapters list or Continue). Real two-PC play has NOT been done yet.

## What every player needs
- Windows, Godot 4.7.2 (Standard, not .NET) and a copy of the project folder (git clone of the private repo, `git lfs pull`), OR the exported .exe when one exists
  (none yet: export templates are not installed on the developer PC).
- For the Steam route: Steam running and signed in, the players are Steam friends. The game uses app id 480 (Spacewar) from `steam_appid.txt`
  next to the project / exe; it is for development only and must never ship.

## Route A: Steam (recommended)
1. Everybody starts the game (F5 in the editor, or the exe).
2. The host presses "Host through Steam" in the main menu; the lobby opens.
3. The host presses "Invite friends" and picks each friend (or uses the Steam overlay: Shift+Tab, friends list, Invite to game).
4. Friends accept the invitation (a Steam notification) and land in the lobby.
5. Everybody picks a free character slot (Timur, Alina, Danil, Kira) and presses "Ready"; the host presses "Start".
6. The chapter chosen in the host's menu loads (chapter 1 "The Station" begins at the riverside bridge).

## Route B: direct address (no Steam)
1. The host starts the game, then Esc, Multiplayer (test tools), Host (port 24680, UDP). Or run `godot --path . -- --host`.
2. Friends type the host's address in "Join by address" and press Join (or `--join ADDRESS`).
3. Same network: the host's local IP (ipconfig). Over the internet: a VPN such as ZeroTier or Radmin on every PC, or forward UDP 24680 on the host's router.

## What to watch
- F3 shows FPS and ping. Write down where somebody falls through the ground, gets stuck, or where nothing is placed.
- Checkpoints save on the host; "Continue" resumes the last one.
