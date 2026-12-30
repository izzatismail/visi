# ADR-006: Backup, export file, restore and deletion

Status: **Approved (2026-12-30)**, TASK-017. **Security-sensitive.** Sources: [research log](../RESEARCH-LOG.md). Format and limits: [DATA-FORMAT.md](../DATA-FORMAT.md). Text added by TASK-018 is not covered by that approval; changes it proposes are marked **Proposed (TASK-018)**.

## Decision

### 1. Android's own backup (BAK-3)
Keep `allowBackup="true"` and set the rules. Setting it to `false` is not enough: Google says that on some makers' phones it stops cloud backup but not transfer, so on others it may stop both.

| Android version | File | Cloud backup | Phone-to-phone |
|---|---|---|---|
| 12 and later | `data_extraction_rules.xml` | every domain excluded | `library/` and app state included |
| 10 and 11 | `backup_rules.xml` | nothing, because each include carries `requireFlags="deviceToDeviceTransfer"` | `library/` and app state included |

The sample files today have an empty cloud section. By Google's description of the defaults, that leaves cloud backup **on for everything** (Inferred; not run). This is fixed in the first build task, before any data exists. Transfer is limited to 2 GB by Android (R4), roughly 18 full years.

Transfer from Android to iPhone (Android 16 QPR2 and later) is not used. The export file does that job.

**Spike S5 results (TASK-018).** Run 2026-12-30 on API 29, 30 and 37 emulators with sample data and no account signed in. **No real phone and no phone-to-phone transfer.** The cloud was a local test transport, not Google's.

| | API 29 | API 30 | API 37 |
|---|---|---|---|
| These rules: cloud backup copies nothing | Yes (simulated) | Yes (simulated) | Yes (simulated) |
| These rules: transfer sends only `library/` and `state/` | Yes (stored archive listed) | Yes (restored) | Yes (restored by a receiver without rules) |
| A receiver with the same rules gets the files | Not shown (restore failed, also in the control) | Yes | Not shown (restored nothing) |

- **The starter's sample rules send every tested file to the simulated cloud** on all three. B01 must replace them before any real data exists.
- On these results no custom backup agent is needed.
- On API 37, a restore on the same device applies the receiver's **cloud** rules, which exclude everything. Android source read for the spike says the transfer rules apply on a phone set up by transfer. That is **read, not run**.
- **A real transfer between two phones (Android 12 or later) is unverified** and must be checked before release. Also not tried: API 31 to 36, Samsung or other makers' transfer tools, the 2 GB limit.
- **Proposed (TASK-018), awaiting user approval** (P11): before release, also check with a test Google account that Google's cloud backup receives nothing. A failed two-phone transfer blocks release and reopens the custom backup agent.

### 2. Cloud backup
| | Android | iOS |
|---|---|---|
| Place | Google Drive hidden app folder, scope `drive.appdata` | iCloud, CloudKit private database, own zone |
| Permission | Google Identity `AuthorizationClient` | The phone's iCloud account |
| Transport | HTTPS calls to the Drive REST API with the platform's own client | CloudKit framework |
| Background | WorkManager, when any network is available | When leaving the app, plus a background task |
| Library | `play-services-auth` 22.0.0 | none |

**What the app remembers** in its state file: backup on or off, the cloud account, the head's ID and the last head revision this phone read or wrote. The account is an opaque ID, never an email: iCloud's user record ID, or Drive's `permissionId`, which our narrow scope may read (R29). While backup is off, only the copy's account is kept, for deletion checks (section 7).

**Before any upload,** the app stops and asks if one of these is true. Nothing is uploaded, changed or deleted until the user chooses.

| Found | Asks |
|---|---|
| A copy exists and backup is just being turned on (BAK-17) | Restore it, or replace it |
| Another phone wrote the copy last, or its format is newer (BAK-19) | Restore it (not if newer), or replace it |
| **The copy is gone**, though backup is on and this phone knows one existed. This includes CloudKit's "user deleted zone" error | Back up again, or turn backup off |
| **The account is different** from the remembered one, while backup is on | Use this account, or turn backup off. If that account holds a copy, then also restore or replace |
| The app has no user data (BAK-18) | Never uploads by itself. If a copy exists, restore or replace |
| The local document is unreadable (ADR-003) | No upload. The screen says backup is stopped until the data loads |

