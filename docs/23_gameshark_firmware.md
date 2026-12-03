# GameShark firmware on SummerCart64

The `gameshark-support` branch can boot a game through actual GameShark
firmware when used with the matching modified SummerCart64 FPGA and controller
firmware. This is separate from the menu's built-in **Use Cheats** option:

- **Use Cheats** applies Datel codes directly from the menu and works without a
  GameShark firmware image.
- **Boot through GameShark** starts the GameShark user interface and lets that
  firmware apply codes before starting the selected game.

This is an experimental fork feature. It is not present in upstream
N64FlashcartMenu or stock SummerCart64 firmware.

## Requirements

All three matching components are required:

1. An FPGA image built from the SummerCart64 `gameshark-support` branch,
   including its vendored recovered LZ9FC17 module.
2. SummerCart64 controller firmware 2.20.3 or newer from that branch.
3. A menu build from this `gameshark-support` branch.

The repository does not include copyrighted GameShark firmware. Supply a dump
from hardware or media that you are entitled to use.

## Prepare the SD card

The default firmware directory is `/menu/gameshark`. Create it and place a
writable, native big-endian GameShark image in it. A valid image starts with
the bytes `80 37 12 40`. The loader accepts `.bin`, `.rom`, `.z64`, and `.n64`
filenames, but the extension does not cause byte swapping.

Automatic selection first looks for a filename matching the selected game's
CIC, then a region-paired alias, then `default`:

| Game CIC | First choices |
| --- | --- |
| 6101 | `6101.bin` |
| 6102 / 7101 | `6102.bin` / `7101.bin` |
| 6103 / 7103 | `6103.bin` / `7103.bin` |
| 6105 / 7105 | `6105.bin` / `7105.bin` |
| 6106 / 7106 | `6106.bin` / `7106.bin` |
| Other recognized CIC | The numeric CIC filename |
| Any CIC fallback | `default.bin` |

Each name is also tried with the other accepted extensions. For a region pair,
the game's regional filename is tried before its paired alias.

The helper at
`tools/gameshark/New-GameSharkKeycodeImages.ps1` can create 6102, 6103, 6105,
6106, and default images from the tested GameShark Pro v3.30 April 4 firmware.
It validates that specific firmware's header and keycode table before writing:

```powershell
.\tools\gameshark\New-GameSharkKeycodeImages.ps1 `
    -Source "C:\path\to\gspro-3.30-20000404-pristine.bin" `
    -Destination "H:\menu\gameshark"
```

The generated files are separate writable copies. Keep an unchanged backup of
the source dump.

To use another directory, highlight the directory in the browser, open its
context menu, and choose **Set as GameShark firmware folder**.

## Boot a game

1. Highlight the game and open its ROM options.
2. Set **Boot through GameShark** to **Automatic CIC firmware**.
3. Start the game normally.

The choice is saved in the game's adjacent INI file. Enabling this mode
disables the menu's normal cheat engine for that boot so the two systems cannot
conflict.

An explicit firmware path can be set manually in the game's INI file:

```ini
[gameshark]
enabled=true
firmware=/menu/gameshark/my-custom-image.bin
```

An empty `firmware` value restores automatic CIC selection.

## Writable image and limits

The selected file is the persistent emulated flash device. Images smaller than
1 MiB, including common 256 KiB dumps, are expanded in place to 1 MiB with
erased `FF` bytes. GameShark program and erase operations are written back to
that same file after a short quiet period. Back up archival dumps before first
use.

GameShark mode reserves part of SummerCart64's SDRAM, so the downstream game
may be at most `0x03EDE000` bytes (65,921,024 bytes, about 62.87 MiB). Larger
games can still boot normally with GameShark mode disabled.

SummerCart64 does not have the original cartridge's DB25/custom-I/O wiring.
PC-link features that require those physical pins are therefore unavailable.

For implementation, build, and memory-map details, see the matching
[SummerCart64 GameShark documentation](https://github.com/RWeick/summercart64/blob/gameshark-support/docs/07_gameshark.md).
