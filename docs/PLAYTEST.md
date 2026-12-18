# Playtest with friends

Branch to test: `stage-3-steam`. Everyone needs the same version of the branch (same last commit), otherwise the
game can behave differently on different machines.

## 0. What the host (the developer) does once

1. GitHub -> the CowHorror repository -> Settings -> Collaborators -> Add people: add every friend by GitHub name.
   The repository is private; without this nobody can clone it. Each friend accepts the invitation by email/GitHub.
2. Before every playtest make sure the latest work is pushed:
   ```powershell
   cd D:\CowHorror
   git status
   git push origin stage-3-steam
   ```
3. Tell the friends the last commit (short id) so they can compare: `git log --oneline -1`.

## 1. New friend: first install

Install (once):
- Godot **4.7.2 stable**, the standard build (not .NET): https://godotengine.org/download/archive/
- Git for Windows (it brings Git LFS): https://git-scm.com/download/win
- Steam (running and logged in) if you play through Steam.

Then in PowerShell, in the folder where the game should live:
```powershell
git lfs install
git clone -b stage-3-steam https://github.com/NuraliKuzhagaliev/CowHorror.git
cd CowHorror
git lfs pull
```
Open Godot 4.7.2 -> Import -> pick `CowHorror\project.godot` -> Import & Edit. The first import takes several
minutes (models and sounds); wait until the progress bar at the top right ends. Press **F5** to run.

## 2. Friend with an old copy: update

Close Godot first. In PowerShell, in the game folder:
```powershell
git status
```
- Nothing listed (or only "untracked" files): go on.
- Files listed as `modified` that you did not change on purpose: `git restore .` (throws away your edits to
  tracked files; untracked files stay).

```powershell
git fetch origin
git checkout stage-3-steam
git pull origin stage-3-steam
git lfs pull
```
Open the project in Godot 4.7.2 and wait for the re-import (a few minutes after big updates). If something is
broken after an update and `git status` is clean, delete the hidden folder `.godot` inside the game folder and open
the project again (it is rebuilt, takes longer). If nothing helps: delete the whole folder and do step 1 again.

Check you have the same version as the host:
```powershell
git log --oneline -1
```

## 3. Playing together

Start the game with F5 in Godot. Main menu buttons: **Play solo**, **Continue**, **Host through Steam**,
**Join by address**, join by **Lobby code**, **Chapters**.

### Way A: Steam (the app id is the test one, 480)
1. Everybody runs Steam. The host and the friends are friends in Steam.
2. Host: **Host through Steam**. In the lobby screen press Invite and pick the friend, or give them the lobby code.
3. Friend: accept the Steam invite, or enter the lobby code in the code field and press Join.
4. In the lobby everybody picks a free character (Timur, Alina, Danil, Kira) and presses Ready; the host presses Start.

### Way B: by IP (if Steam does not connect)
The game port is **24680 (UDP)**. The easiest way over the internet is a virtual network:
1. Everybody installs Radmin VPN (https://www.radmin-vpn.com), the host creates a network, friends join it.
2. The host shows their Radmin address (looks like `26.x.x.x`).
3. Host: in the game press Esc -> Multiplayer (test tools) -> Host (port 24680). Friends: **Join by address**, type the Radmin address of the host, press Join.
(Same home network: the host address is the local IP from `ipconfig`. Without a VPN the host must forward UDP 24680 on the router and give the friends the public IP.)

## 4. Starting at the right place

- **Chapters** in the main menu starts a chapter directly; chapter 1 is the new one (station, bridge, steppe).
- The host chooses; the others follow into the same level.

- F3 shows FPS and ping. Checkpoints are saved on the host; Continue resumes the last one.

## 5. What to report

Send the host: what you did before it broke, the chapter and place, a screenshot or a short video, and if the game
printed errors, the log. Where the log is: in Godot at the bottom, the **Output** tab (copy all). Also say how many
players were in the game and who was the host.

## Known limits of this test build

- Chapter 1 ends at the field before the farm; the next chapter still uses the old level.
- Two-player (network) play was not yet verified by the developer: expect bugs and report them.
- Sounds were generated and not checked by ear by the developer: tell what sounds wrong.
