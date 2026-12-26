# USB Drive Tool

A menu-driven Windows batch file for making USB drives read-only, and for cleaning, formatting and managing them with DiskPart. It is a single file with nothing to install.

<a href="https://www.buymeacoffee.com/mrxbd" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me a Coffee" height="50"></a>

> [!WARNING]
> Options 4, 5 and 6 permanently delete everything on the selected drive. Back up your files and check the drive name and size before you continue.

## Features

- Set or clear the read-only attribute on a USB drive
- Turn write protection on or off for all USB drives on the PC
- Clean a disk, or overwrite every sector
- Format as exFAT, NTFS or FAT32 with a name you choose
- Check and repair errors, rename, change drive letter and safely eject
- See the drive's letter, file system, free space, health and read-only status in the menu

## Requirements

- Windows 8, 10 or 11
- An administrator account

## How to use

1. Download `USB_Tool.bat` from this repository.
2. Plug in your USB drive.
3. Double-click `USB_Tool.bat` and accept the administrator prompt.
4. Type the disk number of your USB drive and press Enter.
5. Press the key for the option you want.

## Menu

```text
 ==============================================================
                        USB DRIVE TOOL
 ==============================================================
  Drive        : Disk 2 - SanDisk Ultra - 28.6 GB - SN 4C53
  Letter       : E:
  Name         : MY USB
  File system  : exFAT   [MBR]
  Free space   : 20.1 GB of 28.6 GB
  Health       : Healthy
  Read-only    : NO
  PC-wide lock : OFF
 --------------------------------------------------------------
```

| Key | Option | Erases data |
|:---:|---|:---:|
| `1` | Set read-only | No |
| `2` | Clear read-only | No |
| `3` | Show disk details | No |
| `4` | Clean disk (quick, removes partitions) | **Yes** |
| `5` | Clean all (overwrites every sector, can take hours) | **Yes** |
| `6` | Clean and format | **Yes** |
| `7` | PC-wide USB write protection on | No |
| `8` | PC-wide USB write protection off | No |
| `9` | Choose another drive | No |
| `C` | Check and repair errors | No |
| `N` | Rename drive | No |
| `L` | Change drive letter | No |
| `E` | Safely eject | No |
| `R` | Refresh the status | No |
| `0` | Exit | No |

## Safety checks

- Only disks that Windows reports as USB are listed. This includes external USB hard drives.
- Boot and system disks are always refused.
- You must type `ERASE` in capitals before anything is deleted.
- The tool confirms that the same drive is still connected before each DiskPart action.

## Good to know

- **Read-only usually applies only to the PC where you set it.** Windows generally stores the setting on the computer, so the drive may be writable elsewhere. For protection on every PC, use a drive with a physical write-protect switch.
- **Options 7 and 8 need a reconnect.** Unplug the drive and plug it back in for the change to take effect.
- **FAT32 is limited to drives up to 32 GB** in this tool.
- **Drives over 2 TB are formatted with GPT**, and smaller drives with MBR.

## Troubleshooting

| Problem | What to try |
|---|---|
| The drive is not listed | Reconnect it and press `R`. Some USB enclosures are not reported as USB by Windows and cannot be selected. |
| The drive stays read-only after option 2 | Check that option 7 is off and look for a lock switch on the drive. The drive may also be failing. |
| Eject fails | Close any open files, or use the USB icon on the taskbar. |
| Windows shows a security warning | This can appear for downloaded batch files. Open the file in Notepad to review the code before you run it. |

## Support

If this tool helped you, you can support it here:

<a href="https://www.buymeacoffee.com/YOUR_USERNAME" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me a Coffee" height="50"></a>

Found a bug or have an idea? Open an issue in this repository.

## Disclaimer

This tool is provided as is, without warranty. You are responsible for choosing the correct drive and for any data loss.
