# Grim Realms Online

## Before you start

* you need Windows, and your own copy of Grim Realms.
* Keep all the files from this package together in one folder. If they came in a .zip, extract it first.
* Get an **invite code** from the "@gogo_pogo." on discord.
* Copy your `Worlds` folder somewhere safe. Online play replaces your local copy of the shared world.

## Install

1. Save your game. The installer closes it for you if it's open.
2. Double-click `Install.bat`.
3. If it asks, pick a patch and answer `Y`. Only use patches from people you trust.
4. If it can't find the game, drag the Grim Realms folder into the window and press Enter.
5. Wait for **DONE!** The first run downloads about 60 MB.

Your original game file is saved as `data.win.original`.

## Play

1. Make sure the host's server is running.
2. Double-click `Play\_Online.bat`. The game starts by itself.
3. **Keep that window open** while you play.
4. In the game, choose **Online** and leave the server address as `127.0.0.1`.
5. First time: sign up with the invite code. After that, log in.
6. Wait for the download to finish, then load the shared world.

The host's own PC doesn't use `Play\_Online.bat`. The host starts the server and logs in with `127.0.0.1`.

## While playing

* **Trading:** press `F7`. Up/Down picks an item, Left/Right sets the amount (hold Shift for 10), Tab picks the player, Enter sends. Both of you need to be in your settlements. Save afterwards.
* **Sharing your progress:** your changes are sent each time the game saves.
* **New faction:** others save and wait while someone creates one. `F10` stops waiting, but your unsaved play may be replaced.
* **Closing:** use the menu or the window's close button, so your game can save and upload first.

## Uninstall

1. Save your game. The uninstaller closes it for you if it's open.
2. Double-click `Uninstall.bat`.
3. Type `1` to restore your original game and keep the installer, or `2` to restore it and remove the installer.

Your `.csx` patches are left alone either way.

## Switch to a different patch

1. Run `Uninstall.bat` and choose `1`.
2. Put the new `.csx` file in the same folder.
3. Run `Install.bat` and pick the new patch.

## Problems

|Problem|What to try|
|-|-|
|"The patch did not apply" or "already installed"|In Steam, use **Verify integrity of game files**, then install again.|
|"No backup found" when uninstalling|Use **Verify integrity of game files** in Steam.|
|Can't log in|Check that the host's server is running and `Play\_Online.bat` is open.|
|`Play\_Online.bat` says the port is in use|Close any other copy of its window.|
|The game doesn't start|Start it yourself and leave the window open.|
|The mod is gone after a game update|Run `Install.bat` again. If the patch fails, the mod needs updating.|



