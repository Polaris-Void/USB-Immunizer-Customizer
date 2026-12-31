<div align="center">

# USB-Immunizer-Customizer

**Stop junk folders from reappearing on your USB drive — and give the drive its own icon and label.**

Phones keep recreating an `Android` folder on flash drives. This script pre-creates that name as a hidden, system-attributed **file**, so the folder can no longer be created — and writes an `autorun.inf` that brands the drive with a custom icon and the label “Files”. It does **not** block the real `System Volume Information` folder: Windows creates that folder itself, and the script only hides it if it is already there.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#privacy)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#privacy)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#requirements)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

**Direct download (V6):** [USB-Immunizer-Customizer.zip](https://github.com/Polaris-Void/USB-Immunizer-Customizer/releases/download/V6/USB-Immunizer-Customizer.zip)

English | [فارسی](README.FA.md)

</div>

---


## How the immunization works

A folder cannot be created where a file with the same name already exists.
The script exploits that, in the folder it is run from (the root of your
USB drive):

1. Creates an empty **file** named `Android`
2. Writes `autorun.inf` pointing at `.autorun.ico` with the label `Files`
3. Marks both **Hidden + System** (`attrib +h +s`), so they stay
   invisible in normal Explorer use — and hides `System Volume Information`,
   `.autorun.ico` / `autorun.ico` and `.cm0013` too, if present

Each step is checked and reported (`[ OK ]` / `[FAIL]`); the final message
only claims success if every core step succeeded. Re-running it is safe:
it first clears the attributes of its own files so they can be refreshed.
A non-empty existing `Android` file, or an `autorun.inf` that is not
exactly the three lines this script writes, is never silently
overwritten — all questions are asked before anything changes, and a
`.bak` backup copy is kept. Symlinks/junctions/hardlinks named `Android`
or `autorun.inf` — including broken symlinks, when PowerShell is
available to detect them (if PowerShell is blocked or missing, the
batch fallback cannot see a broken symlink) — are refused outright, so
a write never goes through a link to its target; the optional items
below are likewise skipped, never followed, when they are links. (Older versions also created a file named
`System Volume Information !`; it blocked nothing, so it is no longer
created — delete it manually if an older run left one behind.)

> ⚠️ **Run it from the root of the USB drive** (copy the
> `USB-Immunizer-Customizer` folder contents there first). It acts on the
> folder it lives in — run it in the wrong place and you immunize that
> folder instead. The script warns and asks before continuing if it is
> not at a drive root, if the drive does not look removable, or if
> `.autorun.ico` is missing next to it, and always asks for a final
> confirmation before changing anything. No administrator rights are
> requested — writing to your own removable drive does not need them.
> A folder named `autorun.inf` or `.autorun.ico` is likewise refused up front instead of failing late or claiming success without an icon. Note it does **not** delete or hide an existing real `Android` folder:
> it stops with an error instead. Delete that folder yourself first,
> then run the script so the placeholder file can take its name.

## Features

- Blocks re-creation of the `Android` junk folder on the drive
- Custom drive icon (`.autorun.ico`, included) and label via `autorun.inf`
- Everything it creates is Hidden + System — invisible in daily use
- Honest per-step `[ OK ]` / `[FAIL]` reporting (optional hiding failures
  are `[WARN]`, never silent); warnings if run away from a removable
  drive root or without `.autorun.ico`, and a final confirmation always
- Never silently overwrites a non-empty `Android` file or a foreign
  `autorun.inf` — confirmation plus a `.bak` backup first
- Idempotent: safe to re-run after formatting or icon changes
- No administrator rights requested; batch plus built-in PowerShell only to detect the drive type and links and to compare `autorun.inf` exactly; fully offline, nothing to install
- Exit codes: `0` success, `1` error/refusal or a failed core step (including a failed backup), `2` cancelled (no changes made)
- The final confirmation names every item that will change, including the optional `System Volume Information`, `autorun.ico`, `.autorun.ico` and `.cm0013`

<a name="requirements"></a>
## Requirements

Windows 10/11 with PowerShell (built in), standard user rights (no elevation is requested).
Keep `.autorun.ico` next to the script — the icon path in `autorun.inf`
is relative to the drive root.

## Usage

1. Copy `USB-Immunizer-Customizer.bat` **and** `.autorun.ico` to the root
   of the USB drive.
2. Delete any existing real `Android` folder on the drive.
3. Double-click the script, read any warnings, and confirm with `Y`.
4. Eject and re-insert the drive: it appears with the custom icon and the
   label “Files”, and the `Android` folder stays gone. (`System Volume
   Information` may still appear — Windows owns that folder; the script
   only hides it when present.)

## Exactly what changes

<table width="100%">
<thead><tr><th align="left">Item</th><th align="left">Effect</th></tr></thead>
<tbody>
<tr><td align="left"><code>Android</code></td><td align="left">Created as an empty Hidden+System <strong>file</strong> (blocks the folder)</td></tr>
<tr><td align="left"><code>autorun.inf</code></td><td align="left">Written: icon <code>.autorun.ico</code>, label <code>Files</code>; then Hidden+System. A foreign existing <code>autorun.inf</code> is only overwritten after confirmation, with a <code>.bak</code> backup</td></tr>
<tr><td align="left"><code>System Volume Information</code>, icon files, <code>.cm0013</code></td><td align="left">Hidden+System attributes applied if present</td></tr>
<tr><td align="left">Your other files</td><td align="left">Untouched — nothing is deleted</td></tr>
</tbody></table>

## Undo

Show hidden + protected system files in Explorer, then delete `Android`
and `autorun.inf` from the drive root (clear their attributes first with
`attrib -h -s` if Windows refuses). To un-hide the optional items again,
clear their attributes the same way: `attrib -h -s` on
`System Volume Information`, `autorun.ico`, `.autorun.ico` and `.cm0013`
(whichever are present). Delete any leftover
`System Volume Information !` file or `.bak` backups from older runs too.
The drive returns to normal; the `Android` folder may come back.

## FAQ

**Is this an antivirus?** No. It only blocks `Android` folder re-creation
by name collision and brands the drive. It does not scan or remove
malware, and it does not block the real `System Volume Information`
folder — Windows creates that one itself.

**Why no administrator rights?** Writing to the root of your own
removable drive and setting attributes on your own files does not need
elevation, so the script never asks for it (older versions did, which
blocked locked-down machines for no reason). If a step ever fails for
permission reasons it is reported as `[FAIL]`; only then consider
running it as administrator yourself.

**Can I change the label or icon?** Yes — edit `label =` in the script
and replace `.autorun.ico` with your own. Editing the label only in
`autorun.inf` works until the next run: the file then no longer matches
what the script writes, so it is treated as foreign — you are asked
first, a `.bak` backup is kept, and the label returns to the script's.

<a name="privacy"></a>
## Privacy

Fully offline. No network requests, no telemetry; it only writes the
two small files listed above (plus a `.bak` backup if you confirm
overwriting an existing file), on the drive you run it on.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md)
for the security policy and legal disclaimer; report issues through the
repository's Issues tab.
