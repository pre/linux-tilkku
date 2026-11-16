# copilot-key-super

A Debian package that makes the Copilot key of a laptop keyboard a Super key, which is the Windows key. It is for Ubuntu 24.04 on an HP ZBook Ultra G1a.

## The fault

The keyboard firmware sends three keys for the Copilot key: Left Super, Left Shift and F23. On the ZBook with Linux 6.17, the built-in keyboard, device `AT Translated Set 2 keyboard`, sends the three key presses 1 ms apart. The keys stay down while the Copilot key is down, and the three releases arrive 1 ms apart.

Thus the desktop gets Super+Shift+F23. A shortcut such as Super+C does not work with the Copilot key, because Shift is down too. XKB and the udev hwdb cannot correct this. They change one key into another key, and the Left Shift of the Copilot key has the same scan code as the real Left Shift.

## The fix

[keyd](https://github.com/rvaiya/keyd) is a daemon that reads the keyboard device, changes the keys and sends them through a virtual keyboard. The package installs two files:

| File | Function |
|---|---|
| `/etc/keyd/copilot-key-super.conf` | Changes Left Shift + Left Super + F23, pressed together, into one Left Super key. |
| `/etc/libinput/local-overrides.quirks` | Tells libinput that the keyd virtual keyboard is internal. Without this file, libinput does not disable the touchpad while you type. |

The keyd configuration applies only to the device ID `0001:0001`, which is the built-in keyboard. keyd does not change a USB or Bluetooth keyboard.

Ubuntu 24.04 has no keyd package. `build.sh` downloads keyd 2.5.0 for Ubuntu 24.04 from `ppa:keyd-team/ppa`, the PPA of the Debian keyd maintainers, and compares its SHA-256 with the value in the script. The script does not add the PPA as an apt source, so keyd gets no automatic updates. Ubuntu 25.04 and later have keyd in the archive.

The Debian package names the keyd command `keyd.rvaiya`, not `keyd`. The service is `keyd.service`.

## Build

```sh
./build.sh
```

The `.deb` files go to `build/`, which Git ignores.

## Install

```sh
sudo apt install ./build/*.deb
```

This installs keyd and copilot-key-super. The keyd package starts `keyd.service`, and copilot-key-super starts it again so that keyd reads the configuration. Log out and log in to apply the libinput file.

Test:

- Press and release the Copilot key. The Activities overview opens, as with the Super key.
- Hold the Copilot key and press a key that has a Super shortcut. The shortcut works.

## Limits

- On the built-in keyboard, Left Shift alone and Left Super alone are 10 ms late, because keyd waits for the other keys of the Copilot key. A letter that you type with Left Shift is not late.
- The release of the Copilot key includes a Left Shift release. Thus, if you hold the real Left Shift with the Copilot key, Shift can go up too early. Use Right Shift with the Copilot key.
- If `/etc/libinput/local-overrides.quirks` exists before the install, dpkg asks which version to keep. Keep your file and add the section from `package/etc/libinput/local-overrides.quirks` to it.
- If the built-in keyboard stops working correctly, press Backspace+Escape+Enter together. This key combination stops keyd.

## Go back

```sh
sudo apt purge copilot-key-super keyd
```

`apt remove copilot-key-super` keeps the two configuration files, so keyd still changes the Copilot key. Use `purge`.

## Files

- `build.sh`: downloads the keyd package and builds the copilot-key-super package.
- `package/DEBIAN/`: the control file and the scripts that start keyd again after an install and after a purge.
- `package/etc/`: the two installed files.
