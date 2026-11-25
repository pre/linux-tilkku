# keyboard-rebindings

A Debian package that makes the Copilot key of a laptop keyboard a Super key, which is the Windows key. The package also swaps the Left Alt key and the Left Super key of the laptop keyboard, so that the order is the same as on an Apple keyboard. On the laptop keyboard, AltGr with an arrow key gives Alt with that arrow key. It is for Ubuntu 24.04 on an HP ZBook Ultra G1a.

## The fault

The keyboard firmware sends three keys for the Copilot key: Left Super, Left Shift and F23. On the ZBook with Linux 6.17, the built-in keyboard, device `AT Translated Set 2 keyboard`, sends the three key presses 1 ms apart. The keys stay down while the Copilot key is down, and the three releases arrive 1 ms apart.

Thus the desktop gets Super+Shift+F23. A shortcut such as Super+C does not work with the Copilot key, because Shift is down too. XKB and the udev hwdb cannot correct this. They change one key into another key, and the Left Shift of the Copilot key has the same scan code as the real Left Shift.

## The fix

[keyd](https://github.com/rvaiya/keyd) is a daemon that reads the keyboard device, changes the keys and sends them through a virtual keyboard. The package installs two files:

| File | Function |
|---|---|
| `/etc/keyd/laptop-keyboard.conf` | Changes Left Shift + Left Super + F23, pressed together, into one Left Super key. Swaps the Left Alt key and the Left Super key. Changes AltGr + an arrow key into Alt + the same arrow key. |
| `/etc/libinput/local-overrides.quirks` | Tells libinput that the keyd virtual keyboard is internal. Without this file, libinput does not disable the touchpad while you type. |

The keyd configuration applies only to the device ID `0001:0001`, which is the built-in keyboard. keyd does not change a USB or Bluetooth keyboard. keyd uses only one configuration file for a device, so all the changes for the built-in keyboard are in `laptop-keyboard.conf`.

AltGr is the Right Alt key. By default, keyd binds it to `layer(altgr)`, and `altgr` is a modifier layer of keyd. The `[altgr]` section of `laptop-keyboard.conf` binds the four arrow keys in that layer. When you press AltGr+Left, keyd sends Alt+Left without AltGr. keyd keeps the other modifiers that you hold, so Shift+AltGr+Up gives Shift+Alt+Up. AltGr with other keys does not change. For example, AltGr+2 still gives `@` on the Finnish layout.

Ubuntu 24.04 has no keyd package. `build.sh` downloads keyd 2.5.0 for Ubuntu 24.04 from `ppa:keyd-team/ppa`, the PPA of the Debian keyd maintainers, and compares its SHA-256 with the value in the script. The script does not add the PPA as an apt source, so keyd gets no automatic updates. Ubuntu 25.04 and later have keyd in the archive.

The Debian package names the keyd command `keyd.rvaiya`, not `keyd`. The service is `keyd.service`.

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

The purge deletes `/etc/keyd/copilot-key-super.conf` and `/etc/libinput/local-overrides.quirks`. It does not remove keyd. Then `just install` installs `/etc/keyd/laptop-keyboard.conf` and `/etc/libinput/local-overrides.quirks` from keyboard-rebindings.

If copilot-key-super is still installed, `just install` fails. apt exits with code 100, and dpkg shows this error:

```text
trying to overwrite '/etc/libinput/local-overrides.quirks', which is also in package copilot-key-super 1.1
```

apt does not install keyboard-rebindings. copilot-key-super and its files do not change. Purge copilot-key-super and run `just install` again.

If you removed copilot-key-super with `apt remove`, its two configuration files stay. `just install` then gives no error, but `/etc/keyd/copilot-key-super.conf` stays next to `laptop-keyboard.conf`. keyd uses only one of the two files, and the file names do not set which file keyd uses. If keyd uses the old file, AltGr with an arrow key does not change. Run `sudo apt purge copilot-key-super` to delete the old file. The purge also starts keyd again. It does not delete `/etc/libinput/local-overrides.quirks`, because that file now belongs to keyboard-rebindings.

## Install

```sh
just install
```

The recipe builds the packages and then runs `sudo apt install ./build/*.deb`. This installs keyd and keyboard-rebindings. The keyd package starts `keyd.service`, and keyboard-rebindings starts it again so that keyd reads the configuration. Log out and log in to apply the libinput file.

Test:

- Press and release the Copilot key. The Activities overview opens, as with the Super key.
- Hold the Copilot key and press a key that has a Super shortcut. The shortcut works.
- Press and release the Left Alt key. The Activities overview opens.
- Hold the Left Super (Windows) key and press F2. The "Run a Command" dialog opens, as with Alt+F2.
- In a web browser, open a link, then hold AltGr and press Left. The browser goes back to the previous page, as with Alt+Left.
- With the Finnish layout, hold AltGr and press 2. The `@` character appears.

## Limits

- On the built-in keyboard, Left Shift alone and the Left Super key alone are 10 ms late, because keyd waits for the other keys of the Copilot key. After the swap, the Left Super key gives Alt, so Alt from that key is 10 ms late. A letter that you type with Left Shift is not late.
- The release of the Copilot key includes a Left Shift release. Thus, if you hold the real Left Shift with the Copilot key, Shift can go up too early. Use Right Shift with the Copilot key.
- If `/etc/libinput/local-overrides.quirks` exists before the install, dpkg asks which version to keep. Keep your file and add the section from `package/etc/libinput/local-overrides.quirks` to it.
- When you press AltGr with an arrow key, keyd presses Alt, releases AltGr and then sends the arrow key. When you release the arrow key, keyd releases Alt and presses AltGr again. When you then release AltGr, keyd sends a Left Ctrl press before the AltGr release and a Left Ctrl release after it. keyd calls this the modifier guard. Thus a program that reacts when you press and release Ctrl alone also reacts to AltGr with an arrow key. For example, if the GNOME option "Locate Pointer" is on, GNOME shows the pointer. Do not set the keyd option `disable_modifier_guard` to remove the Ctrl press, because the option also applies to the Super and Alt keys.
- AltGr with an arrow key gives Alt with the arrow key in all programs. For example, AltGr+Left in a web browser goes back one page, and Ctrl+AltGr+Left gives Ctrl+Alt+Left.
- Only the built-in keyboard has this change. On a USB or Bluetooth keyboard, AltGr with an arrow key does not change.
- If the built-in keyboard stops working correctly, press Backspace+Escape+Enter together. This key combination stops keyd.

## Go back

```sh
sudo apt purge keyboard-rebindings keyd
```

`apt remove keyboard-rebindings` keeps the two configuration files, so keyd still changes the keys of the built-in keyboard. Use `purge`.

## Files

- `build.sh`: downloads the keyd package and builds the keyboard-rebindings package.
- `justfile`: the `just` recipes `build` and `install`. Run them in this directory.
- `package/DEBIAN/`: the control file, the list of configuration files and the scripts. The scripts start keyd again after an install and after a purge.
- `package/etc/`: the two installed files.
