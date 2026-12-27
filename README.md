<div align="center">

# USB-Immunizer-Customizer

**Stop junk folders from reappearing on your USB drive — and give the drive its own icon and label.**

Phones and Windows keep recreating `Android` and `System Volume Information` folders on flash drives. This script pre-creates those names as hidden, system-attributed **files**, so the folders can no longer be created — and writes an `autorun.inf` that brands the drive with a custom icon and the label “Files”.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#privacy)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#privacy)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

English | [فارسی](README.FA.md)

</div>

---


## How the immunization works

A folder cannot be created where a file with the same name already exists.
The script exploits that, in the folder it is run from (the root of your
USB drive):

1. Creates empty **files** named `Android` and `System Volume Information !`
2. Writes `autorun.inf` pointing at `.autorun.ico` with the label `Files`
3. Marks all of them **Hidden + System** (`attrib +h +s`), so they stay
   invisible in normal Explorer use — and hides `System Volume Information`,
   `.autorun.ico` / `autorun.ico` and `.cm0013` too, if present

Re-running it is safe: it first clears the attributes of its own files so
they can be refreshed.

> ⚠️ **Run it from the root of the USB drive** (copy the
> `USB-Immunizer-Customizer` folder contents there first). It acts on the
> folder it lives in — run it in the wrong place and you immunize that
> folder instead. It requests administrator rights (UAC) at startup.
> Note it does **not** delete an existing real `Android` folder: delete
> that folder yourself first, then run the script so the placeholder file
> can take its name.

## Features

- Blocks re-creation of the `Android` junk folder on the drive
- Custom drive icon (`.autorun.ico`, included) and label via `autorun.inf`
- Everything it creates is Hidden + System — invisible in daily use
- Idempotent: safe to re-run after formatting or icon changes
- Self-elevating; pure batch, no dependencies, fully offline

<a name="requirements"></a>
## Requirements

Windows 10/11 and administrator rights (the script asks via UAC).
Keep `.autorun.ico` next to the script — the icon path in `autorun.inf`
is relative to the drive root.

## Usage

1. Copy `USB-Immunizer-Customizer.bat` **and** `.autorun.ico` to the root
   of the USB drive.
2. Delete any existing real `Android` folder on the drive.
3. Double-click the script and approve the UAC prompt.
4. Eject and re-insert the drive: it appears with the custom icon and the
   label “Files”, and the junk folders stay gone.

## Exactly what changes

<table width="100%">
<thead><tr><th align="left">Item</th><th align="left">Effect</th></tr></thead>
<tbody>
<tr><td align="left"><code>Android</code></td><td align="left">Created as an empty Hidden+System <strong>file</strong> (blocks the folder)</td></tr>
<tr><td align="left"><code>System Volume Information !</code></td><td align="left">Created as an empty Hidden+System file</td></tr>
<tr><td align="left"><code>autorun.inf</code></td><td align="left">Written/overwritten: icon <code>.autorun.ico</code>, label <code>Files</code>; then Hidden+System</td></tr>
<tr><td align="left"><code>System Volume Information</code>, icon files, <code>.cm0013</code></td><td align="left">Hidden+System attributes applied if present</td></tr>
<tr><td align="left">Your other files</td><td align="left">Untouched — nothing is deleted</td></tr>
</tbody></table>

## Undo

Show hidden + protected system files in Explorer, then delete `Android`,
`System Volume Information !` and `autorun.inf` from the drive root
(clear their attributes first with `attrib -h -s` if Windows refuses).
The drive returns to normal; the junk folders may come back.

## FAQ

**Is this an antivirus?** No. It only blocks folder re-creation by name
collision and brands the drive. It does not scan or remove malware.

**Why administrator rights?** Setting System attributes on drive-root
items can require elevation; the script asks once via UAC.

**Can I change the label or icon?** Yes — edit `label =` in the script
(or in `autorun.inf` afterwards) and replace `.autorun.ico` with your own.

<a name="privacy"></a>
## Privacy

Fully offline. No network requests, no telemetry; it only writes the
three small files listed above, on the drive you run it on.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md)
for the security policy and legal disclaimer; report issues through the
repository's Issues tab.