Signed out, no network and full storage are failures, not questions: the backup shows "failed" (BAK-26) and tries again later. The "gone" and "different account" states were decided by the user (plan, U8). The PRD covers them (BAK-30, BAK-31). They still need drawing and wording (DT1).

**Protocol, the same on both:**
1. Take **one snapshot** of the document. The whole run uses it; later edits go into the next run. Photo files it names are not cleaned up meanwhile.
2. Read the head and make the checks above.
3. List the cloud photos. Upload those the snapshot needs and the cloud lacks.
4. On Drive, read the head again immediately before writing. If its ID, writer or revision changed since step 2, or a new head appeared, stop and ask, as in the table above. Then write the head (the snapshot, writer, new revision). **This is the commit point.**
5. **List again.** Every photo in the snapshot must be there with the right size, and the head must still be ours. Only then is success recorded and shown. If a photo is missing, the run is repeated from step 3; after three tries it is a failure.
6. Remove cloud photos that the current head does not name **and** that were uploaded more than 24 hours ago by the server's clock. The head is read again just before; if it is not ours, nothing is removed.

**The head**
- iCloud: one record with a fixed name. CloudKit refuses the write in step 4 if the record changed since it was read (R8).
- Drive: a file **addressed by its ID**, not its name, because Drive allows two files with one name. The ID is asked for in advance, so a repeated create cannot make a second file. If more than one head is found: all written by this phone, the newest by server time is kept and the others removed; otherwise it counts as "another phone wrote the copy last". Restore offers the newest. Replace writes to it, then removes the others.

**Remaining race, stated plainly.** We found no conditional write for Drive. The second read in step 4 catches a change made during a long photo upload, but not one made between that read and the write. Two Android phones on one account that write the head within the same few seconds can both pass, and the later one wins without a question. The other phone sees this at its next backup and asks, but the overwritten cloud copy is gone; its data is still on the phone that wrote it. On both platforms a clean-up can cross with another phone's upload in the same seconds and remove a photo the new copy needs. The next backup lists the photos again and repairs it; a restore made before that fails safely and changes nothing (BAK-11).

A deleted photo therefore stays in the cloud until the first backup at least 24 hours after it was uploaded.

**Install ID** (BAK-19): random, and must never reach another phone.
- Android: a file in the no-backup folder. iOS: a Keychain item marked "this device only", which Apple says does not move to a new device (R26). A file with the "exclude from backup" mark is not used, because that mark can be lost when a file is replaced.
- A new ID is made whenever the item or the state file is missing.
- "Backup is on" does travel. So a new phone that got its data by transfer or device backup sees "another phone saved the backup last" and asks.

**When it runs:** about a minute after a change, or when the app is left. Any connection is used, including mobile data. Only new photos are sent.

**Protection:** CloudKit text fields use encrypted values; assets are encrypted by default (R9). Drive data is protected by the user's Google account, not by Visi.

### 3. Drive access and "keep the copy" (BAK-14, BAK-28)
Google's page says the hidden folder is deleted when the user "uninstalls your app from their My Drive". It does not say what happens when Visi withdraws its own access. If that also deletes the folder, "Disconnect and keep the copy" would destroy the copy.

Spike S6 tests this with a test account. **If the copy does not survive**, Android uses the `drive.file` scope and a visible "Visi backup" folder instead. Both scopes are non-sensitive (R6). The visible folder can be edited or deleted by hand, which is why it is second choice.

### 4. Google Cloud project
Made and owned by the user. An Android client has **no secret**, so nothing secret is in the app or repo.

- **Cost:** no billing account is linked, and the paid "Scaled Tier" is never joined. Google states that the Standard Tier never produces charges; over its limits, requests are slowed or refused, not billed (R7).
- **Public email:** Google shows a "user support email" to everyone on the permission screen. It must be the address of the signed-in account or of a Google Group that account manages (R27). The user chose a separate Visi address on their own domain, forwarded to them, with its own Google Account (plan, U10). That account must own or edit the Google project. The address is not written in this repo: it is entered only in Google's console, and nothing in the app or build needs it.
- **Testing status:** up to 100 named test users, and their permission **ends after 7 days** (R27). Good enough to build with; it cannot prove that backup keeps working for weeks.
- **Production status** needs a home page and a privacy policy on a domain the user owns, verified in Search Console by an owner or editor of the project (R27, R35). This is needed before anyone outside the test list uses backup, and it depends on launch blocker LB-1.
- **Play Console:** the app must exist there to get the certificate fingerprint of the Play-signed app, which needs its own OAuth client. Uploading the first build fixes the app ID.

