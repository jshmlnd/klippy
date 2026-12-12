# Photobooth: design

Date: 2026-12-12
Status: for approval. Nothing gets built until this is approved.
Name: undecided. "Photobooth" is a placeholder.

## What this is

A private photobooth app for one couple, in the same room.

On a date, they prop the phone up, pick a delay, press the shutter, and it takes a four-shot strip of the two of them. Each strip is saved as an entry in a shared collection of their dates. Both of them open the collection on their own phones.

It is inspired by the photobooth on getangie.com, but for people who are together. There is no second device to pair and no countdown to sync.

## Why

The author wants a keepsake of the dates he goes on with his girlfriend: something the two of them make in the moment and look back through later. The strip is the keepsake. The collection is what makes it more than another photo in the camera roll.

## Who it's for

The author and his girlfriend. Two phones, two logins, one collection. Not a public product, and nothing is published for now.

## Goals

- From opening the app to a saved strip in under a minute, with the phone propped up and both people in frame.
- No strip is ever lost: saved on the phone first, uploaded when there is signal, visible on both phones.
- Any past date can be found again in seconds.
- Free to run.

## Non-goals

- Long-distance features: pairing two phones, synced countdowns, games, live drawing.
- Anything public: open sign-up, profiles, feeds, comments.
- Photo editing: filters, beauty, stickers.
- Printing, subscriptions, ads, a marketing site.
- GPS. The place is typed, not detected.
- Push notifications.

## What would make it a failure

- A strip taken with no signal is lost.
- The camera is awkward in the moment: the countdown is too small to read from a distance, or a shot fires before they are in position.
- Anyone other than the two of them can open their photos.
- It costs money to keep running.

## Constraints

- Flutter, one codebase. Android now, for Google Play. iOS and the web later, from the same code. The author knows Flutter and React, and chose Flutter.
- Development machine: Windows, with Flutter 3.50.3 / Dart 3.14.3, the Android SDK in `%LOCALAPPDATA%\Android\Sdk`, JDK 25 on PATH, and git. The project folder `E:\GitHub\photobooth-app` is empty and is not a git repo yet.
- No store accounts and no publishing for now.
- Free-tier services only, with no billing card.

## Approaches considered

| | Approach | What it trades off |
|---|---|---|
| A (chosen) | Flutter for Android, iOS and web | Dart only; the web output is heavier than a normal web page, which does not matter for a private app. The strip is composed with Flutter's own canvas, with no extra library, and comes out the same on every platform. Android builds run locally and free. |
| B | React Native with Expo | Stays in React. The strip needs a view-snapshot library on mobile and a different one on the web, so it can differ per platform. More libraries to keep in step; the web version is the weakest part. Cloud builds are limited on the free tier. |
| Dropped | A web app wrapped for the stores | The custom viewfinder with the countdown is the heart of the product and is where a wrapper is weakest. It also cannot reach the App Store the way the author wants later. |

The author chose A.

The cloud side is the same either way: Supabase's free tier, for sign-in, the list of dates and the photos. Firebase was rejected because its photo storage needs a billing plan on new projects.

## The experience

### Capture

- The collection screen has one big button. It opens the camera.
- The viewfinder fills the screen. The rear camera is the default, with a button to flip to the front. The screen does not go to sleep while the camera is open.
- Four delay choices: 5s, 10s, 15s and 20s. The last choice is remembered.
- Pressing the shutter starts the chosen delay. The countdown is drawn in digits large enough to read from a few metres away.
- When the delay ends, four shots fire on their own, three seconds apart, each with a 3-2-1 countdown. The screen flashes white on each shot, shows "Shot 2 of 4", and fills a row of four thumbnails as it goes.
- Cancel stops the sequence at any point and discards any shots already taken.
- After the fourth shot, the result screen opens.

### Result

- Shows the finished strip in the selected frame.
- Four frames: white (default), black, kraft, pink. The last choice is remembered.
- Three fields: date (today by default), place, and a note of a line or two.
- The strip's bottom margin prints the date and place, for example `14.03.26 · LA PLAYA`. With no place, it prints the date alone.
- Buttons: Save to collection (primary), Save to photos, Retake. Retake goes back to the camera with the same delay.

### Collection

- A list of entries, newest first, grouped by month and year.
- Each row shows a small strip thumbnail, the date, the place and the start of the note.
- Opening an entry shows the strip (it can be pinched to zoom), the full date, the place and the note, with Save to photos, Share, Edit and Delete. Edit covers the date, the place, the note and the frame. Delete asks for confirmation.
- Pull down to refresh.
- Settings, reached from the collection screen, has Export everything. It saves every entry as one image in the phone's gallery: the framed strip with the date and place, and the note printed under them. It shows progress while it works, and entries still waiting to upload are included.
- When empty: "No dates yet. Tap + to take your first strip."

### Accounts

- Two accounts, one for each person, made once by the author in the Supabase dashboard (Authentication, Users). The app has no sign-up screen, and open sign-up is switched off in the project, so nobody else can create an account.
- The app never depends on email. Supabase's built-in mailer only delivers to the project owner's own address, so email confirmation is off and there is no "forgot password" email.
- In the app: sign in with email and password, stay signed in, and Sign out in Settings.
- First sign-in: one of them taps "Create our space" and gets a six-character code, shown in Settings. The other taps "Join with a code" and enters it. The code only links the second account to the space once. After that, signing in on any phone is enough.
- A forgotten password is reset by the author in the Supabase dashboard.

