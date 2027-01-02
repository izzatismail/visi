# Data format, version 1

Status: **Approved (2026-12-30)**, TASK-017. Used by local storage (ADR-003), the export file and the cloud backup (ADR-006). Both apps must read and write exactly this. Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**.

## library.json
UTF-8 JSON. Sample data:

```json
{
  "format": "visi-library",
  "version": 1,
  "firstYear": 2026,
  "settings": {
    "reminders": { "midMonth": true, "monthEnd": true, "firstNudge": true, "time": "20:00" },
    "widgetHidden": false
  },
  "months": [
    {
      "month": "2026-03",
      "goal": { "text": "Run 5 km without stopping", "category": "health", "result": "achieved" },
      "layout": "grid3",
      "photos": [
        { "id": "0b6c…", "file": "9f2a…", "width": 2048, "height": 1536,
          "crop": { "x": 0.5, "y": 0.42, "zoom": 1.2 } }
      ],
      "picks": { "single": "0b6c…", "grid2": ["0b6c…"], "grid3": ["0b6c…"] },
      "notes": [
        { "id": "5d11…", "date": "2026-03-12", "text": "Ran twice this week.", "created": "2026-03-12T12:04:00Z" }
      ]
    }
  ]
}
```

| Field | Rule |
|---|---|
| `version` | Whole number. Higher than the app knows: "newer version", rejected. Lower: upgraded in memory |
| `firstYear` | First year the user can open: the year Visi was first used, or that of the restored data (P4). **Approved (2027-01-02), TASK-024:** when the app opens or returns and the phone's year is before it, it is lowered to the phone's year. Nothing is done when the phone's year is before 2000, or when the data cannot be loaded. It stays within 2000 to 2200, is never made invalid for a saved month, and no saved month is lost |
| `months` | At most one entry per month, oldest first. A month with nothing in it is left out |
| `goal` | Absent when there is no goal. Category and result live inside it, so neither can exist without a goal (MON-14, D50) |
| `category` | `health`, `career`, `money`, `family`, `learning`, `travel`, `personal`, `other`, or absent |
| `result` | `achieved`, `partly`, `notYet`, or absent |
| `layout` | `single` (new months), `grid2`, `grid3` |
| `photos` | The user's order. `file` is the SHA-256 of the JPEG, 64 hex digits; the file is `photos/<file>.jpg` |
| `crop` | Centre point from 0 to 1 and zoom from 1 to 8, four decimals. Works for any tile or video shape |
| `picks` | IDs from this month's photos: up to 1, 4 and 8. A photo added while a layout has free places is added to its picks |
| `notes` | `date` lies inside the month (NOTE-4). Shown newest first, then by `created`, newest first |

Not included: whether cloud backup is on, setup done, suggestion shown, install ID, recap choices. Recap choices are not kept after the recap is left (the PRD does not ask for it). The choices for a month picture are also not kept (SAV-18), so "Save this month" does not change this format (**Approved (2026-12-30), TASK-019**, [ADR-008](decisions/ADR-008-month-picture.md)).

## Exact form
**Approved (2027-01-01), TASK-022.** Where this section is more exact than the table above, it applies. The version stays 1.

- `photos`, `picks`, `grid2`, `grid3` and `notes` are always written, as `[]` when empty. Only `goal`, `category`, `result` and `picks.single` may be absent. `null` is refused everywhere.
- `created` is `YYYY-MM-DDTHH:MM:SSZ`.
- Months are written oldest first. A file with its months in another order is accepted and sorted.
- A photo's `file` is lower-case hex.
- A photo or note `id` is 1 to 64 ASCII letters, digits or hyphens.

**Approved (2027-01-01), TASK-023.**
- `created` lies in the years 0000 to 9999.
- A photo's `width` and `height` are at least 1. A smaller one fails the "Photos" row of the checks below (rule-breaking).
- A month with nothing in it (no goal, photo or note) is left out when writing. A file that holds one is accepted, and the month is left out when it is read, whatever its layout. The checks run before that, so such a month still has to pass them.
- `firstYear`, `width` and `height` above 2,147,483,647 or below -2,147,483,648 are "damaged".
- A `version` above 9,223,372,036,854,775,807 is "damaged". Any other `version` above 1 is "newer version".
- When an app creates the first document, `firstYear` is the phone's year, brought into 2000 to 2200 if it lies outside (a year before becomes 2000, a year after becomes 2200).
- Which field-level check a file fails first, when it breaks more than one, is not specified. Each fixture breaks one.

## Strict check
**Approved (2027-01-01), TASK-023.** Both apps run this on `library.json` before anything else reads it, on an import and when loading the stored document.
When saving, an app may skip reading the stored document again in full, if it has read every byte of it and their SHA-256 equals that of a document it has already read in full without fault, or written itself, since it started. A load, a retry, an import and the first read after a start are always in full, and the checks on the changed library still run at every save.