### 5. Export file
A plain `.zip` holding `library.json` and `photos/`. People can open it on a computer, which suits a safety net. No password (D27); S21 warns first (BAK-9).
- Android: `java.util.zip.ZipFile`. iOS has no public ZIP reader, so it uses ZIPFoundation 0.9.21. Both read the file's central directory, so both see the same list of entries (from memory, unverified; a fixture checks it). ZIPFoundation is used entry by entry, never its "unzip to folder" call, which had a path-escape flaw before 0.9.18 (R11).

### Damaged or missing photos on this phone
Checked before an export and before a backup:
- **Export:** every photo's content is checked. If one is damaged or missing, the export stops, makes no file, and names the month and the photo's position, for example "Photo 3 in March can't be read". The user can remove it (S05 and S10 already offer this) and try again.
- **Backup:** the same, unless the cloud already holds that photo, because the copy is then still complete.
- Visi **never leaves a photo out silently**. The user decided this (plan, U9). The PRD covers it (BAK-32, BAK-33). It still needs wording (DT1).

### 6. Restore: treat every file as hostile (BAK-11, BAK-20, BAK-21)
Cloud and file restores use the same steps:
1. Stop a running backup and wait for it to end. Copy into a **private staging folder** that no backup copies, stopping at the size limit. Not the cache or temporary folder, which the system may empty half-way. It is emptied at start and after every restore.
2. Accept only `library.json` and `photos/<64 hex digits>.jpg`, stored without compression or encryption, and no more entries than the limit. Any other name, a duplicate, or an extra or missing photo rejects the file. Names from the file are **never** used as paths; Visi builds its own.
3. Count real bytes while reading; do not trust the sizes the file states.
4. Check the JSON strictly (no unknown or repeated keys), the version, then every rule in DATA-FORMAT.md.
5. Check each photo: SHA-256, JPEG type, pixel limits before decoding, real size equal to the stated size, and **no location metadata** (PHO-11).
6. Move photos in, then replace `library.json`. Until then nothing has changed.
7. Rebuild reminders and widgets. Backup stays as it was; a widget that was hidden stays hidden (BAK-29).

An export is checked by the same code before it is handed over, so Visi cannot make a file it would refuse.

### 7. Delete all (BAK-12, BAK-13, BAK-16, BAK-22 to BAK-24)
**The copy's account.** The app keeps one opaque account ID saying where this phone's cloud copy is. It is set just before the first upload to an account, and when a cloud copy is restored. It stays after backup is turned off with "keep", after Disconnect with "keep", and after "Turn off" because the account is different. While backup is off it is used **only to check deletions**, never for the checks before an upload in section 2. **After "Use this account", the copy in the earlier account is left there and Visi can no longer delete it.**

**Order of Delete all:** stop a running backup and wait for it to end → if the cloud copy is to be deleted, save a **deletion request** holding the copy's account → turn backup off → delete the cloud copy if chosen → cancel reminders → empty the document → remove photos, thumbnails, staging and temporary files and widget data → clear the copy's account, unless a deletion request is waiting → new install ID → S02. If cloud deletion fails, local deletion still completes and S22 shows the failure with Retry (BAK-24). "Turn off and delete" (BAK-14) and "Disconnect and delete" (BAK-28) save the request in the same way, before backup is turned off or access is withdrawn.

**Before any cloud deletion, first try or retry,** the current account must be the one in the deletion request. If it is not, nothing in the cloud is deleted, and the app says that the copy is in another account and was not deleted (BAK-24). After a Disconnect, Android must ask for Drive permission again first. If the user refuses, the deletion has failed. If they pick another account, nothing is deleted. Access given only for the deletion is withdrawn again afterwards.

**If the app knows of no cloud copy,** because no upload was started and none was restored on this phone, or it was already deleted, Delete all does not ask the cloud question and touches nothing in the cloud. It says that a copy made on another phone or before a reinstall is not deleted. Visi never looks for a copy in the current account to delete it, because it could belong to someone else.

**The deletion.** The request also holds this phone's install ID, because Delete all makes a new one. Every photo in the cloud carries the install ID of the phone that uploaded it. The head and the list of photos are read first, and the head's ID and revision, or "no head", are added to the request.

