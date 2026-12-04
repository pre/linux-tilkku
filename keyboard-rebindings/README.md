# keyboard-rebindings

A Debian package that makes the Copilot key of a laptop keyboard a Super key, which is the Windows key. The package also swaps the Left Alt key and the Left Super key of the laptop keyboard, so that the order is the same as on an Apple keyboard. On the laptop keyboard and on an Apple Magic Keyboard, AltGr with an arrow key gives Alt with that arrow key. On the laptop keyboard, the Page Up and Page Down keys give Left and Right, and AltGr gives Home, End and Delete with some keys. In Firefox, Chrome and Edge, Super+Alt+Left and Super+Alt+Right select the tab on the left and on the right, on both keyboards. The package makes no other changes to the Apple keyboard. It is for Ubuntu 24.04 on an HP ZBook Ultra G1a.

## The fault

The keyboard firmware sends three keys for the Copilot key: Left Super, Left Shift and F23. On the ZBook with Linux 6.17, the built-in keyboard, device `AT Translated Set 2 keyboard`, sends the three key presses 1 ms apart. The keys stay down while the Copilot key is down, and the three releases arrive 1 ms apart.

Thus the desktop gets Super+Shift+F23. A shortcut such as Super+C does not work with the Copilot key, because Shift is down too. XKB and the udev hwdb cannot correct this. They change one key into another key, and the Left Shift of the Copilot key has the same scan code as the real Left Shift.

## The fix

