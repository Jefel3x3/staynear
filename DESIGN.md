---
name: StayNear
description: A calm, photo-led rental marketplace for the Philippines, shared by the website and the Android and iPhone app.
colors:
  fog: "#ECEAE6"
  fog-deep: "#D9D5CE"
  stone: "#E4E1DB"
  panel-solid: "#F7F6F3"
  surface: "#FFFFFF"
  charcoal: "#2F3333"
  charcoal-strong: "#1F2222"
  charcoal-soft: "#474C4C"
  ink: "#1F2222"
  ink-soft: "#3E4242"
  muted: "#5F5B56"
  line: "#E0DCD5"
  line-strong: "#CFCAC2"
  available: "#2F8F5B"
  alert: "#EF5350"
  success: "#1F7A4A"
  danger: "#B3261E"
  warning: "#8F5400"
typography:
  hero:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "4rem"
    fontWeight: 700
    lineHeight: 1.02
    letterSpacing: "-0.03em"
  hero-md:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "3.5rem"
    fontWeight: 700
    lineHeight: 1.05
    letterSpacing: "-0.03em"
  hero-sm:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "2.5rem"
    fontWeight: 700
    lineHeight: 1.02
    letterSpacing: "-0.03em"
  display:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "2.25rem"
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: "-0.02em"
  display-sm:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "1.75rem"
    fontWeight: 600
    lineHeight: 1.15
    letterSpacing: "-0.02em"
  headline:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "2rem"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "-0.02em"
  card-title:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "1.625rem"
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: "-0.01em"
  title:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "1.25rem"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "-0.01em"
  item-title:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 600
    lineHeight: 1.35
  body:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.5
    fontFeature: "lnum"
  body-small:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "0.9375rem"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
    lineHeight: 1.25
  meta:
    fontFamily: "Urbanist, ui-sans-serif, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 500
    lineHeight: 1.25
rounded:
  xs: "8px"
  sm: "14px"
  field: "14px"
  md: "18px"
  tile: "18px"
  lg: "20px"
  xl: "24px"
  2xl: "28px"
  full: "9999px"
spacing:
  gutter: "16px"
  panel: "20px"
  panel-wide: "24px"
  target: "44px"
components:
  button-primary:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.full}"
    height: "44px"
    padding: "0 20px"
  button-primary-hover:
    backgroundColor: "{colors.charcoal-strong}"
  button-arrow:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.full}"
    height: "52px"
    padding: "0 6px 0 24px"
  button-outline:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.full}"
    height: "44px"
    padding: "0 20px"
  chip-selected:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.full}"
    height: "44px"
  chip:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.full}"
    height: "44px"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.field}"
    height: "44px"
    padding: "0 14px"
  photo-card:
    backgroundColor: "{colors.fog-deep}"
    textColor: "{colors.surface}"
    rounded: "{rounded.2xl}"
  panel:
    backgroundColor: "{colors.panel-solid}"
    textColor: "{colors.ink}"
    rounded: "{rounded.xl}"
    padding: "{spacing.panel}"
  fact-tile:
    backgroundColor: "{colors.panel-solid}"
    textColor: "{colors.ink}"
    rounded: "{rounded.tile}"
  nav-item-active:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.full}"
    height: "44px"
  segmented-thumb:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.full}"
    height: "40px"
  menu:
    backgroundColor: "{colors.panel-solid}"
    textColor: "{colors.ink}"
    rounded: "{rounded.tile}"
  owner-banner:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.2xl}"
  tab-bar:
    backgroundColor: "{colors.charcoal}"
    textColor: "{colors.surface}"
    rounded: "{rounded.full}"
    height: "64px"
---

# Design System: StayNear

## Overview

**Creative North Star: "The Open House"**

StayNear should feel like being shown around a place by someone calm and honest. The photo is the first thing you see and the biggest thing on the screen, because a renter judges a room with their eyes before anything else. The facts follow on frosted warm-grey panels: what is free, what it costs each month, who owns it, what the rules are. Charcoal does the acting. Every main action is a charcoal pill, so the next step is always easy to find.

