---
name: Klippy
description: A private photobooth that keeps a couple's dates as paper strips.
colors:
  cream: "#FFF6EE"
  paper: "#FFFDF8"
  ink: "#241C18"
  vermilion: "#E4572E"
  kraft: "#C9A97E"
  blush: "#F6C9D4"
typography:
  display:
    fontFamily: "CourierPrime"
    fontSize: "30px"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "1px"
  hand:
    fontFamily: "Caveat"
    fontSize: "22px"
    fontWeight: 400
    lineHeight: 1.2
  body:
    fontFamily: "CourierPrime"
    fontSize: "15px"
    fontWeight: 400
    lineHeight: 1.35
  label:
    fontFamily: "CourierPrime"
    fontSize: "12px"
    fontWeight: 700
    letterSpacing: "1.6px"
rounded:
  paper: "3px"
  control: "4px"
  dock: "20px"
spacing:
  page: "20px"
  card: "16px"
  tight: "8px"
components:
  button-primary:
    backgroundColor: "{colors.vermilion}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
  button-ghost:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.control}"
    padding: "12px 16px"
  stamp-label:
    backgroundColor: "{colors.cream}"
    textColor: "{colors.ink}"
    rounded: "{rounded.paper}"
    padding: "5px 10px"
---

# Design System: Klippy

## Overview

**Creative North Star: "The Keepsake Album"**

Klippy is a couple's paper album, not a camera utility. Every screen is a page: the home page is the album cover, the capture screen is a photo taped into the book, the result is the strip pasted in with corners and captioned in ink. The interface is warm, intimate and a little cheeky, and it never pretends to be a technical instrument.

The system is built from two voices and one material. Courier Prime is the typewriter voice: dates, labels, buttons, every control. Caveat is the human voice, reserved for the live moment: the giant countdown, the handwritten captions. The material is paper on paper: cream ground, white prints, kraft tape, rubber-stamp rules and soft offset shadows.

**Key Characteristics:**
- Paper objects, not floating surfaces: corners, tape, stamps, perforations.
- Ink on cream, one vermilion stamp that always means "press this" or "this is live".
- Typewriter for what the app says, handwriting for what the people feel.
- Depth from offset paper shadows, never from glow.
- Motion is physical: pages turn, prints drop, stamps press, photos develop.

## Colors

Warm paper and dark ink, with one loud stamp.

