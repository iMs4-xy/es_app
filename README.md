# FLC ES

An offline app for Android and Windows that fills in the daily **ES** Excel form for you. Instead of clicking through cells, you type what was done into the app and it gives you the finished spreadsheet, named and ready to send to the es chat.

> **Handling note:** the information in this app are RESTRICTED, only share within squadron 

---

## Contents

- [What it does](#what-it-does)
- [How to use it](#how-to-use-it)
- [What gets filled in](#what-gets-filled-in)
- [The output file](#the-output-file)
- [Your data and privacy](#your-data-and-privacy)
- [Install](#install)
- [Troubleshooting](#troubleshooting)

---

## What it does

- Works for **FLC only**. There are no WLC inputs for now (bums)
- Runs on **Android and Windows** from one codebase (built with Flutter).
- Does not work on **IOS**, I cba 
- Works **fully offline**. No login, no account, no internet.
- Remembers your **rank and name** and fills them into every form automatically.
- Builds **one Excel file per jet**. One file can hold several servicings and jobs for that jet.
- Saves the finished `.xlsx` to your device.

## How to use it

1. **First launch:** enter your rank and name once. You can change them later in **Settings**.
2. **Home:** tap **Create ES** to start a file for a jet. Files you haven't finished appear under *In progress*, so you can have several jets open at once and come back to them.
3. **Jet screen:** enter the **tail** and **date** (the date autofills, in `DDMMYY`). The file name shows at the top and updates as you add entries.
4. **Add entries:**
   - **Add servicing** creates a servicing sheet.
   - **Add job** adds a job or a misc entry.
   - Tap any entry to edit it, or use the bin icon to delete it.
5. **Finish and save:** choose where to save the Excel file.

### Field colours

Every field is **pale red when empty** and **pale green once something is typed**. You dont need to fill every field, but you can see which fields are empty easier.

## What gets filled in

### Servicing (one PPOS sheet each)

| Section | Fields |
|---|---|
| Header | Servicing type, date, tail |
| Tradesman and timing | Start time, done by (auto-filled from your rank and name), FFF signed by, FFF/end time |
| Fuel | INT, LH WT, RH WT, CL, CFT: **SVC** and **TOTAL** each |
| Oil / misc | ENG OIL, NOSE, LH, RH, H70, LOX: **SVC** and **TOTAL** each |
| Hours and landings | AFH, EFT, JFS, LANDING, ARREST: **TOTAL** and **DIFFERENCE** each |
| Servicings | Pick from the list, fill the blanks in its wording, add open and close times |

Servicing types: BF, WAI, TR, PTR, QTR, AF, POPR, REFUELING / DEFUELING, CONFI, and OTHERS (with a box to specify).

Servicing you can pick from: JFS pneumatic, alternate landing gear/arrestor hook pneumatic, engine oil, hydraulic system A/B pneumatic, hydraulic system A/B fluid, nose tire, LH main wheel tire, RH main wheel tire, LOX, and an *Other* option for your own wording.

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

**Tradesman and supervisor are typed each time.** TMDE values are left blank, no one cares about that anyways LOL.

### Not included

Stations, armed by, arming time, and everything in the WLC columns are left empty. If WLCs are interested in something similar, please go do it yourself.

## The output file

**Name format:** `DATE - TAIL` followed by the servicings and then the jobs.

```
221225 - 641 BF, NOSE TIRE CHANGE.xlsx
221225 - 641 BF, TR.xlsx
221225 - 641 THROTTLE, CANOPY POLISH, AC WASH, NOSE TIRE CHANGE.xlsx
```

## Your data and privacy

- Rank and name, and any file you haven't finished, are stored **on the device only** and are never sent anywhere.
- The app makes no network connections.
- Clearing the app's data on the phone, or uninstalling the app, removes the saved details.

## Install

Pre-built files are on the **Releases** page of this repository.

**Android**

1. Download `FLC_ES_and.apk` to the phone.
2. Open it. If Android blocks the install, allow installs from that app (your browser or files app) and try again.
3. If Play Protect warns that the app is unknown, choose to install anyway. It isn't from the Play Store.

**Windows**

1. Download `FLC_ES_win.zip` and extract all files (right-click, **Extract All**).
2. Open the extracted folder and run `es_app.exe`. Keep it in the folder with the other files.
3. If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**.
4. If a `.dll` file is reported missing, install the Microsoft Visual C++ Redistributable and try again.


## Troubleshooting

| Problem | What to do |
|---|---|
| Android build fails mentioning `compileSdk` | Update Flutter, run `flutter clean`, then `flutter pub get`. |
| `flutter pub get` says the SDK version is too old | Run `flutter upgrade`. |
| Build stops with a "symlink" error on Windows | Turn on Developer Mode in Windows settings. |
| "Could not save the file" pop-up | Copy the full text, including the lines underneath, when reporting it. |
| A value isn't in the right box in Excel | Note the servicing or job it belongs to and report it, so the cell mapping can be checked. |