The world is warm fog rather than white: a pale grey-beige ground (#ECEAE6), translucent white panels with a white hairline edge, and dark charcoal ink. Colour comes from the photos, not from the interface. The only other colours are a green dot that means "free now" and a red dot that means "something new for you".

It deliberately rejects the old navy-and-coral listing portal and the dense classified-ads grid. Cards are large and few per screen. Text is never small or faint: secondary text stays at 5.5:1 on fog, and text on photos sits on a dark scrim. The website and the app share one design, on Android and iPhone alike.

**Key Characteristics:**
- Big real photos (4:5 cards, about half the screen on a listing) with credit shown.
- Fog ground, frosted panels, charcoal pills.
- One typeface (Urbanist) with lining figures for prices.
- Generous rounding: 28 on photo cards, 24 on panels, 18 on tiles, full on pills.
- Real blur only where it earns its cost; everything else is a cheap translucent fill.
- Short, settling motion (220ms ease-out), and none when the person asks for reduced motion.

## Colors

A warm, almost colourless palette that lets listing photos supply the colour, with charcoal for ink and action.

### Primary
- **Charcoal** (#2F3333): primary buttons, selected chips, the floating tab bar, the filter button, focus rings, and the dark message-owner button. Pressed or hovered it deepens to **Charcoal Strong** (#1F2222); **Charcoal Soft** (#474C4C) is for secondary dark fills.

### Neutral
- **Fog** (#ECEAE6): the page ground on every screen, web and app. On the web the top of the page deepens slightly toward #C9C4BC.
- **Fog Deep** (#D9D5CE): behind photos while they load, and the swipe-to-save background.
- **Stone** (#E4E1DB): quiet fills such as avatars, notes and tonal buttons, and the hover on menu rows.
- **Panel Solid** (#F7F6F3): sheets, dialogs and the opaque fallback for frosted panels.
- **Surface** (#FFFFFF): fields, unselected chips, the active tab circle and the arrow circle in the main button.
- **Ink** (#1F2222) for text, **Ink Soft** (#3E4242) for supporting text on white, **Muted** (#5F5B56) for secondary text (5.5:1 on fog, 6.4:1 on white).
- **Line** (#E0DCD5) for dividers and **Line Strong** (#CFCAC2) for outlined controls.

### Signals
- **Available** (#2F8F5B): the dot in "3 rooms open" and the dot in the logo. It means a place has room now.
- **Alert** (#EF5350): the unread dot on the bell and tab bar. Nothing else.
- **Success** (#1F7A4A), **Danger** (#B3261E), **Warning** (#8F5400): status badges and form errors, each with a soft tint background.

### Named Rules
**The Photos Bring the Colour Rule.** The interface stays fog, white and charcoal. If a screen needs a colour to look alive, it needs a better photo, not a tinted panel.

**The One Red Dot Rule.** Alert red appears only as the small unread dot. It is never a button, a price, a heading or a border.

## Typography

**Font:** Urbanist (variable on the web, Regular/Medium/SemiBold/Bold files in the app; OFL licence), falling back to the system sans. A geometric face with soft round shapes that match the pills and rounded cards. Lining figures are on everywhere so prices line up.

### Hierarchy
- **Hero** (700, 40px on phones (Hero Sm), 56px (Hero Md) and 64px on wide screens, line-height 1.02, -0.03em): the one big promise on the home and About pages, in white over a photo or in ink on fog.
- **Display** (28px on phones as Display Sm, 36px on wide screens, 700, line-height 1.1, -0.02em): the listing name at the top of the details page. Balanced across lines.
- **Headline** (600, 28px on phones and 32px from md up on the web, 24px in the app, -0.02em): screen and dashboard page titles such as "Places for rent" and "Hi, Ramon". Home section headings use 26–32px.
- **Card Title** (600, 26px, line-height 1.1): the listing name on a photo card, in white over the scrim.
- **Title** (600, 20px, -0.01em): section headings inside panels ("About this place", "Rooms and prices") and dialog titles.
- **Item Title** (600, 17px): names of steps, points and rows inside lists.
- **Body** (400, 16px, line-height 1.5, measure up to 68ch): descriptions and form text. Long descriptions clamp to five lines with "Read more".
- **Body Small** (400, 15px): supporting copy under headings, chat bubbles, menu rows and button text on large buttons.
- **Label** (600, 14px): field labels, button text, fact names.
- **Meta** (500, 13px, Muted): the short facts line under a title ("Boarding house · 3 rooms open · 24 m²"). This is the smallest text in the system; photo credits and map attribution are 12px.

**The Readable Floor Rule.** No text below 12px, and nothing smaller than 13px carries information a renter needs to decide. Secondary text uses Muted, never a lighter grey.

## Layout

- **Phones:** one column with 16px side gutters. Photo cards run vertically, nearly full width at 4:5. Sideways swipes are reserved for the card gestures (swipe right to inquire, left to save), so there are no sideways carousels of cards.
- **Listing page:** the photo takes about half the screen (52% of the height in the app, clamped 280–460; `min(58svh, 34rem)` on web phones). A fog sheet with 28px top corners overlaps the photo by 28px and holds the content. A floating capsule bar at the bottom holds the monthly rent and the main action.
- **Wide screens (lg, 1024px+):** the listing photo sits in a 3:2 frame with thumbnails below, and the price, move-in costs and "Send inquiry" move into a sticky frosted panel on the right. Search results show three columns of the same photo cards.
- **Panels:** 20px padding on phones, 24px from md up. Panels stack 12px apart.
- **Touch targets:** at least 44px on the web and 48dp in the app.
- An extra `xs` breakpoint at 26rem (416px) handles small phones.

## Elevation & Depth

Depth comes from tone first: fog ground, lighter frosted panels, white controls. Shadows are soft, warm and low, never black.

**Shadow Vocabulary:**
- **Card** (`0 1px 2px rgb(40 36 30 / 0.05), 0 8px 24px rgb(40 36 30 / 0.07)`): frosted panels and soft buttons.
- **Raised** (`0 4px 12px rgb(40 36 30 / 0.08), 0 18px 40px rgb(40 36 30 / 0.12)`): floating bars, menus and the tab bar.
- **Bar** (`0 -1px 0 rgb(40 36 30 / 0.05), 0 -8px 24px rgb(40 36 30 / 0.06)`): fixed bars at the bottom of the screen.

**The Blur Has to Earn It Rule.** Real backdrop blur (14px) is only used on small surfaces that float over photos or scrolling content: the icon buttons and pills on photos, the web tab bar and the sticky action bars. Every other "frosted" panel is a translucent white fill (white at 72% with a white 85% hairline) with no blur, because blur is slow on budget phones. The app's tab bar is solid charcoal for the same reason.

**The Scrim Rule.** White text on a photo always sits on the dark bottom scrim (from 90% to 0% of rgb(18 18 16) over the lower 72% of the card), so it stays above 4.5:1 whatever the photo.

## Shapes

Everything is soft. Corner radii grow with the size of the surface:
- **Photo cards and sheets:** 28px.
- **Panels and dialogs on desktop:** 24px.
- **Fact tiles and embedded maps:** 18px.
- **Fields and small boxes (notes, thumbnails):** 14px.
- **Menus, popovers and boxed groups:** 18px.
- **Tiny badges:** 8px.
- **Buttons, chips, pills, the search field and the tab bar:** fully rounded.
- **Icon buttons:** circles (40–52px).

Borders are hairlines: white at 85% on frosted panels, Line Strong on outlined controls. Panels are not nested inside panels; a group inside a panel uses dividers instead of another box.

## Components

### Buttons
Calm, chunky pills that press in slightly (scale 0.97).
- **Primary:** charcoal fill, white SemiBold text, 44px tall, 20px side padding; hover and press go to Charcoal Strong.
- **Arrow button (signature):** the main forward action ("Send inquiry", "Open chat"). A 52px charcoal pill with the label on the left and a 40px white circle holding a charcoal arrow on the right. One per screen.
- **Soft:** frosted white with ink text and the card shadow, for a secondary action beside a primary one.
- **Outline:** white at 60% with a Line Strong border, for tools such as Sort and room actions.
- **Link:** ink text with a 30% underline that darkens on hover ("Map view", "Read more").
- **Disabled** is 50% opacity; **loading** shows a spinner and blocks presses.
- **Focus:** a 2px charcoal outline with a 2px offset.

### Chips
Place-type filters ("All", "Boarding houses", "Dormitories"…) in a single scrolling row. Unselected: white pill with ink text. Selected: charcoal pill with white text. At least 44px tall.

### Info pills
Small pills on photos: "3 rooms open" with the green dot, "Verified" with a check icon, the rating, the photo count ("2 / 8") and the photo credit. White or frosted-with-blur fill, ink text.

### Cards
- **Photo card (signature):** 4:5 photo with 28px corners. Availability and verified pills top-left, a heart button top-right (44px circle, white 85%, charcoal when saved). Location, name (Card Title), monthly price and two facts sit on the scrim, ending in the arrow button. Tapping the photo grows it into the listing page photo (shared-element transition, 220ms).
- **Compact row:** a smaller list layout the renter can switch to, grouped in one white rounded box.

### Panels and fact tiles
Listing sections are frosted panels (24px corners, 20–24px padding) with a Title heading. Fact tiles (18px corners) show an icon above a muted label and a SemiBold value: Type, Open now, Floor area, Furnishing.

### Landlord card
The owner's photo, name and verified mark, with a dark 48–52px circular "Message owner" button on the right.

### Inputs
White fields with 14px corners, 44px tall, 14px side padding, 15px text. Focus turns the border charcoal with a soft charcoal ring. Errors show in Danger below the field. Steppers use 44px round minus and plus buttons around the number. The move-in day strip is a row of day pills (selected in charcoal) with "Not sure" first and a date field below.

### Navigation
- **Tab bar (signature):** a floating charcoal capsule, 64px tall, 16px from the screen edges. Icons are white; the active tab sits in a 50px white circle. The unread state is the red alert dot.
- **Icon buttons on photos:** frosted circles with blur (back, share, save).
- **Header:** the logo (charcoal pin with a green dot), the bell with its alert dot, and sign-in or the account menu.

### Links
Ink text, SemiBold, with a 30% ink underline 4px below that darkens on hover. Links are underlined at rest, never coloured, so they read as links without a brand colour. Titles that open a record (a listing name in a table) may underline on hover only.

### Segmented control
A frosted pill track (white 72%) holding full-pill options at least 40px tall. The selected option is a white thumb with ink text and the card shadow; the others are Muted and turn Ink on hover.

### Menus and popovers
Panel Solid with a Line hairline, 18px corners and the raised shadow. Rows are 8px-rounded with a Stone hover. The main menu sheet uses 44px pill rows; the current page is charcoal with white text.

### Dashboards
A side menu of 44px pill rows on wide screens (current page charcoal, white text, count bubbles inverted to white). On phones and tablets the same sections become a scrolling row of white pills under the header, the current one charcoal. Page titles use the Headline style. Content sits in frosted panels; statistic cards are 24px frosted panels with a Muted label, a 28px figure and a short note.

### Grouped lists
Rows of the same kind (menu links, conversations, notifications for one day, saved and recently viewed places) share one rounded group: a frosted panel with 24px corners (white with 20px corners for property rows), rows divided by a Line hairline indented 16px. A sentence-case Muted label may sit above the group. Settings pages give each section its own frosted panel with 12px between panels; the form inside sits directly on the panel.

### Floating action
The one creating action on an owner list ("Add a property") is an extended charcoal pill with white text and a plus icon, bottom-right, with a low shadow. One per screen, and none when the list is empty (the empty state carries the action instead).

### Chat
The renter's or owner's own messages are charcoal with white text; the other person's are white with ink text. Bubbles have 18px corners with a 6px corner at the tail side, and the time in 12px under the text. Day labels are Muted, 12px SemiBold, centred. System notes ("Ramon accepted your inquiry") are Stone pills with 18px corners and an info icon. The chat sits on the fog ground; the composer bar is Panel Solid.

### Sheets and dialogs
Panel Solid background, 28px top corners on phones (all corners on desktop), a dark overlay (Charcoal Strong at 50%), and a 44px round white close button. The footer holds the arrow button at full width. Confirmation dialogs use the same panel with 28px corners and pill buttons.

### Footer and owner banner
The footer sits on the fog ground above a Fog Deep hairline, with underlined-on-hover links. Where owners are invited (home page), a charcoal panel with 28px corners carries white text, a white pill button with a charcoal arrow circle, and an underlined white link.

### Sign-in pages
A Panel Solid card with 28px corners. On wide screens its left half is a real room photo under a dark scrim, with the logo in a frosted pill, the promise in white, and the photo credit.

## Do's and Don'ts

### Do:
- **Do** lead every listing with its real photo, and keep the photo credit visible.
- **Do** use Fog (#ECEAE6) as the page ground and frosted white panels (white 72%, white 85% hairline) for content.
- **Do** make the one forward action an arrow button in Charcoal (#2F3333); everything else is soft, outline or link.
- **Do** show availability with the green dot (#2F8F5B) and a plain sentence ("3 rooms open").
- **Do** put white text on photos only over the scrim.
- **Do** keep touch targets at 44px (web) and 48dp (app), and secondary text in Muted (#5F5B56).
- **Do** keep motion at 220ms ease-out (cubic-bezier(0.22, 1, 0.36, 1)) and turn it off under reduced motion.
- **Do** show prices as ₱ per month with lining figures.

### Don't:
- **Don't** bring back navy or coral as brand colours; red is only the unread dot.
- **Don't** add backdrop blur to panels, cards or long lists; use the translucent fill.
- **Don't** put a panel inside a panel; use dividers.
- **Don't** use text smaller than 12px, or grey lighter than Muted for text.
- **Don't** use uppercase, letter-spaced labels above titles; say the context in a sentence-case line instead.
- **Don't** add sideways card carousels to the results; sideways swipes already mean inquire and save.
- **Don't** suggest that payments go through StayNear; costs are always shown as paid to the owner.
