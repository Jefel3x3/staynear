# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

The website lives in the repository root. A Flutter app for Android and iPhone lives in `mobile/`. Both share one design: the same StayNear look on the website, on Android and on iPhone, not one adapted to each phone's conventions.

## Users

StayNear serves renters and owners equally. Neither side's experience is secondary.

- **Renters:** students and young workers in the Philippines looking for a room, bedspace, boarding house, dorm, studio or apartment near their school or workplace. They search, compare monthly prices and room availability, save places, send an inquiry with their move-in date, and chat with the owner. Many browse on a phone.
- **Owners:** landlords and caretakers of boarding houses, dorms and apartments. They list properties, keep each room's price, capacity and availability current, answer inquiries (accept or decline), chat with renters and verify their identity and ownership.
- **Admins (website only):** the StayNear team, who review listings, handle reports, moderate reviews and approve verifications.

## Product Purpose

StayNear puts rentals across the Philippines in one place, with monthly prices, real room availability and a direct line to the owner. For renters, success means finding a suitable place and getting an accepted inquiry. For owners, success means filling rooms with suitable renters without answering the same questions over and over.

StayNear is planned as a real business. Real renters and owners will use it once a backend is added.

## Positioning

- **Room-level availability:** owners manage each room's price, capacity and status, so renters see only what is actually free.
- **Search near what matters:** search by city, barangay, school or workplace, within a radius.
- **Inquiries with context:** each inquiry carries the renter's occupation, school or workplace, budget, move-in date and number of occupants.
- **Verified owners and reviewed listings:** owners can prove their identity and ownership and earn a badge. Listings are checked by the team before going live.
- **The conversation stays in StayNear:** chat is built in, so there is a record.

## Operating Context

- Renters often search on a phone, between classes or after work, and compare several places before reaching out.
- Assumed, not confirmed: the alternative is scrolling Facebook groups and Marketplace posts with missing prices and unclear availability.
- Deposits and rent are agreed directly with the owner, usually after a visit.

## Capabilities and Constraints

- **Renters:** search with filters (property type, price, room type, amenities, shared accommodation), sort, map view, listing details, saved places, recently viewed, inquiries, messages, notifications, profile and renter profile.
- **Owners:** overview, listing editor with rooms and photos, inquiries, messages, verification.
- **Admins:** tools stay on the website. The app has the renting and owner workspaces only.
- **No payments:** StayNear does not handle payments. Nothing may suggest that rent or deposits are paid through it.
- **Prices:** in pesos (₱), per month.
- **Language:** the interface is in English.
- **Current phase:** frontend only. Demo data sits behind typed service contracts (`src/services/contracts.ts` on the website, `mobile/lib/services/contracts.dart` in the app), so one backend can later serve both.
- **Website stack:** React 19, Vite, TypeScript, Tailwind CSS 4.
- **App stack:** Flutter (Material is the `material_ui` package).
- **Terminology:** "inquiry", not "application". "Accept inquiry", not "invite tenant". "List your property" or "List your place".

## Brand Commitments

- **Name and tagline:** StayNear, "Find a place. Feel at home."
- **Logo:** a map pin with a house and a small dot.
- **Binding visual reference:** `.impeccable/reference/rental-app-reference.png`, chosen by the user for the redesign of both the website and the app. It is a style reference only. Its listings, US places and dollar prices are not StayNear content, and its "rental application" with a cost summary maps to StayNear's inquiry, which involves no payment.

## Evidence on Hand

- **Demo data:**
  - 13 demo listings across the Philippines.
  - Demo renter and owner accounts.
  - Demo inquiries, conversations, notifications and reviews.
  - Exported to `mobile/assets/demo`.
- **Listing photos:** from Wikimedia Commons, credited in `mobile/assets/images/properties/CREDITS.md` and in the interface.
- **Not yet available, never to be fabricated:** real user counts, real testimonials, ratings presented as real, press or partnerships. Demo content must stay labelled as demo where it could be mistaken for real.

## Product Principles

1. **Show what's actually available.** Prices, rooms and availability are the facts renters decide on, so they stay accurate and visible.
2. **Trust is earned and shown.** Verification, listing reviews and safety guidance appear where decisions happen, never as decoration.
3. **Both sides matter.** Owner tools get the same care as the renter experience.
4. **No money through the app.** Every flow makes clear that payment happens directly with the owner.
5. **One StayNear everywhere.** The website and the app feel like the same product.

## Accessibility & Inclusion

- **Assumed, not confirmed:**
  - Aim for WCAG 2.2 AA.
  - Readable on mid-range Android phones and slow mobile data.
  - Text stays legible over photos.