[keyd](https://github.com/rvaiya/keyd) is a daemon that reads the keyboard device, changes the keys and sends them through a virtual keyboard. The package installs these configuration files:

| File | Function |
|---|---|
| `/etc/keyd/laptop-keyboard.conf` | For the built-in keyboard. Changes Left Shift + Left Super + F23, pressed together, into one Left Super key. Swaps the Left Alt key and the Left Super key. Changes Page Up and Page Down into Left and Right. Includes `altgr-arrows`, and then adds AltGr bindings for Home, End and Delete. Has an empty `[meta+alt]` layer for keyd-application-mapper. |
| `/etc/keyd/apple-keyboard.conf` | For the Apple Magic Keyboard. Includes `altgr-arrows` and has an empty `[meta+alt]` layer for keyd-application-mapper. It has no other changes. |
| `/etc/keyd/altgr-arrows` | Changes AltGr + an arrow key into Alt + the same arrow key. The two `.conf` files include it. |
| `/etc/libinput/local-overrides.quirks` | Tells libinput that the keyd virtual keyboard is internal. Without this file, libinput does not disable the touchpad while you type. |

keyd uses only one configuration file for a device. The `[ids]` section of each `.conf` file sets the devices that the file changes:

- `laptop-keyboard.conf` changes the device ID `0001:0001`, which is the built-in keyboard.
- `apple-keyboard.conf` changes the device IDs `004c:0267` and `05ac:0267`. `004c:0267` is the Apple Magic Keyboard on Bluetooth, from the keyd log. `05ac:0267` is the same keyboard on a USB cable. This second ID is not tested. It is an inference from the IDs of the Magic Trackpad, `004c:0265` on Bluetooth and `05ac:0265` on USB. The kernel driver hid-apple also lists the product `0267` with the vendor `05ac` on USB.

keyd does not change other devices. For example, the Magic Trackpad does not change.

The two `.conf` files need the same `[altgr]` section, so the section is in `altgr-arrows`. Each `.conf` file has the line `include altgr-arrows`. keyd reads only the files in `/etc/keyd` that have the extension `.conf`, so it does not read `altgr-arrows` as a configuration file. An included file must have no file extension.

keyd also finds a keyboard that connects after keyd starts, for example when a Bluetooth keyboard connects again. You do not have to start keyd again.

AltGr is the Right Alt key. On the Apple keyboard, it is the right Option key. By default, keyd binds AltGr to `layer(altgr)`, and `altgr` is a modifier layer of keyd. The `[altgr]` section in `altgr-arrows` binds the four arrow keys in that layer. When you press AltGr+Left, keyd sends Alt+Left without AltGr. keyd keeps the other modifiers that you hold, so Shift+AltGr+Up gives Shift+Alt+Up. AltGr with other keys does not change. For example, AltGr+2 still gives `@` on the Finnish layout.

## Page Up, Page Down, Home, End and Delete on the laptop keyboard

On the built-in keyboard, the Page Up key is above the Left key, and the Page Down key is above the Right key. `laptop-keyboard.conf` changes these keys:

| Keys | Result |
|---|---|
| Page Up | Left |
| Page Down | Right |
| AltGr + Page Up key | Home |
| AltGr + Page Down key | End |
| AltGr + Backspace | Delete |
| AltGr + an arrow key | Alt + the same arrow key, as before |

The fn key of the laptop cannot do these changes. The keyboard firmware sends no key code for fn alone, and fn with Left, Right, Backspace, Page Up or Page Down sends the same key code as the key alone. Thus keyd cannot see the fn key. AltGr is the nearest modifier that has free bindings.

`laptop-keyboard.conf` has a second `[altgr]` section after the line `include altgr-arrows`. keyd 2.5.0 adds the bindings of a repeated section to the same layer. The section is only in `laptop-keyboard.conf`, so the Apple keyboard does not get these bindings. In the `[altgr]` section, `pageup` and `pagedown` are the physical keys, not the Left and Right that `[main]` gives.

keyd keeps the other modifiers that you hold. Shift + the Page Up key gives Shift+Left, and Shift+AltGr + the Page Up key gives Shift+Home.

Ubuntu 24.04 has no keyd package. `build.sh` downloads keyd 2.5.0 for Ubuntu 24.04 from `ppa:keyd-team/ppa`, the PPA of the Debian keyd maintainers, and compares its SHA-256 with the value in the script. The script does not add the PPA as an apt source, so keyd gets no automatic updates. Ubuntu 25.04 and later have keyd in the archive.

The Debian package names the keyd command `keyd.rvaiya`, not `keyd`. The service is `keyd.service`.

## Select a browser tab with Super+Alt and an arrow key

In Firefox, Chrome and Edge, Super+Alt+Left selects the tab on the left, and Super+Alt+Right selects the tab on the right. Cmd+Option+Left and Cmd+Option+Right do the same on macOS. On the Apple keyboard, Super is the Command key and Alt is the Option key. On the laptop keyboard, the swap makes the Left Alt key Super and the Left Super key Alt.

Other applications do not change. For example, a terminal still gets Super+Alt+Left. A binding in a `.conf` file applies to all applications, so the package uses keyd-application-mapper. The mapper changes the keyd bindings when the focus moves to a different window.

| File | Function |
|---|---|
| `/usr/share/gnome-shell/extensions/keyd` | A link to the keyd GNOME extension `/usr/share/keyd/gnome-extension-45`, which is in the keyd package. When GNOME Shell enables the extension, the extension starts the mapper. When the focused application changes, the extension tells the mapper the class and the title of the focused window. |
| `/usr/bin/keyd-application-mapper` | The mapper script of keyd 2.5.0. The keyd package does not include it. At each focus change, the script runs `keyd.rvaiya bind reset` with the bindings in `~/.config/keyd/app.conf` for the class of the window. The script of keyd 2.5.0 runs `keyd`. This copy runs `keyd.rvaiya`, and has no other change. |
| `/usr/share/keyboard-rebindings/app.conf` | The bindings for Firefox, Chrome and Edge. `just link-app-conf` makes `~/.config/keyd/app.conf` a link to this file. |
| `[meta+alt]` in the two `.conf` files | An empty layer. `keyd bind` can add keys only to a layer that the configuration has. Without this layer, keyd refuses the bindings of the mapper. |

The browsers select the tab with Ctrl+Page Up and Ctrl+Page Down, so `app.conf` has the bindings `meta+alt.left = C-pageup` and `meta+alt.right = C-pagedown`. keyd releases Super and Alt before it sends Ctrl+Page Up. When you release Super, keyd sends a Left Ctrl press and release around the Super release (the modifier guard), so the Activities overview does not open.

The mapper sends the bindings to keyd through the socket `/run/keyd.socket`. The owner of the socket is `root:keyd` and its mode is `0660`. Thus your user must be in the group `keyd`.

`just install` adds your user to the group `keyd`, makes the link `~/.config/keyd/app.conf` and enables the extension. On the first install, you must log out and log in, and then run `just enable-extension`. See [Install](#install).

Test:

- `pgrep -af keyd-application-mapper` shows one process.
- In Firefox, Chrome and Edge, open three tabs. Hold Super+Alt and press Left and Right. The selected tab changes.
- In a terminal, Super+Alt+Left does the same as before.

The mapper writes its log to `~/.config/keyd/app.log`. If the mapper cannot use the socket, the log has the error of `keyd.rvaiya`. To see the class of each window, stop the mapper with `pkill -f keyd-application-mapper` and run `keyd-application-mapper -v`. Move the focus to the window and read the class in the output. Press Ctrl+C, then run `gnome-extensions disable keyd` and `gnome-extensions enable keyd` to start the mapper again.

The mapper changes each character of the class that is not a letter or a digit to `-`. The sections of `app.conf` are `[firefox*]`, `[google-chrome*]` and `[microsoft-edge*]`. The class of the Firefox snap is `firefox_firefox`, which becomes `firefox-firefox`.

To add bindings for other applications, replace the link with a copy, and then edit the copy:

```sh
cp --remove-destination /usr/share/keyboard-rebindings/app.conf ~/.config/keyd/app.conf
```

At each focus change, the mapper reads `app.conf` again if the time of the file changed. A package upgrade does not change the copy.

## Build

```sh
just build
```

The recipe runs `./build.sh`. The `.deb` files go to `build/`, which Git ignores.

## Replace copilot-key-super

copilot-key-super is the old name of this package. If the machine has the package copilot-key-super, purge it before you install keyboard-rebindings:

```sh
sudo apt purge copilot-key-super
just install
```

The purge deletes `/etc/keyd/copilot-key-super.conf` and `/etc/libinput/local-overrides.quirks`. It does not remove keyd. Then `just install` installs the files of keyboard-rebindings.

If copilot-key-super is still installed, `just install` fails. apt exits with code 100, and dpkg shows this error:

```text
trying to overwrite '/etc/libinput/local-overrides.quirks', which is also in package copilot-key-super 1.1
```

apt does not install keyboard-rebindings. copilot-key-super and its files do not change. Purge copilot-key-super and run `just install` again.

If you removed copilot-key-super with `apt remove`, its two configuration files stay. `just install` then gives no error, but `/etc/keyd/copilot-key-super.conf` stays next to `laptop-keyboard.conf`. keyd uses only one of the two files, and the file names do not set which file keyd uses. If keyd uses the old file, AltGr with an arrow key does not change on the built-in keyboard. Run `sudo apt purge copilot-key-super` to delete the old file. The purge also starts keyd again. It does not delete `/etc/libinput/local-overrides.quirks`, because that file now belongs to keyboard-rebindings.

## Install

```sh
just install
```

`just install` runs these recipes in this sequence. You can also run each recipe alone, for example `just link-app-conf`.

| Recipe | Function |
|---|---|
| `install-packages` | Builds the packages and runs `sudo apt install ./build/*.deb`. This installs keyd and keyboard-rebindings. The keyd package starts `keyd.service`, and keyboard-rebindings starts it again so that keyd reads the configuration. |
| `join-keyd-group` | Runs `sudo usermod -aG keyd "$USER"`. If your user is already in the group, the command changes nothing. |
| `link-app-conf` | Makes `~/.config/keyd/app.conf` a link to `/usr/share/keyboard-rebindings/app.conf`. The recipe stops if `~/.config/keyd/app.conf` is a different file. Thus your own copy does not change. |
| `enable-extension` | Enables the keyd GNOME extension. The extension starts keyd-application-mapper immediately, and starts it again at each login. |

`enable-extension` stops with an error if the session is not in the group `keyd`, or if GNOME Shell does not know the extension. A session gets a new group only at login. On Wayland, GNOME Shell finds a new extension only at login. Thus, on the first install, `just install` stops at this recipe. Log out and log in, then run:

```sh
just enable-extension
```

The new login also applies the libinput file.

If an earlier version of keyboard-rebindings is installed, `just install` replaces it. If you did not change the configuration files, dpkg asks no questions.

Test on the built-in keyboard:

- Press and release the Copilot key. The Activities overview opens, as with the Super key.
- Hold the Copilot key and press a key that has a Super shortcut. The shortcut works.
- Press and release the Left Alt key. The Activities overview opens.
- Hold the Left Super (Windows) key and press F2. The "Run a Command" dialog opens, as with Alt+F2.
- In a web browser, open a link, then hold AltGr and press Left. The browser goes back to the previous page, as with Alt+Left.
- In a text editor, press Page Up. The cursor moves one character to the left. Press Page Down. The cursor moves one character to the right.
- Hold AltGr and press the Page Up key. The cursor moves to the start of the line. Hold AltGr and press the Page Down key. The cursor moves to the end of the line.
- Hold AltGr and press Backspace. The character on the right of the cursor is deleted.
- With the Finnish layout, hold AltGr and press 2. The `@` character appears.

Test on the Apple Magic Keyboard:

- In a web browser, open a link, then hold AltGr (the right Option key) and press Left. The browser goes back to the previous page.
- Press and release the left Command key. The Activities overview opens. The Alt and Super keys do not change places.
- With the Finnish layout, hold AltGr and press 2. The `@` character appears.

To see which configuration file keyd uses for each device, read the keyd log:

```sh
journalctl -u keyd -b | grep DEVICE
```

keyd writes a `DEVICE: match` line for each device that it changes, with the device ID and the file. For the Apple keyboard, the line is similar to this:

```text
DEVICE: match    004c:0267:1234abcd  /etc/keyd/apple-keyboard.conf	(<keyboard name>)
```

If the line for the Apple keyboard is `DEVICE: ignoring 004c:0267:...`, keyd does not use `apple-keyboard.conf`. Run `sudo systemctl restart keyd`. If the log has the line `WARNING: failed to resolve include path: altgr-arrows`, `/etc/keyd/altgr-arrows` is missing, and AltGr with an arrow key does not change.

## Add a keyboard

To give the AltGr change to one more keyboard, add its device ID to the `[ids]` section of `apple-keyboard.conf`. Other Apple keyboards, for example a Magic Keyboard with Touch ID or with a numeric keypad, have other IDs.

1. Find the ID. Run `sudo keyd.rvaiya monitor`, press a key on the keyboard and read the ID in the line. Press Ctrl+C to stop the command. You can also find the ID in the `DEVICE: ignoring` line of the keyboard in `journalctl -u keyd`.
2. The ID has three parts, for example `004c:0267:1234abcd`. Use only the first two parts, which are the vendor and the product. keyd calculates the third part from the device name, so the third part changes when the name changes.
3. Add the ID to `package/etc/keyd/apple-keyboard.conf` on a new line, then run `just install-packages`.

Put a device ID in only one `.conf` file. You can also add the ID directly to `/etc/keyd/apple-keyboard.conf` and run `sudo systemctl restart keyd`. Then dpkg asks at the next upgrade which version of the file to keep.

## Limits

- On the built-in keyboard, Left Shift alone and the Left Super key alone are 10 ms late, because keyd waits for the other keys of the Copilot key. After the swap, the Left Super key gives Alt, so Alt from that key is 10 ms late. A letter that you type with Left Shift is not late.
- The release of the Copilot key includes a Left Shift release. Thus, if you hold the real Left Shift with the Copilot key, Shift can go up too early. Use Right Shift with the Copilot key.
- If `/etc/libinput/local-overrides.quirks` exists before the install, dpkg asks which version to keep. Keep your file and add the section from `package/etc/libinput/local-overrides.quirks` to it.
- When you press AltGr with an arrow key, keyd presses Alt, releases AltGr and then sends the arrow key. When you release the arrow key, keyd releases Alt and presses AltGr again. When you then release AltGr, keyd sends a Left Ctrl press before the AltGr release and a Left Ctrl release after it. keyd calls this the modifier guard. Thus a program that reacts when you press and release Ctrl alone also reacts to AltGr with an arrow key. For example, if the GNOME option "Locate Pointer" is on, GNOME shows the pointer. Do not set the keyd option `disable_modifier_guard` to remove the Ctrl press, because the option also applies to the Super and Alt keys.
- AltGr with an arrow key gives Alt with the arrow key in all programs. For example, AltGr+Left in a web browser goes back one page, and Ctrl+AltGr+Left gives Ctrl+Alt+Left.
- For AltGr with the Page Up key, the Page Down key or Backspace, keyd releases AltGr before it sends the new key, and sends a Left Ctrl press and release around the AltGr release. Ctrl is up when the new key arrives, so the program gets Home, End or Delete with no modifier. The Ctrl tap is the modifier guard of the item above.
- The built-in keyboard has no Page Up and Page Down keys. Ctrl + the Page Up key gives Ctrl+Left, which moves one word to the left. Thus Ctrl+Page Up and Ctrl+Page Down, which change the tab in many programs, are not available on the built-in keyboard. Use Ctrl+Tab and Ctrl+Shift+Tab to change the tab. In Firefox, Chrome and Edge, you can also use Super+Alt+Left and Super+Alt+Right.
- The keyd GNOME extension supports only GNOME 45 and 46. Ubuntu 24.04 has GNOME 46. With a later GNOME, the extension and the mapper do not start, and no error shows.
- `keyd bind` changes only the memory of keyd. After `sudo systemctl restart keyd`, the browser bindings come back at the next change of the focused application.
- Super+AltGr+Left gives Super+Alt+Left from `altgr-arrows`. keyd does not change its own output again, so the tab does not change. Use the left Alt key.
- A member of the group `keyd` can bind keys and send keys through keyd. The keyd manual tells you to treat the group `keyd` as the group `wheel`. A member of the group `input` can already read and send keys through `/dev/input`.
- Only the built-in keyboard and the keyboards in the `[ids]` section of `apple-keyboard.conf` have this change. On other keyboards, AltGr with an arrow key does not change.
- keyd sends the keys of the Apple keyboard through the keyd virtual keyboard, and `local-overrides.quirks` tells libinput that this keyboard is internal. Thus libinput also disables the touchpad of the laptop while you type on the Apple keyboard.
- keyd keeps one key state for each `.conf` file. If you connect two keyboards with an ID in `apple-keyboard.conf` at the same time, AltGr on one keyboard and an arrow key on the other keyboard also give Alt with the arrow key.
- The kernel driver hid-apple changes the keys that you press with fn before keyd gets them, for example fn+Left into Home. These keys do not change. keyd 2.5.0 sends the fn key itself with the key code 254, not with the code of the fn key. Thus a program that reacts to the fn key itself does not see it.
- keyd 2.5.0 drops most keys that have a key code above 255, and writes `unsupported evdev code` with the code in its log. If a key of a keyboard that keyd changes does not work, look for this line in `journalctl -u keyd`.

## Stop keyd with the panic sequence

If a keyboard stops working correctly, press Backspace+Escape+Enter together. keyd calls this key combination the panic sequence. keyd stops immediately, and the keyboards then send their keys with no change.

keyd does not start again automatically. `systemctl is-active keyd` shows `failed`, and `journalctl -u keyd` has the line `FATAL ERROR: panic sequence detected`. To start keyd again:

```sh
sudo systemctl restart keyd
```

Then `systemctl is-active keyd` shows `active`.

## Go back

```sh
sudo apt purge keyboard-rebindings keyd
```

`apt remove keyboard-rebindings` keeps the configuration files, so keyd still changes the keys of the built-in keyboard and of the Apple keyboard. Use `purge`.

The purge does not change the files in your home directory. Before the purge, run `gnome-extensions disable keyd` and `rm ~/.config/keyd/app.conf`. The mapper stops when the extension is disabled.

## Files

- `build.sh`: downloads the keyd package and builds the keyboard-rebindings package.
- `justfile`: the `just` recipes. `just install` runs `install-packages`, `join-keyd-group`, `link-app-conf` and `enable-extension`. Run the recipes in this directory.
- `package/DEBIAN/`: the control file, the list of configuration files and the scripts. The scripts start keyd again after an install and after a purge.
- `package/etc/`: the installed configuration files.
- `package/usr/`: keyd-application-mapper, the link to the keyd GNOME extension, `app.conf`, and the license of keyd in `copyright`.
