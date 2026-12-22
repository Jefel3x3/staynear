---
version: 1
slug: "src-pages-public-explorepage-tsx"
primary_target: "src/pages/public/ExplorePage.tsx"
related_targets: ["src/pages/public/PropertyDetailsPage.tsx","src/components/inquiries/InquiryDialog.tsx","mobile/lib/screens/explore_screen.dart","mobile/lib/screens/property_screen.dart","mobile/lib/screens/listing_sheets.dart"]
---

Scope: the renting flow's three core screens on both the website and the Flutter app. These are search results (Explore), listing details, and the send-inquiry form. They are the first surfaces of a full redesign and set the visual world that every other screen will inherit after approval.
Mode: operate. Audience: renters (students, young workers) in the Philippines, often on mid-range Android phones; owners get equal care on their own screens later.
Job: find a place that is actually free, judge it, and send an inquiry with move-in date and people staying.
Proof: real listing photos (Wikimedia, credited), real availability per room, owner verification badge, review ratings from the data model (demo).
Constraints:
- Keep every feature, route, and flow: the swipe gestures on results, the filters, the map view, saved places, report listing, and photo credits.
- Prices are in ₱ per month.
- No payment through StayNear: the inquiry's cost card shows what the renter pays the owner directly.
- Text must stay readable over photos and frosted panels (WCAG AA).
- Blur is costly on budget phones, so real backdrop blur appears only on the tab bar, the sticky action bar, and icon buttons over photos. Other "frosted" panels are solid translucent fills without blur.
Open decisions: how the owner workspace (overview, rooms, inquiries) translates this world comes after the first screens are approved.

## Direction contract

THESIS: StayNear is a calm, photo-led rental app. Big real photos carry each place, frosted warm-grey panels hold the facts, and charcoal pills do the acting. It refuses the current navy-and-coral listing portal and the dense classified-ads grid.

OWN-WORLD:
- Palette and ground:
  - Fog ground: #ECEAE6, deepening to #C9C4BC behind photos.
  - Panels: white at about 72%, with a white hairline edge. The solid fallback is #F7F6F3.
  - Selected thumbs: pure white.
  - Charcoal (#2F3333) for ink, primary buttons, selected chips, and the floating tab bar.
  - Secondary text: #5F5B56.
  - Availability: a green dot (#2F8F5B).
  - Coral appears only as the alert dot.
- Type: Urbanist throughout, with medium-weight titles.
- Corners: 28 on photo cards, 24 on panels, 18 on tiles, fully rounded on pills.
- Components:
  - Charcoal pill buttons ending in a white circular arrow chip.
  - Frosted circular icon buttons over photos.
  - Square fact tiles with an icon above a label.
  - A landlord card with a verified mark and a dark chat button.
  - A floating dark capsule tab bar with a white circle behind the active tab.
  - A segmented control: frosted track, white thumb.
  - A day strip for dates.

STORY:
1. The renter sees where they're searching and narrows by place type with chips.
2. They scroll large photo cards that show availability, area, monthly price, and room facts.
3. Opening one, the photo grows into the listing page. A frosted sheet rises with the facts, the owner, and the rules, and a sticky bar holds the price and "Send inquiry".
4. The inquiry screen confirms the place, takes the room, move-in day, people staying, and message, and shows what is paid to the owner at move-in, never through StayNear.

FIRST VIEWPORT:
- App, search:
  - A location line ("Searching near") and a bell with an alert dot.
  - A frosted search field with a charcoal filter button.
  - "Places for rent" with a Map view link, and a chip row: All, Bedspace, Boarding house, Dorm, Studio, Apartment.
  - Then the first large photo card, nearly full width at about 4:5. It carries an availability pill top-left, a frosted heart top-right, and the name, area, ₱ price per month and facts on a bottom scrim, ending in a charcoal "Send inquiry" pill.
  - The floating tab bar overlaps the bottom.
  - The cards run vertically rather than as the reference's sideways carousel, because sideways swipes already mean inquire and save.
- Website, search:
  - The same field and chips in a frosted bar over the fog ground.
  - A three-column grid of the same photo cards, with the map toggle on the right.

FORM: seed: none (pinned). Quote: "Can impeccable do the UI design that I attached on this mobile and website?" The reference image `.impeccable/reference/rental-app-reference.png`, supplied 2026-12-22, pins the world and the first three screens. The user chose "Follow the picture" for colour: navy and coral are retired, the logo keeps its shape and is recoloured, and coral survives as the alert dot. Signature interaction: the photo card expands into the listing page's photo (a Flutter Hero; on the web, the View Transitions API), then the frosted sheet rises over it. Motion grammar: sheets and bars rise in 220 ms with ease-out; chips and segments cross-fade. Nothing bounces.

FINISH: "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
