# FLC ES

An offline app for Android and Windows that fills in the daily **DATE AND TAIL** Excel form for you. Instead of clicking through cells, you type what was done into the app and it gives you the finished spreadsheet, named and ready to send.

> **Handling note:** the form template and job wording come from the unit's own RESTRICTED document. Keep this repository private and share the app only with people authorised to have it.

---

## Contents

- [What it does](#what-it-does)
- [How to use it](#how-to-use-it)
- [What gets filled in](#what-gets-filled-in)
- [The output file](#the-output-file)
- [Your data and privacy](#your-data-and-privacy)
- [Install](#install)
- [Build from source](#build-from-source)
- [Project layout](#project-layout)
- [Changing the wording or template](#changing-the-wording-or-template)
- [Known limits](#known-limits)
- [Troubleshooting](#troubleshooting)

---

## What it does

- Works for **FLC only**. There are no WLC inputs.
- Runs on **Android and Windows** from one codebase (built with Flutter).
- Works **fully offline**. No login, no account, no internet.
- Remembers your **rank and name** and fills them into every form automatically.
- Builds **one Excel file per jet**. One file can hold several servicings and jobs for that jet.
- Saves the finished `.xlsx` to your device.

## How to use it

1. **First launch:** enter your rank and name once. You can change them later in **Settings**.
2. **Home:** tap **Create ES** to start a file for a jet. Files you haven't finished appear under *In progress*, so you can have several jets open at once and come back to them.
3. **Jet screen:** enter the **tail** and **date** (the date starts as today, in `DDMMYY`). The file name shows at the top and updates as you add entries.
4. **Add entries:**
   - **Add servicing** creates a servicing sheet.
   - **Add job** adds a job or a misc entry.
   - Tap any entry to edit it, or use the bin icon to delete it.
5. **Finish and save:** choose where to save the Excel file.

### Field colours

Every field is **pale red when empty** and **pale green once something is typed**. Nothing is required, and the app never blocks you or shows a warning if a field is blank.

### Times and numbers

- Times are typed in 24-hour format, for example `0830` (digits only, four characters).
- Fuel, oil and hours fields accept decimals, for example `1234.5`.
- The **H70 total** starts at `100` on every new servicing. You can change it.

## What gets filled in

### Servicing (one PPOS sheet each)

| Section | Fields |
|---|---|
| Header | Servicing type, date, tail |
| Crew and timing | Start time, done by (auto-filled from your rank and name), FFF signed by, FFF/end time |
| Fuel | INT, LH WT, RH WT, CL, CFT: **SVC** and **TOTAL** each |
| Oil / misc | ENG OIL, NOSE, LH, RH, H70, LOX: **SVC** and **TOTAL** each |
| Hours and landings | AFH, EFT, JFS, LANDING, ARREST: **TOTAL** and **DIFFERENCE** each |
| Servicings (up to 10) | Pick from the list, fill the blanks in its wording, add open and close times |

Servicing types: BF, WAI, TR, PTR, QTR, AF, POPR, REFUELING / DEFUELING, CONFI, and OTHERS (with a box to specify).

Servicing wordings you can pick from: JFS pneumatic, alternate landing gear/arrestor hook pneumatic, engine oil, hydraulic system A/B pneumatic, hydraulic system A/B fluid, nose tire, LH main wheel tire, RH main wheel tire, LOX, and an *Other* option for your own wording.

All numbers are typed by you. The app does not calculate totals or differences.

### Jobs

Pick a job and the app asks only for the blanks in its wording (next due, tradesman, supervisor, serial numbers and so on), plus open and close times.

- 30D canopy polish
- 60D EPU pellet replacement
- 50 hourly throttle grip inspection
- 370 gal tank installation and removal
- 120D aircraft wash
- ATP installation and removal
- Nose bumper pad change
- Nose tire change
- LH/RH main tire change (you choose LH or RH)
- 300 gal centreline tank installation and removal
- CFT installation/removal

Misc entries: ADDL, limitation, four defect types (found before or after flight, by the pilot or by the service maintenance crew), and a general Section 6 entry.

**Tradesman and supervisor are typed each time.** TMDE values are left blank, as in the template.

### Not included

Stations, armed by, arming time, and everything in the WLC columns are left empty.

## The output file

**Name format:** `DATE - TAIL` followed by the servicings and then the jobs.

```
221225 - 696 BF, NOSE TIRE CHANGE.xlsx
221225 - 696 BF, TR.xlsx
221225 - 696 THROTTLE, CANOPY POLISH.xlsx
```

Job names in the file name are short versions (for example `AC WASH`, `EPU PELLET R2`, `LH TIRE CHANGE`). A `/` is saved as `-`, because Windows and Android don't allow slashes in file names.

**Inside the file:**

- It uses your original template layout, with each servicing on its own sheet (PPOS 1, PPOS 2 and so on) and jobs on JOBS 1 (and JOBS 2 if there are more than ten).
- Unused sheets are removed, so the file only contains what was done.
- It is an `.xlsx`. The Excel macro from the original `.xlsm` is not included.

## Your data and privacy

- Rank and name, and any file you haven't finished, are stored **on the device only** and are never sent anywhere.
- The app makes no network connections.
- Clearing the app's data on the phone, or uninstalling the app, removes the saved details.

## Install

Pre-built files are on the **Releases** page of this repository.

**Android**

1. Download `FLC-ES.apk` to the phone.
2. Open it. If Android blocks the install, allow installs from that app (your browser or files app) and try again.
3. If Play Protect warns that the app is unknown, choose to install anyway. It isn't from the Play Store.

**Windows**

1. Download `FLC-ES-Windows.zip` and extract all files (right-click, **Extract All**).
2. Open the extracted folder and run `es_app.exe`. Keep it in the folder with the other files.
3. If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**.
4. If a `.dll` file is reported missing, install the Microsoft Visual C++ Redistributable and try again.

## Build from source

You'll need Flutter **3.41 or newer**, Visual Studio 2022 with the *Desktop development with C++* workload (for Windows), and Android Studio (for Android).

```
git clone https://github.com/YOURNAME/es_app.git
cd es_app
flutter pub get
flutter run -d windows
```

Make installable versions with:

```
flutter build apk --release        # Android: build/app/outputs/flutter-apk/app-release.apk
flutter build windows --release    # Windows: build/windows/x64/runner/Release/
```

On Windows, turn on **Developer Mode** (Settings, then Developer settings) before the first build, or Flutter stops with a symlink error. If you change dependencies, run `flutter clean` first.

## Project layout

```
lib/
  main.dart       App start and first-launch check
  screens.dart    Every screen: setup, home, jet file, servicing, job, settings
  models.dart     Data (jets, servicings, jobs) and the file-name rules
  store.dart      Saves rank, name and unfinished files on the device
  export.dart     Fills the Excel template and removes unused sheets
  theme.dart      Colours, header, buttons and the red/green fields
assets/
  template.xlsx   The Excel template (PPOS 1-8, JOBS 1-2)
  templates.json  Servicing and job wordings, split into fixed text and blanks
  logo.png        Header logo
  fonts/          Barlow fonts, bundled so the app works offline
```

## Changing the wording or template

- The wording of every servicing, job and misc entry lives in `assets/templates.json`. Each entry is the fixed text split at its blanks, with a label for each blank.
- The layout comes from `assets/template.xlsx`. The code writes to fixed cells (for example `B2` for servicing type, `G2` date, `G4` tail, `C5` to `C8` for crew and times), so changing the layout of the spreadsheet means updating `lib/export.dart` as well.
- The template contains 8 servicing sheets and 2 job sheets. To allow more, the template and the limits at the top of `export.dart` both need extending.

## Known limits

- Up to **8 servicings** per jet, **10 servicings inside each**, and **20 jobs** plus **20 misc entries** per jet.
- The output is `.xlsx`, not `.xlsm`.
- The app saves a file but has no built-in share or send button. Send the saved file as you normally would.
- Installers aren't signed, so Windows and Android show a warning on first install.

## Troubleshooting

| Problem | What to do |
|---|---|
| Android build fails mentioning `compileSdk` | Update Flutter, run `flutter clean`, then `flutter pub get`. |
| `flutter pub get` says the SDK version is too old | Run `flutter upgrade`. |
| Build stops with a "symlink" error on Windows | Turn on Developer Mode in Windows settings. |
| "Could not save the file" pop-up | Copy the full text, including the lines underneath, when reporting it. |
| A value isn't in the right box in Excel | Note the servicing or job it belongs to and report it, so the cell mapping can be checked. |