## Calls I made that the author has not confirmed

These are my proposals. Say if any is wrong.

- The delay runs once, before the first shot. The gaps between shots are three seconds each.
- The rear camera is the default. Front-camera shots are mirrored, so they match what was seen in the viewfinder.
- The frame is chosen after the shots, on the result screen, not before.
- Retake means the whole strip. There is no single-shot retake in the first version.
- The place is typed. The app does not read the phone's location.
- Each person has a separate login, joined by a code, rather than one shared login.
- The accounts are made in the Supabase dashboard, and the app has no sign-up. There is no password-reset email, because the built-in mailer cannot reach the second person.
- An entry can be edited and deleted by either person, and the frame can be changed after saving.
- Export saves images to the phone's gallery, one per entry, with the note printed under the caption so the images lose nothing. The author asked for images, not a zip.
- The free tier is budgeted for about 900 strips.
- No sound. The countdown is visual.

## Data and security

Supabase, on the free tier.

Tables:

- `couples`: id, invite code, created at.
- `couple_members`: couple id, user id, joined at. One row per person.
- `entries`: id, couple id, created by, date, place, note, frame, image path, created at, updated at.

Storage: a private bucket with two files per entry. A frameless master at `{couple_id}/{entry_id}.jpg` holds the four shots stacked, with no frame and no caption. A small thumbnail at `{couple_id}/{entry_id}_thumb.jpg` is used by the list. The framed, captioned strip is drawn on the phone from the master whenever it is shown full size, saved to photos or shared. That keeps the printed caption in step with the entry when the date or place is edited, and lets the frame be changed after saving.

Rules:

- Row-level security on every table and on the bucket. Only members of that couple can read or write its entries and its photos.
- No public photo links. The app fetches images as the signed-in user.
- Joining by code goes through a database function, so a non-member cannot list the couples.
- The entry id is created on the phone, so a retried upload never makes a duplicate.

Free-tier limits, checked against Supabase's pricing on 2026-12-12:

- 1 GB of file storage. A master strip is budgeted at 1 MB or less and a thumbnail at about 50 KB, so the free tier holds roughly 900 strips. When it is full, uploads fail and the entry stays marked "waiting to upload" with the error shown. The way out is to export, then move to a paid plan or a fresh project.
- 5 GB of download traffic a month, far more than two people need.
- A free project is paused after a week with no requests. A free scheduled ping to the project keeps it awake.

## Saving and syncing

- Save to collection writes the strip image and the entry to the phone first, then uploads. The entry shows in the list straight away, with a small "waiting to upload" mark until it is through.
- Uploads are retried when the app opens, when the connection comes back, and after each new save.
- The list reads from a local copy first, so it opens instantly and works with no signal, then refreshes from the server.
- If both people edit the same entry, the last save wins.

## Technical shape

- Flutter 3.50.3, Dart 3.14.3, Material 3.
- Packages, with current versions to be checked by the builder:
  - `camera`, for the viewfinder and capture.
  - `supabase_flutter`, for auth, database and storage.
  - a save-to-gallery plugin and `share_plus`.
  - `path_provider`, for local files.
  - a small local store for the cached list and the upload queue. The builder chooses it.
- The strip is drawn with `dart:ui`'s canvas, with no extra dependency. Each shot is centre-cropped to 4:3. The master is at least 1080 px wide (1200 if the size budget allows), saved as JPEG at a quality that keeps it under 1 MB. The builder tunes the size and quality to meet that budget.
- Frames are a small table of colours: background, caption colour.
- The caption uses a bundled font, so it looks the same on every platform.
- Android: camera permission requested at runtime, with a clear message if refused. Saving to the gallery uses MediaStore and needs no permission on Android 10 and later.
- No Android-only shortcuts in the app code, so iOS and the web come from the same code later.

Testing:

- Unit tests for the strip layout and for the upload queue (a pending entry uploads once, and a retry does not duplicate it).
- A widget test for the countdown: four shots at the right times, and Cancel stops the sequence.
- On the author's real Android phone, by hand: timer accuracy, reading the countdown from a distance, low light, and saving with no signal then uploading later. The builder hands over a debug APK and a short checklist. The author installs it and reports what he sees.

## Not in the first version

Sound cues, single-shot retake, location detection, live sync between the two phones, "on this day" reminders, video, and the iOS and web builds.

## Left to the builder

- The app name and icon.
- Exact strip pixel sizes, the caption font, and the frame colours' final values.
- Which local store to use, and the retry mechanics.
- Package versions, and whether the Android build accepts JDK 25 on this machine.
- Screen polish, empty states and error messages.

## When the build starts

This document moves to `E:\GitHub\photobooth-app\docs\superpowers\specs\2026-12-12-photobooth-design.md`, the folder becomes a git repo, and `.superpowers/` and build output are git-ignored. The Supabase project is created under the author's own account; he signs in when the builder asks, and an existing project is used if he has one.
