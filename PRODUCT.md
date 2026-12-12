# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

The author and his girlfriend first: one couple, in the same room, on a date, propping one phone up. Other couples later. Each person has their own phone and login; the collection is shared.

## Product Purpose

A private photobooth app. Prop the phone, pick a delay, take a four-shot strip of the two of you, and keep each strip as an entry in a shared collection of your dates. It exists so a date leaves a keepsake that is more than another photo in the camera roll.

## Positioning

A photobooth made for people who are together: no second device to pair, no synced countdown. The strip is the keepsake and the collection of dates is what makes it last.

## Operating Context

- Used on a phone propped up a few metres away: the countdown must be readable from a distance and the shot must not fire before both people are in position.
- Taken in the moment, then looked back through later: strips are browsed and reopened as a shared record of dates.
- Place is typed, never detected. No GPS.
- Android now (Google Play); iOS and web later from the same Flutter code, free-tier services only.

## Capabilities and Constraints

- Four-shot capture session with a self-timer (5/10/15/20 s, remembered), 3 s between shots, 3-2-1 countdown per shot, white flash per shot, cancel discards the session.
- Strip presets: 2x6" 3-photo, 2x6" 4-photo, 4x6" portrait and landscape 1-photo, composed with `dart:ui` canvas.
- Four strip frames: white, black, kraft, pink. Caption prints `DD.MM.YY · PLACE` in Courier Prime.
- Rear camera default, flip to front (mirrored shots), screen kept awake while capturing.
- Result screen: date, place, frame choice, retake, save to photos.
- Camera permission is requested at runtime with a clear message when refused.
- No public product, no sign-up, no feeds: two accounts joined by a code in the full design (collection/accounts screens are specified but not yet built).

## Brand Commitments

- Name: Klippy. Tone: playful, intimate, warm, a little cheeky, nostalgic (film).
- Palette: Ink `#241C18`, Cream `#FFF6EE`, Vermilion `#E4572E`. Pantone matching to be confirmed at print.
- Wordmark and strip captions: Courier Prime (bundled, SIL OFL). The wordmark is outlined from it; never retype it.
- Logo: a photo frame that winks (one open eye, one closed, a smile); it is about the two people in the booth, not camera hardware. Masters in `brand/klippy/`.
- Warm paper tones from the strip frames rather than tech blue.

## Evidence on Hand

- Brand system and assets: `brand/klippy/` (SVG masters, exports, `guidelines.md`).
- Logo concepts and brief: `brand/concepts/`.
- Product design spec: `docs/superpowers/specs/2026-12-12-photobooth-design.md`.
- Working Flutter app for home, capture and result: `lib/`.

## Product Principles

1. The moment comes first: capture must be fast, readable from a distance and forgiving.
2. The strip is a keepsake, not content: craft it like a printed object.
3. Warm and personal over technical: the couple is the subject, not the camera.
4. Nothing is ever lost: local-first saves, clear feedback.
5. Private by default: only the two people in the booth can see their photos.

## Accessibility & Inclusion

- Countdown digits must be readable from several metres away.
- Every touch target at least 48×48 dp; system Back and font scale respected.