1. **Size:** at most 33,554,432 bytes (32 MB). A larger file is "too large", whatever else is wrong with it.
2. **UTF-8:** valid UTF-8 (RFC 3629): no overlong form, no encoded surrogate, nothing above U+10FFFF. No byte order mark. No other encoding.
3. **Grammar:** exactly the JSON of RFC 8259, one object and nothing after it but white space (space, tab, line feed, carriage return). So no trailing or missing comma, no comment, no raw control character inside a string, no `NaN` or `Infinity`, no leading `+` or zero.
4. **Depth:** objects and arrays nest at most 16 deep; the outer object is 1.
5. **Repeated keys:** no object holds a key twice. Keys are compared after their escapes are read, code point by code point, with no normalisation.
6. **Half surrogates:** no string, key or value, holds an unpaired surrogate (`\ud800` to `\udfff` written as an escape without its partner).
7. **Numbers out of range:** each number is read as an IEEE 754 double, rounded to nearest. It is refused if that is infinite, or if the number has a digit other than 0 before its exponent and the double is smaller in size than 2.2250738585072014e-308 (the smallest normal double; this includes zero). `1e999`, `1e-999` and `1e-320` are refused; `0e999` and `-0` are zero and accepted.

Rules 2 to 7 are "damaged", also in a file of a newer version. Only then is the version header read (`format` and `version`): a higher `version` is "newer version", whatever other keys the file has. Unknown keys are refused after that. `version`, `firstYear`, `width` and `height` are written without a fraction or exponent; `1.0` is refused.

## Export file
`Visi-YYYY-MM-DD.zip` with `library.json` and `photos/<file>.jpg`, stored without compression, no ZIP64.

## Checks before any replacement (BAK-20)
The document rules in this table also run before every normal save (ADR-003, rule 7). The ZIP and photo-file rules run on import only.

| Check | Limit | Message group |
|---|---|---|
| Readable ZIP with only the expected entries, each once, stored, not encrypted | at most 25,000 entries | damaged |
| `library.json` size | 32 MB (33,554,432 bytes) | too large |
| One photo | 15 MB, long edge 4096 pixels, JPEG | too large or damaged |
| Whole file | 4 GB, and it must fit in free space with room to unpack | too large |
| `version` | known | newer version |
| Required fields, types, known values; unknown or repeated keys refused | | damaged |
| Reminder time | `HH:MM`, 00:00 to 23:59 | damaged |
| Crop | finite numbers; x and y 0 to 1, zoom 1 to 8 | damaged |
| Months unique, years `firstYear` to `firstYear` + 200, `firstYear` 2000 to 2200 | | rule-breaking |
| Goal | 1 to 80 characters, counted as in ADR-004; not blank; no line breaks or control characters | rule-breaking |
| Photos | at most 9 a month; IDs unique in the whole document; width and height at least 1 | rule-breaking |
| Picks | only IDs of photos in that month, none repeated within a layout, at most 1, 4 and 8 | rule-breaking |
| Notes | IDs unique in the whole document; dates in their month; `created` in the years 0000 to 9999; not blank; 1 to 500 characters, counted as in ADR-004 (plan, U3); no control characters except line breaks | rule-breaking |
| Every photo named exists, matches its SHA-256 and its stated width and height, and no extra files | | damaged |
| No photo holds GPS in EXIF, or an XMP or IPTC block | | rule-breaking |

Notes or a result in a month that has not started are accepted, because a wrong phone clock must not make a user's own backup unusable. The app still hides editing them until the month starts (MON-6).

Unknown fields are refused so that a changed format always raises `version`. **Neither platform's JSON library rejects everything needed by itself** (from memory: Swift ignores unknown keys, and both keep one of two repeated keys). So both apps first run their own strict check (above) and refuse unknown keys, against the same bad-file fixtures. Limits are far above real use: a full year is about 110 MB at most (estimate).

**Found by spike S4 (TASK-018).** iOS ImageIO writes an APP13 block holding an empty IPTC record, which the last rule above does not allow. **Approved (2026-12-30), TASK-018**: the rule stays as it is and the iOS app removes the block before the photo's SHA-256 is taken (ADR-003, P5). Also approved (ADR-003, P1): the 32 MB limit is enforced while a save is written, before the commit, and the strict check for unknown and repeated keys reads the file as a stream. The 32 MB limit for `library.json` is also unchanged; on Android a file that large was too slow to save, and could not be saved on the API 29 emulator (ADR-003).

## Cloud layout
| | Google Drive (hidden app folder) | iCloud (private database, zone `VisiBackup`) |
|---|---|---|
| Head | File `library.json`, with `appProperties`: `writer`, `revision`, `formatVersion` | Record `Head`: the same fields, saved time, and the document as an asset |
| Photo | File `<file>.jpg`, with `writer`, the install ID of the phone that uploaded it, in `appProperties` | Record `Photo`, named `<file>`, with an asset, and with `writer`, the install ID of the phone that uploaded it, as a field |
| Delete all | Delete every file in the folder, then list again to confirm it is empty | Delete the zone |

The two clouds are never read by the other platform. Moving between iPhone and Android uses the export file (BAK-6).
