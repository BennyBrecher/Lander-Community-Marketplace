# LCM — the Flutter app

The Lander Community Marketplace app: one codebase for iPhone, Android and the web. This folder is the whole app;
the repo root holds the course docs, the frozen React prototype, and the helper scripts.

## Run it

```bash
bash scripts/run-ios.sh              # from the repo root: boots ONE iPhone simulator and runs the app with hot reload
bash scripts/run-ios.sh "iPhone 17"  # the same on a different simulator, chosen by name
```

The first iOS build takes about 4 minutes on this Mac (Flutter runs under Rosetta, Apple's Intel translator).
Later builds are faster. While it runs, press `r` for hot reload (your code change appears in about a second),
`R` for a full restart, and `q` to quit.

## Test it

```bash
cd app
flutter analyze    # static checks: finds mistakes without running anything
flutter test       # unit tests, widget tests, and the data-boundary test
```

`test/data_boundary_test.dart` fails if the two kinds of data touch: nothing under `lib/features/listings` may
import `lib/features/businesses` (or the reverse), and `lib/features/saved` may not import businesses.

`test/no_literal_colours_test.dart` fails if a screen types a colour by hand. Every colour lives in ONE file,
`lib/core/theme/app_tokens.dart`; a screen writes `AppColors.brandBlue`, never `Color(0xFF002F87)`.

## The glass, in four sentences

*Liquid glass* is the see-through look of iOS 26: controls that bend (refract) the page scrolling behind them.
LCM's header buttons, title pill and tab bar are glass; nothing in a list is. Each piece carries a see-through
colour called a *tint*, and the more text a piece holds the stronger its tint, so the text stays readable over any
picture. Settings has a **Glass style** switch (Liquid, Frosted, Solid); the iPhone's Reduce Transparency or
Increase Contrast forces Solid.

**The glass lab.** In a debug build, hold a finger on the title pill of any tab. It shows every glass piece over
black, deep blue, white and yellow. To check the contrast numbers from a capture of it:

```bash
python3 scripts/measure-glass-lab.py reports/captures/ios/<your capture>.png   # from the repo root
```

**If the console prints "performance budget exceeded":** that is the glass package's stopwatch, not a crash. It
means some frames took longer than 16 ms to draw. The simulator is slow because Flutter runs under Rosetta.

## Dependencies (every version pinned exactly in pubspec.yaml)

- `liquid_glass_widgets` 1.8.0 — draws iOS 26 "liquid glass" bars and buttons (see-through, light-bending) with real refraction.
- `flutter_riverpod` 3.4.3 — state management: shared values ("providers") that screens watch and redraw on.
- `go_router` 18.0.2 — navigation: page addresses, the three-tab shell, and the sign-in gate.
- `shared_preferences` 2.5.5 — small key/value storage on the phone: the signed-in email, saved listings, pinned businesses.
- `image_picker` 1.2.3 — opens the phone's photo library so a seller can choose a photo for a listing.
- `cupertino_icons` 1.0.9 — Apple-style icon font (it came with `flutter create`; the glass widgets use its icons).
- `flutter_lints` 6.0.0 (tests and checks only) — the recommended rule set `flutter analyze` checks the code against.

## How `lib/` is laid out

Feature-first: each feature keeps its own data and screens together.

- `main.dart` — loads the glass shaders and phone storage, then starts the app. `app.dart` — the root widget.
- `core/router/` — the route table (`app_router.dart`), the shell around the tabs (`app_shell.dart`), how one tab
  gives way to another (`tab_transition.dart`), the page addresses (`route_paths.dart`).
- `core/theme/` — `app_tokens.dart` is where every colour, text size, gap and timing lives. `app_theme.dart` hands
  them to Flutter.
- `core/glass/` — the glass pieces (surface, bar, button, chip, sheet), the rules for them (`lcm_glass.dart`), what
  decides liquid / frosted / solid (`glass_mode.dart`), and the glass lab. A screen imports `lcm_glass.dart` and
  never the glass package itself.
- `core/widgets/` — shared pieces: section header, price tag, badge, empty state, toast, main button, account disc,
  inset chip (the flat chip used inside sheets and forms), grouped panel (a label plus a white box of rows), the
  message sheet (it takes two plain strings, so listings and businesses can both use it), text that is never cut
  mid-word, and the two page frames. A tab screen goes inside `TabPage`; a page that slides in over the tabs goes
  inside `PushedPage`.
- `core/storage/` — the one phone-storage handle every feature uses. `core/util/seed.dart` — the one recipe that
  turns an id into a number that never changes (a listing's picture and a business card's tilt both use it).
- `features/listings/` — items for sale. `data/`: the model, the 45 demo listings, search + filters, viewing
  history, saved ids, Home's rows (`home_feed.dart`), the words for time and money (`listing_words.dart`), the
  post form's rules (`listing_draft.dart`), and listings posted from the phone (kept in memory only; no backend
  yet). `presentation/`: the Home screen, the listing card (one widget, four shapes), the drawn pictures under
  `tiles/`, the filters sheet, the bid/offer sheet, the listing's own page, the post form, and the "See all" page.
