# Balatro Lite

Balatro Lite runs [Balatro](https://www.playbalatro.com/) on Android. The optional [small-screen layout](#screenshots) moves the sidebar to the top and makes cards and text larger. You can also turn down visual effects for better performance.

**You need your own [Steam copy of Balatro](https://store.steampowered.com/app/2379780/Balatro/) (1.0.1o).** The APK doesn't include the game.

For Linux handhelds, PortMaster lists Balatro Lite as [Balatro](https://portmaster.games/port/?name=balatro).

## Installing

1. Download and install `balatrolite-vX.Y.Z.apk` from the [latest release](https://github.com/Guandor/Balatro-Lite/releases/latest).
2. In Steam, right-click **Balatro** and select **Manage → Browse local files**. Copy one file to your Android device.
   - On Windows, copy `Balatro.exe`.
   - On macOS, right-click `Balatro.app`, select **Show Package Contents**, and copy `Contents/Resources/Balatro.love`.
3. Open **Balatro Lite** and tap **Choose Balatro.exe**. The picker accepts either file.
4. Choose your layout and performance settings, then tap **Apply and Start Game**.

## Settings and saves

To reopen setup, select **Options → Initialize Port Settings** in the game and restart the app.

To import a Steam save, put `meta.jkr`, `profile.jkr`, and `save.jkr` together in a ZIP file. Select **Import Save (.zip)** during setup. **This replaces the current save in profile 1.**

To update, install the new APK over the existing app. Uninstalling or clearing app data removes your imported game and local saves.

## Screenshots

<p align="center">
  <a href="docs/screenshots/blind-selection.png"><img src="docs/screenshots/blind-selection.png" width="48%" alt="Choosing the Small Blind"></a>
  <a href="docs/screenshots/playing-a-hand.png"><img src="docs/screenshots/playing-a-hand.png" width="48%" alt="Selecting a flush against the Small Blind"></a>
  <br>
  <a href="docs/screenshots/cash-out.png"><img src="docs/screenshots/cash-out.png" width="48%" alt="Cashing out $5 after winning the round"></a>
  <a href="docs/screenshots/shop.png"><img src="docs/screenshots/shop.png" width="48%" alt="Browsing cards, a voucher, and booster packs in the shop"></a>
</p>

## License

The [MIT License](LICENSE) covers Balatro Lite's original code and documentation. Balatro and its assets belong to their respective owners. See [third-party notices](THIRD_PARTY_NOTICES.txt) for the font, runtime, and libraries.
