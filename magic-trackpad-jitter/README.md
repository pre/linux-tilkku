# magic-trackpad-jitter

A Debian package that stops the scroll jitter of an Apple Magic Trackpad 2. It is for Ubuntu 24.04 with libinput 1.25 and GNOME on Wayland. It was made on an HP ZBook Ultra G1a with two trackpads on Bluetooth.

## The fault

Scroll with two fingers, stop, and keep the two fingers on the trackpad. The page then moves up and down by a small distance until you lift the fingers. This occurs in all applications, for example in a web browser and in Slack. At the end of a page, the content above the end moves. The touchpad of the laptop does not have this fault.

The cause:

1. The trackpad sends small changes of the finger position when the finger does not move. The kernel driver `hid-magicmouse` gives the position with 47 units/mm on the X axis and 44 units/mm on the Y axis. The driver gives fuzz 0 for the position axes.
2. libinput has a jitter filter (hysteresis). libinput 1.25 enables the filter when the device connects only if the fuzz is not 0 (`tp_init_hysteresis` in `src/evdev-mt-touchpad.c`).
3. With fuzz 0, libinput enables the filter later, when it sees a right, left, right movement on the X axis in three frames that are less than 40 ms apart (`tp_detect_wobbling`). This check occurs only while one finger is on the trackpad. A two-finger scroll does not enable the filter.
4. The filter state is for one connection of one device. When the trackpad connects again, for example after you switch it off and on, the filter is off again. Thus the fault can occur on one trackpad and not on the other.

A recording of two trackpads had 14 holds with two fingers on the trackpad and no scroll movement, 30.6 s in total. A second recording had 51 one-finger touches on one trackpad. The recordings were sent through a copy of the libinput filter function `evdev_hysteresis()` with different margins:

| Margin | Scroll changes in the holds | Scroll direction changes in the holds | Finger travel before the pointer moves (median of the touches) |
|---|---|---|---|
| 0 (filter off) | 960 | 565 | 0.16 mm |
| 3 units, 0.07 mm (this package) | 262 | 25 | 0.17 mm |
| 4 units, 0.09 mm | 255 | 21 | 0.20 mm |
| 6 units, 0.13 mm | 249 | 14 | 0.22 mm |
| 8 units, 0.18 mm | 232 | 7 | 0.26 mm |
| 11 units, 0.25 mm (libinput value after `tp_detect_wobbling`) | 233 | 3 | 0.37 mm |
| 14 units, 0.3 mm (package version 1.0) | 216 | 0 | 0.45 mm |

The direction changes are the jitter that you see. The other scroll changes go in one direction during each hold. They are a slow movement of the fingers, less than 0.5 mm in each hold.

The margin is a compromise. A larger margin removes more jitter, but the pointer starts later when the finger moves slowly. Version 1.0 used 14 units. With 14 units, the pointer did not move until the finger had moved 0.3 mm, and a very slow movement felt stiff. Margins of 8, 6, 4 and 3 units were tested on the trackpad, and the pointer did not shake with any of them. Version 1.1 uses 3 units, because a slow movement starts earliest with it.

## The fix

The package installs `/usr/lib/udev/hwdb.d/61-magic-trackpad-jitter.hwdb`. The file sets the fuzz of the four position axes (`ABS_X`, `ABS_Y`, `ABS_MT_POSITION_X`, `ABS_MT_POSITION_Y`) to 3 units. When the trackpad connects, these steps occur:

1. `60-evdev.rules` of udev reads the hwdb entry and sets the fuzz in the kernel to 3.
2. `90-libinput-fuzz-override.rules` of libinput copies the fuzz to the udev properties `LIBINPUT_FUZZ_00`, `LIBINPUT_FUZZ_01`, `LIBINPUT_FUZZ_35` and `LIBINPUT_FUZZ_36`. Then it sets the fuzz in the kernel to 0 again, so that the kernel does not filter the position a second time.
3. libinput reads the `LIBINPUT_FUZZ_*` properties and enables the jitter filter with a margin of 3 units.

The hwdb entry has two device IDs:

- `b0005v004Cp0265` is the trackpad on Bluetooth, from the kernel. This ID is tested.
- `b0003v05ACp0265` is the same trackpad on a USB cable. This ID is not tested. It comes from the Apple quirks file of libinput, `50-system-apple.quirks`.

The hwdb entry does not change other devices.

## Build

```sh
just build
```

The `.deb` file goes to `build/`, which Git ignores.

## Install

```sh
just install
```

The recipe builds the package and then runs `sudo apt install ./build/*.deb`. The udev package has a dpkg trigger for `/usr/lib/udev/hwdb.d`, and this trigger runs `systemd-hwdb update`.

The change applies only when a trackpad connects. Switch each trackpad off and on.

Test:

1. Run `just check`. For each connected Magic Trackpad 2, the recipe shows the device, its Bluetooth address and four lines `LIBINPUT_FUZZ_xx=3`. If a trackpad has the line `No LIBINPUT_FUZZ values`, switch that trackpad off and on, and run `just check` again.
2. In a web browser, scroll with two fingers, stop and keep the two fingers on the trackpad. The page does not move.

## Change the margin

If the pointer does not follow a slow, small movement of the finger, make the margin smaller. If the page still moves, make the margin larger. libinput uses a margin of 11 units after `tp_detect_wobbling`.

1. Change the value 3 in `package/usr/lib/udev/hwdb.d/61-magic-trackpad-jitter.hwdb`. Change all eight lines.
2. Increase the `Version` in `package/DEBIAN/control`.
3. Run `just install`, then switch each trackpad off and on.

## Limits

- The filter also applies to the pointer movement. A finger movement of less than 0.07 mm does not move the pointer.
- libinput 1.25 has a quirk `AttrTouchSizeRange` for this trackpad, but no quirk for the hysteresis margin. Thus the package uses the udev hwdb.
- If the trackpad connects with a different device ID, for example a different product, the hwdb entry does not apply. The `just check` recipe then shows `No Magic Trackpad 2 is connected.`

## Go back

```sh
just uninstall
```

The recipe runs `sudo apt purge magic-trackpad-jitter`. The udev trigger runs `systemd-hwdb update` again. Switch each trackpad off and on. Then `just check` shows `No LIBINPUT_FUZZ values` for each trackpad.

## Files

- `justfile`: the `just` recipes `build`, `install`, `uninstall` and `check`. Run them in this directory.
- `package/DEBIAN/control`: the control file.
- `package/usr/lib/udev/hwdb.d/61-magic-trackpad-jitter.hwdb`: the hwdb entry.