- `features/businesses/` — student-run services for the corkboard. `data/`: the model, the 24 demo businesses, the
  category and Pinned filters, the pinned ids (their own storage key), the category icons. `presentation/`: the
  Services screen and its glass filter strip, the board's layout arithmetic (`board_layout.dart`), the drawn cork,
  frame, pins, thread and tape (`board_painters.dart`), the paper (`business_card.dart`) and the flyer
  (`business_flyer.dart`).
- `features/saved/` — the Saved tab (listings only). `features/auth/` — the Lander-email rule and the signed-in email.
- `features/account/`, `features/settings/` — the pages that open over the tabs.

## How Home works, in five sentences

Home is the whiteboard: filters, search, magnifier, then rows titled in Benny's words (`home_feed.dart` decides
what goes in each row; a row with nothing in it is left out and the numbers close up). Every listing gets a drawn
picture instead of a photo (`presentation/tiles/`): the title is matched against a table of words, and the picture
is cut from one of four paper colours picked by a formula from the listing's id, so a listing looks the same
everywhere. Search and filters are live (every keystroke and chip changes the page at once); with either on, the
rows give way to a two-column grid. Tapping a card opens the listing's page and its picture flies there; "Message
seller", "Place bid" and "Make offer" open sheets that end in a confirmation saying nothing was sent, because there
is no backend yet. The round Post button beside the tab bar opens the form, and a posted listing lands on Home at
once (in the phone's memory only, until the AWS backend arrives).

**The Post button is Benny's decision** (design spec, section 10, question 1): it is switched on by one line at
the top of `lib/core/router/app_shell.dart` (`showPostButtonOnHome`).

**Keys the tests use** (so a restyle keeps them): `home-filters`, `home-filters-count`, `home-search-field`,
`home-search-button`, `home-search-back`, `search-clear`, `home-row-<rowId>`, `card-<source>-<listingId>`,
`save-<source>-<listingId>`, `results-count`, `browse-<category>`, `recent-<text>`, `filter-category-<name>`,
`filter-price-<band>`, `filter-major-<name>`, `filter-condition-<name>`, `sort-<name>`, `filters-reset`,
`filters-show`, `detail-tile`, `detail-title`, `detail-price`, `detail-countdown`, `detail-seller`,
`detail-verified`, `detail-pickup`, `detail-save`, `detail-message`, `detail-bid`, `detail-offer`,
`detail-action-bar`, `amount-minus`, `amount-plus`, `amount-value`, `amount-confirm`, `message-box`,
`message-send`, `sheet-confirmation`, `sheet-done`, `post-*` (every box and chip on the form), `post-preview`,
`post-submit`, `post-missing`, `shell-post`, `row-count`.

## How Services works, in five sentences

Services is a corkboard in Lander colours: a white frame round blue cork, and everything on it is paper (never
glass), pinned with flame pushpins and hung on flame thread, with tape here and there. One function,
`BoardLayout.compute`, works out where every card, pin, thread and strip of tape goes from plain arithmetic (a
card's tilt and paper colour come from a number made from its id, so they never change), and the board is drawn as
a stack of positioned paper over a `CustomPainter` (Flutter's "paint it yourself" widget). The glass strip under
the header filters the board (All, Pinned, or one category), walks it to the chosen group, and the board closes
up so there is no gap where the other groups were. Tapping a card opens its flyer over the blurred board: what
they do, price, hours, where, who runs it, a "Pin to my board" button, and a tear-off strip whose tabs open the
message sheet (nothing is sent; there is no backend). Businesses and listings never touch: the board shows
businesses only, a pin is stored under the businesses' own key, and the Saved tab never sees one.

**The featured business is the most-vouched one** (a placeholder rule; the count itself is never shown), and the
board never links to, counts or saves a listing (AGENTS.md rule 7).

**Keys the Services tests use**: `board-filter-strip`, `board-chip-<all|pinned|categoryName>`, `corkboard`,
`business-featured`, `business-<id>`, `board-group-<categoryName>`, `board-empty`, `flyer-close`, `flyer-category`,
`flyer-name`, `flyer-description`, `flyer-price`, `flyer-hours`, `flyer-area`, `flyer-owner`, `flyer-pin`,
`flyer-message`, then the message sheet's `message-box`, `message-send`, `sheet-confirmation`, `sheet-done`.

## How Saved, Account, Settings and the sign-in gate work

**The gate** (`features/auth/`) is the first screen until a Lander address is accepted: the router
(`core/router/app_router.dart`) sends everyone who is not signed in to it, and sends a signed-in student away from
it. `lander_email.dart` holds the one rule (an address ending in `@student.touro.edu` or `@touro.edu`; anything
else gets a red outline, an icon and a sentence), and `session.dart` remembers the accepted address on the phone
(key `lcm.auth.email`), so the app opens signed in next time. There is no password yet: this checks the shape of
the address only, and real proof arrives with AWS Cognito. Behind the glass card, three drawn pictures drift on
laps of 23, 31 and 37 seconds (`AppGate.driftSeconds`) and hold still when Reduce Motion is on.

**Saved** (`features/saved/`) holds listings only: `saved_listings.dart` turns the saved ids (the listings' own
key, `lcm.listings.saved_ids`) into listings, sorts them (Recent, Ending soon, Price) and splits them into
"Auctions you are watching" (live auctions, as tickets) and the rest (a grid). The whole page is one value,
`SavedPage`, with its own `==`, so the once-a-minute clock redraws the tab only when something on it changed.
Tapping a filled bookmark takes the listing off the page, and a toast offers Undo for four seconds. With nothing
saved it shows a drawn bookmark and one button back to Home.

**Account and Settings** slide in over the tabs (`core/widgets/pushed_page.dart`). Account shows the demo student
(`currentStudentProvider`, the one line real accounts will replace), three counts, the student's own listings with
Edit (the post form opens filled in, `RoutePaths.editListing`, and saves under the same id), the details, and Sign
out, which asks first; signing out forgets the email and the router returns to the gate, while saved listings stay
on the phone. Settings keeps each choice on the phone under its own key: the glass style (`lcm.glass.style`), three
notification switches (`lcm.notify.*`; the demo build sends no notifications, and the page says so), the usual
pickup spot (`lcm.listings.pickup_spot`; the spots are in `features/listings/data/pickup_spots.dart`) and haptics
(`lcm.feel.haptics`); About reads the version from `core/app_info.dart`, which a test keeps equal to
`pubspec.yaml`.

**Keys the tests use**: the gate's `sign-in-card`, `sign-in-title`, `sign-in-email`, `sign-in-helper`,
`sign-in-error`, `sign-in-submit`; Saved's `saved-summary`, `saved-sort`, `saved-sort-<recent|endingSoon|price>`,
`saved-auctions`, `saved-others`, `saved-empty`, `card-saved-<id>`, `card-saved-auctions-<id>`, `save-saved-<id>`,
`save-saved-auctions-<id>`, `toast`, `toast-action`; the shell's `shell-account`, `shell-settings` and the pushed
pages' `page-back`; Account's `account-name`, `account-verified`, `account-stat-<listings|saved|viewed>`,
`account-post`, `account-listing-<id>`, `account-edit-<id>`, `account-no-listings`, `account-email`,
`account-major`, `account-pickup`, `account-sign-out`, `sign-out-confirm`, `sign-out-cancel`; Settings'
`glass-style-picker`, `settings-notify-<messages|bids|priceDrops>`, `settings-pickup`, `pickup-<spot>`,
`settings-haptics`, `settings-version`, `settings-team`, `settings-demo-data`.