**Another phone's copy.** If the head was written by another phone, or another phone uploaded a photo in the last 24 hours by the server's clock, nothing is deleted yet. The app says that another phone uses this backup and asks "Keep it" (preselected) or "Delete it anyway". "Keep it" ends the request. "Delete it anyway" covers only what was found: if the head changes after that, the app asks again. During Delete all, the data on this phone is deleted without waiting for this answer, and S22 shows the question.

Then the head is deleted first and the photos after it, so a half-deleted copy is never offered for restore. The head is read again before each group of photos; if a new one has appeared, the deletion stops and the app says the copy has changed. On iCloud the head is read again just before the whole zone is deleted at once. **If there is no head,** for example after a first backup that stopped half-way, the photos are deleted under the same rules. An account with nothing in it counts as deleted.

**Remaining race:** another phone that starts or finishes a backup within the same few seconds can still lose files in the cloud. Its own data is not touched, and its next backup repairs the copy or asks.

**A deletion that failed** stays as a waiting request.
- It is tried again **only when the user taps Retry**, never by itself, also after the app was stopped half-way.
- If the request holds a revision and the cloud now has a head with a different one, nothing is deleted and the user is told the copy has changed. The same applies if the request says "no head" and the cloud now has one. If the head is already gone, or there never was one, the remaining files are removed. If the cloud could not be read before, for example with no network, nothing had been deleted, and Retry starts from the beginning.
- Backup cannot be turned on until the retry has succeeded or the user has cancelled it. So a later, wanted copy can never be deleted by an old request.
- Every retry makes the "another phone's copy" check again, unless the user already chose "Delete it anyway" and the head has not changed.

**What is forgotten, and when**

| Event | Head ID and revision | The copy's account |
|---|---|---|
| Backup turned off or disconnected, copy kept | cleared | kept, for deletion checks only |
| "Turn off" because the account is different | cleared | kept: the earlier account |
| "Turn off" because the copy is gone | cleared | cleared |
| Cloud deletion succeeded | cleared | cleared |
| Delete all with "Keep it" | cleared | cleared (BAK-22) |
| "Use this account" | replaced at the next successful backup or restore | replaced just before the first upload, or at a restore |
| Deletion failed | kept in the waiting request only | kept in the waiting request only |
| Waiting deletion cancelled | cleared | kept, unless Delete all already ran |

Turning backup on later always starts fresh: it never reports "the copy is gone" or "different account", and an existing copy leads to the question in BAK-17.

### 8. Logs and crash reports (PRI-2, PRI-3)
No crash or analytics library. Google and Apple collect their own crash reports, and those include exception messages. JSON errors can quote the text being read, so every read and parse error is replaced with a fixed code before it leaves the data layer. A test throws on sample text and checks the message. Release builds write no content to the log.

## Threats considered

| Threat | Answer |
|---|---|
| Crafted export file escapes the folder, or is a "zip bomb" | Section 6, steps 1 to 5 |
| Crafted image attacks the decoder | Size and type checks, system decoders kept current by OS updates. Remaining risk accepted |
| Another app reads data or starts part of Visi | Private storage. A check compares every reachable component in the built app, including those added by libraries, with an approved list. Months from outside are validated (ADR-007). `FileProvider` shares single temporary files; immutable pending intents |
| Lost or stolen Google token | Short-lived, held in memory, never logged or stored by Visi |
| Another phone's or account's copy overwritten or deleted | Section 2 checks; bound deletions in section 7. The remaining race is stated in section 2 |
| A broken phone replaces a good cloud copy | Unreadable data blocks upload (ADR-003); damaged photos stop the backup |
| Someone reads the export file | User is warned (BAK-9). Accepted (D27) |

## Alternatives

| Option | Why not |
|---|---|
| iCloud Documents folder | Files sync when iOS decides; the app cannot tell reliably that a backup finished or refuse a clash, which BAK-19 and BAK-26 need |
| Google's Java client library for Drive | Large; Visi needs about six calls |
| One ZIP uploaded each time | Simple, but every small edit would resend up to hundreds of MB |
| Own ZIP reader on iOS | No dependency, but hand-written parsing of untrusted files is the riskier choice |
| Encrypting the cloud copy with a Visi password | A forgotten password loses everything; not in the PRD |

## Consequences
- iCloud needs the paid Apple Developer Program even for testing (R10). Drive backup needs Google Play services on the phone, and a live privacy policy before public use.
- App IDs are registered with Apple by the first run on a real iPhone or the first App Group, and are fixed for good by the iCloud container and the first Play upload.