### Primary
- **Vermilion Stamp** (#E4572E): the primary action, the live selection, the ink mark of a moment (shutter seal, save stamp, selected delay). It is used sparingly; its rarity is what makes it read as a stamp.

### Secondary
- **Kraft Tape** (#C9A97E): tape strips, photo corners, secondary paper. It is a material, not a text colour.

### Tertiary
- **Blush Paper** (#F6C9D4): error paper and the fourth strip frame; a soft pink that belongs to the strip's own paper family.

### Neutral
- **Cream Page** (#FFF6EE): the app ground, the page the album is made of.
- **Print White** (#FFFDF8): photos, cards and the capture mat; one step brighter than the page.
- **Ink** (#241C18): all text, borders, stamps and the dark booth ground.

### Named Rules
**The Ink-Not-Grey Rule.** Secondary text is ink at reduced alpha, never neutral grey. A grey on this page belongs to no material.

**The Red Means Press Rule.** Vermilion appears only on something actionable, selected or freshly marked. If it is decoration, it is wrong.

## Typography

**Display Font:** Courier Prime (typewriter)
**Body Font:** Courier Prime
**Hand Font:** Caveat

**Character:** A typewriter and a human hand. The typewriter makes the app feel printed and kept; the hand makes it feel made in the moment. No third face.

### Hierarchy
- **Display** (700, 30 px, 1): the Klippy title and screen titles.
- **Title** (700, 19–22 px, 1.1): the primary button label and section leads.
- **Body** (400, 15 px, 1.35): explanatory text and dialog copy.
- **Label** (700, 11–13 px, 1.6 px tracking, uppercase): stamps, chips, dates and small metadata.
- **Hand** (400–700, 20–44 px): countdown numerals, captions and the small human asides.

### Named Rules
**The One Hand Rule.** Caveat is only for the live moment and the human aside. Every control, label and date is Courier Prime.

## Layout

One column, phone first, with a 20 px page margin and 8/12/16/20 px rhythm. Home is a cover: header, one centered note, one full-width action, a stamp footer. Capture is a full-bleed booth: the viewfinder sits on the dark ground as a taped print, controls live in a bottom paper dock, and the layout stays usable in landscape by scrolling presets and wrapping delays. Result is a page: header, the strip centered in its remaining height, then the frame swatches, date, place line and actions stacked below. The dock's rounded top corners and the page's square paper corners are the two shape poles.

## Elevation & Depth

Paper is lifted, never glowing. Depth comes from soft offset shadows in ink at low alpha, always with a downward offset, so a card reads as pasted slightly above the page. The dark booth uses deeper black shadows to lift the print off the dark ground. No shadow exists without a physical reason: a sheet of paper, a print, a dock over the viewfinder.

### Shadow Vocabulary
- **Pasted card** (`0 4px 9px rgba(36,28,24,0.16)` plus `2px 4px` offset): paper cards and notes.
- **Photo on the booth** (`3px 6px 18px rgba(0,0,0,0.55)`): the capture print on the dark ground.
- **Pressed control** (`1px 3px 6px rgba(36,28,24,0.18)`): buttons and chips; removed while pressed.

### Named Rules
**The Paste-It Rule.** If an element is not the page itself, it is pasted onto the page: it gets a paper edge and a shadow. Nothing floats.

## Shapes

Near-square paper (3 px) for cards, notes and stamps; 4 px for controls; a 20 px rounded top for the capture dock; circles only for round seals (shutter, icon chips, frame swatches). Borders are 1.5 px ink hairlines, or dashed cream rules for the capture guide. Tape is a plain rectangle; corners are small folded triangles.

## Components

### Buttons
- **Shape:** slightly rounded paper control (4 px) with a 1.5 px ink border.
- **Primary:** vermilion ground, ink label, uppercase typewriter with tracking; a soft offset shadow that disappears on press while the button scales to 0.96.
- **Secondary / Ghost:** print-white ground, same ink border and label.
- **Disabled:** ink at 8% ground, ink at 45% label, no shadow.

### Chips
- **Style:** bordered paper labels (selected: ink ground, cream label; delay selected: vermilion ground, cream label).
- **State:** selection is the only state that fills; unselected chips are transparent on the page.

### Cards / Containers
- **Corner Style:** 3 px paper.
- **Background:** print white over cream; the booth uses ink.
- **Shadow Strategy:** see Elevation.
- **Border:** none on cards; the capture print has a white mat and a 26 px bottom lip.

### Inputs / Fields
- **Style:** transparent field with a 1.5 px ink underline; handwritten value, typewriter label.
- **Focus:** the underline turns vermilion and thickens to 2 px.

### Navigation
- Round paper chips with ink icons (back, flip, update); the page turn is the transition, not a nav bar.

### Signature Components
- **Strip print:** a strip pasted with four kraft corners; it develops from washed white to full image when first shown.
- **Paper dock:** the cream control sheet over the booth, rounded at the top, holding presets, delays and the vermilion shutter seal.
- **Stamp label:** uppercase typewriter inside a 1.6 px rule, often rotated a degree.

## Do's and Don'ts

### Do:
- **Do** keep every text colour in the ink family, varying alpha before hue.
- **Do** reserve vermilion for the action, the live selection and the mark it leaves.
- **Do** use Caveat only for countdown numerals and human captions.
- **Do** give every pasted element a paper edge and a downward shadow.
- **Do** keep touch targets at least 48×48 dp and the countdown readable from metres away.

### Don't:
- **Don't** introduce a third typeface or a system display face.
- **Don't** use grey for secondary text; it belongs to no material here.
- **Don't** add glow, gradient text or glass; paper does not shine.
- **Don't** use hard, zero-blur offset shadows; the world is printed paper, not neobrutalism.
- **Don't** decorate with vermilion; if it is red, it is pressable, selected or a fresh mark.
