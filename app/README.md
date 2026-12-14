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

## Two builds: demo and server

The same code makes two apps, chosen when it is BUILT (`lib/core/backend/backend.dart`):

- the **demo build**, the default: no server. Accounts, listings and chats are stand-ins kept on the phone. Every
  command above and every test in `test/` uses it.
- the **server build**: sign-in goes through Keycloak and data comes from Serverpod, LCM's own server. It is the
  web app at lcmarketplace.com. It is made by passing four values, each with `--dart-define`:

```bash
flutter build web --release --dart-define=LCM_BACKEND=server --dart-define=LCM_API_URL=https://api.lcmarketplace.com/ --dart-define=LCM_AUTH_ISSUER=https://lcmarketplace.com/auth/realms/lcm --dart-define=LCM_AUTH_CLIENT_ID=lcm-app
```

In the server build, sign-in, the four-screen onboarding wizard, posting and browsing listings, and chat are real.
Services, the Bounty Board, bookmarks, the notifications list, photos and bidding are not connected to the server
yet; each says so on its own page instead of showing made-up data. The two corkboard tabs (Services, Bounties) say
it ON their board: the wall, the frame and the cork, bare, with one pinned note, "Not connected yet"
(`NotConnectedBoard` in `lib/core/widgets/not_connected.dart`); Bookmarks and Notifications say it on a plain page.
The cork is for those two tabs only. `web/redirect.html` is the page Keycloak sends
the browser back to after sign-in; it is the `oidc` package's own file plus one marked addition.

## Test it

```bash
cd app
flutter analyze    # static checks: finds mistakes without running anything
flutter test       # unit tests, widget tests, and the data-boundary test
```

The server build's screens have their own tests, in `test_server/`, which need no server (fakes stand in for
Keycloak and Serverpod) but must be compiled as the server build; `test_server/README.md` has the command.

`test/data_boundary_test.dart` fails if the two kinds of data touch: nothing under `lib/features/listings` may
import `lib/features/businesses` (or the reverse); the frames (`lib/features/bookmarks`, `account`, `admin`) and the
Chats and Bounty Board tabs may import neither; only `lib/core/router/app_router.dart` reaches both; the shared
corkboard drawing (`lib/core/widgets/corkboard/`, since slice 5) imports no feature; and each side's stored data
(`lcm.listings.*`, `lcm.businesses.*`) is touched only from its own side.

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
- `go_router` 18.0.2 — navigation: page addresses, the five-tab shell, the login screen and the create-an-account
  wizard.
- `shared_preferences` 2.5.5 — small key/value storage on the phone: the accounts, who is signed in, bookmarked
  listings, bookmarked services.
- `image_picker` 1.2.3 — opens the phone's photo library so a seller can choose a photo for a listing.
- `oidc` 5.0.2 — signs in through Keycloak, LCM's sign-in server, the standard way (OpenID Connect with PKCE). LCM
  never sees a password. Server build only.
- `oidc_default_store` 2.0.0 — where `oidc` keeps the signed-in session between visits (in a browser: that browser's
  own storage).
- `serverpod_flutter` 4.1.2 — the Flutter half of Serverpod's client: it tells the client when the device goes
  offline, so live streams close and reconnect cleanly.
- `lcm_client` (path `../lcm_client`) — the package Serverpod's generator writes from the server's own code. Every
  call to LCM's server goes through it. Never edited by hand.
- `web` 1.1.1 — the Dart team's typed bindings to the browser's own functions. LCM uses one: asking permission to
  show alerts.
- `crypto` 3.0.7 — the HMAC-SHA256 scramble the password hash is built from (it was already in the lock file as a
  dependency of a dependency; it is now named directly, pinned).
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
  message sheet (it takes plain words and a send function, so listings and businesses can both use it), the count
  badge (`count_badge.dart`: unread messages on Chats, new notifications on the bell), text that is never cut
  mid-word, and the two page frames. A tab screen goes inside `TabPage`; a page that slides in over the tabs goes
  inside `PushedPage`.
- `core/demo/` — the stand-ins for a backend (SRS slice 2): `outcome.dart` (the four answers every write gives),
  `demo_network.dart` (the pretend connection), `demo_clock.dart` (the clock that can jump 31 days),
  `demo_simulation.dart` (the made-up rival bidder). It imports no feature. `core/widgets/` also gained
  `error_line.dart` (the red sentence under a field or above a button) and `confirm_sheet.dart` (the "are you
  sure?" sheet that answers with an Outcome).
- `core/widgets/corkboard/` — since slice 5, the corkboard drawing both boards share, moved out of the businesses
  world so the Bounty Board could use it: the cork, frame, strings, pins and tape (`cork_painters.dart`), the
  pieces they are drawn from (`cork_pieces.dart`: paper and pin kinds, a pin, a strip of tape, a string, the shared
  sizes) and the paper itself (`paper_sheet.dart`). It imports no feature. Since 2026-12-02 the folder also holds
  the board's prepared EMPTY STATE (`empty_corkboard.dart`): the same framed cork with nothing on it but one white
  note on a flame pin (a line of capitals, a title, a sentence), as a piece (`PinnedNote`), a board
  (`EmptyCorkboard`) and a whole tab (`EmptyCorkboardTab`, which fills the screen between the header and the tab bar
  and has no chips). Only the two corkboard tabs may use it; its first use is the server build's two "not connected
  yet" tabs. Its keys: `corkboard-empty`, `corkboard-empty-note`. `core/widgets/rating_line.dart` draws a
  person's rating as a gold star and words ("4.6 from 5 students").
- `core/storage/` — the one phone-storage handle every feature uses (and, since slice 5, `takePerPhoneList`, which
  hands a list an older build kept for the whole phone to the student signed in). `core/util/seed.dart` — the one recipe that
  turns an id into a number that never changes (a listing's picture and a business card's tilt both use it).
- `features/listings/` — items for sale. `data/`: the model, the 45 demo listings (and 3 at the made-up Sample
  College), search + filters + best match, viewing history, saved ids, Home's rows (`home_feed.dart`), the words
  for time and money (`listing_words.dart`), the post form's rules (`listing_draft.dart`), and the writes (post,
  edit, delete, bid; kept in memory only; no backend yet). `presentation/`: the Home screen, the listing card (one widget, four shapes), the drawn pictures under
  `tiles/`, the filters sheet, the bid/offer sheet, the listing's own page, the post form, and the "See all" page.
- `features/businesses/` — student-run services. `data/`: the model (owner, college, status), the 24 demo
  businesses (plus one waiting per college and two at Sample College), what each person may see
  (`businesses_providers.dart`: the Hub, bookmarks, my services, the admins' views), the form's rules
  (`service_draft.dart`), the writes (`service_writes.dart`: create, edit, delist, approve, turn down), search
  (`service_search.dart`), the bookmarked ids (their own storage key), the category icons. `presentation/`: the
  Service Hub and its glass filter strip, the board's layout arithmetic (`board_layout.dart`; the drawn cork, frame,
  pins, thread and tape it uses are in `core/widgets/corkboard/` since slice 5), the paper (`business_card.dart`), the flyer
  (`business_flyer.dart`), the service form, Account's services section, the Services tab of Bookmarks, Home's
  services results and the admin review queue.
- `features/bookmarks/` — the Bookmarks tab: a FRAME (Items | Services) that imports neither world. The Items tab is
  `features/listings/presentation/bookmarked_items_tab.dart` (with `listings/data/bookmarked_listings.dart`; it was
  `features/saved/` until slice 3), the Services tab `features/businesses/presentation/bookmarked_services_tab.dart`.
- `features/admin/` — the admin dashboard: a FRAME; its sections are `businesses/presentation/service_review_queue.dart`
  and `listings/presentation/admin_listings_section.dart`. Since 2026-12-02 it also holds the developer and staff
  dashboards (`/dev`, `/staff`) and the public status page (`/status`), with their own `data/` folder; the last
  section of this file describes them.
- `features/auth/` — people and signing in. `data/` imports no feature (both kinds of data read it): the account
  (`account.dart`), the colleges (`tenants.dart`), the majors, the wizard's rules (`account_rules.dart`), the
  password hash (`password_hash.dart`), the accounts on this phone (`accounts_repository.dart`), the demo people
  and their one-tap sign-ins, who is signed in (`session.dart`), and since slice 5 everyone's ratings
  (`ratings.dart`). `presentation/`: the login screen, the
  wizard (`onboarding/`, one file per step plus the shared frame and the draft) and the Try-the-demo sheet.
- `features/account/` — the Account page: a FRAME that imports neither listings nor businesses; the router hands it
  its items section (`features/listings/presentation/my_items_section.dart`), its services section and the Business
  Owner chip (`features/businesses/presentation/my_services_section.dart`). `features/settings/` — Settings.
- `features/messages/` — the Chats tab, Chat Archives (since slice 4). `data/`: a conversation as ONE student's
  copy (`conversation.dart`, with its subject as plain values: item or service, id, title, page address), a message
  and its status (`chat_message.dart`: Sending / Sent / Failed, an optional Bounty tag for slice 5), the store and
  the writes (`messages_repository.dart`: send, try again, pin, unpin, delete your copy, mark read), the simulated
  students' lines (`demo_peers.dart`). `presentation/`: Chat Archives (`chats_screen.dart`), the swipe row
  (`swipe_actions.dart`), one conversation (`conversation_screen.dart`) and the helper both worlds call to open the
  message sheet (`message_someone.dart`). It imports neither listings nor businesses; they import it.
- `features/notifications/` — since slice 4: one list per student (`data/notifications_repository.dart`, which also
  holds the banner on show), the simulated bookmarks on what you post (`data/simulated_interest.dart`), the bell's
  page (`presentation/notifications_screen.dart`) and the banner (`presentation/notification_banner.dart`, put around
  the router in `app.dart`). It imports neither world; both import it.
- `features/bounties/` — the Bounty Board (since slice 5). `data/`: a Looking For request (`bounty.dart`: what, item
  or service, details, the most they would pay, status Open / Settled / Taken down, the claims), the form's rules
  (`bounty_draft.dart`), the demo requests (`demo_bounties.dart`), what each student sees (`bounties_providers.dart`),
  the writes (`bounty_writes.dart`: post, edit, claim, settle with a rating, take down), the suggestions' words and
  how the two finders' answers are put together (`bounty_suggestions.dart`), a request as a chat's subject
  (`bounty_chat.dart`) and the simulated claim (`simulated_claims.dart`). `presentation/`: the board and its chips
  (`bounty_board_screen.dart`), its layout arithmetic (`bounty_board_layout.dart`), the paper (`bounty_note.dart`),
  a request full screen (`bounty_detail.dart`), the form (`post_bounty_screen.dart`), the suggestions sheet, the
  settle page and Account's requests section. It imports neither listings nor businesses: the router hands the form
  the two finders (`listings/data/listing_suggestions.dart`, `businesses/data/service_suggestions.dart`).

## How Home works, in five sentences

Home is the whiteboard: filters, search, magnifier, then rows titled in Benny's words (`home_feed.dart` decides
what goes in each row; a row with nothing in it is left out and the numbers close up). Every listing gets a drawn
picture instead of a photo (`presentation/tiles/`): the title is matched against a table of words, and the picture
is cut from one of four paper colours picked by a formula from the listing's id, so a listing looks the same
everywhere. Search and filters are live (every keystroke and chip changes the page at once); with either on, the
rows give way to a two-column grid, ranked best match first while words are typed. Tapping a card opens the
listing's page and its picture flies there; "Place bid" places a real bid (in the phone's memory), while "Message
seller" and "Make offer" still end in a confirmation saying nothing was sent (chats arrive in slice 4). The round
"+" beside the tab bar opens the form, and a posted listing lands on Home at once (in the phone's memory only,
until the AWS backend arrives).

**The Post button is on** (decided by the SRS, 2026-10-25): one line at the top of
`lib/core/router/app_shell.dart` (`showPostButtonOnHome`).

## Listings since SRS slice 2: price modes, auctions, deleting, search, filters, outcomes

- **Three price modes** (SRS 3.2): the form's switch is Price · Free · Auction (`SaleFormat` in `listing.dart`). An
  auction asks for a starting bid, a minimum bid increase ($5 to start) and when bidding ends: four quick choices,
  or an exact date and time on the iPhone's own wheels (inside the form), between 1 hour and 1 week away. The lowest next bid is the
  starting bid until someone bids, then the top bid plus the auction's own increase (`nextBidFloor`).
- **Form feedback** (SRS 4.1.1): required fields say "Required"; the button is never grey; pressing it with
  something wrong puts a red outline and one plain sentence under each wrong field, scrolls to the first, and keeps
  everything typed. The rules live in `listing_draft.dart` (`problems`), so the form and the pretend server check
  the same ones.
- **Every write answers with an Outcome** (SRS 4.4; `core/demo/outcome.dart`): Succeeded, Invalid (a sentence per
  field), NotAllowed (only the owner may edit or delete, SRS 5.2; nobody bids on their own), or Failed (no
  connection, or a network filter). The writes are `ListingWrites` in `listings_providers.dart`: post, saveEdit,
  remove, bid. A failure shows a red sentence above the button, which becomes "Try again"; nothing typed is lost.
- **Deleting** (SRS 3.2): the edit form has a delete button top right; it asks once more ("Delete this listing?",
  Confirm). The listing turns Unbrowsable: it leaves Home, search and My listings at once, while anyone who
  bookmarked it sees "Item No Longer Available" over its picture for 30 days and can still open it (a banner, no
  actions). After 30 days nothing shows it.
- **Two students at once** (SRS 6.2): a bid made against a top bid someone has since beaten is refused with the new
  lowest bid, and the sheet moves up to it.
- **Search and filters** (SRS 3.3, 4.1.2): every word typed must be found; a word in the title counts most, then the
  course, the category, the description and the seller (`relevance` in `listing_filters.dart`). The sheet adds a
  price range (two boxes, with the bands as shortcuts), the formats Priced · Free · Auction, and "Best match" as the
  first sort. Every filter that is on shows as a chip over the results; tapping one takes it off.
- **Colleges** (SRS 1.2): every listing has a `tenantId`. A student browses and opens only their own college's
  listings; the made-up "Sample College (demo)" has three of its own.
- **The camera** (SRS 4.2): on a phone with one, "Photo" asks Take photo or Choose from library; the Simulator has
  none, so it goes straight to the library.
- **Demo controls** (Settings, demo build only, nothing saved): Connection (Normal / No connection / Blocked by a
  network filter, `core/demo/demo_network.dart`), Clock ("Jump ahead 31 days", `core/demo/demo_clock.dart`), and
  Rival bidder (a made-up student bids 3 seconds after a bid sheet opens, `core/demo/demo_simulation.dart`).

**Keys the slice-2 tests use**: `post-sale-kind`, `post-free-note`, `post-increase`, `post-length-<name>`,
`post-end-pick`, `post-end-wheels`, `post-end-words`, `post-error-<field>`, `post-failure`,
`post-delete`, `post-not-yours`, `delete-confirm`, `delete-cancel`, `confirm-problem`, `photo-source-camera`,
`photo-source-library`, `amount-helper`, `amount-problem`, `detail-next-bid`, `detail-auction-rules`,
`detail-unavailable`, `unavailable-veil`, `filter-price-min`, `filter-price-max`, `filter-format-<name>`,
`active-price`, `active-format-<name>`, `sort-bestMatch`, `settings-demo-connection`, `connection-<name>`,
`settings-demo-clock`, `settings-demo-jump`, `settings-demo-rival`.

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
businesses only, and a bookmarked service is stored under the businesses' own key and shows in the Services tab of
Bookmarks, never in its Items tab. (Since slice 3 the flyer's pin is the SRS bookmark, top right of the paper, and
the strip's "Pinned" chip is "Bookmarked"; see the slice-3 section below.)

**The featured business is the most-vouched one** (a placeholder rule; the count itself is never shown), and the
board never links to, counts or saves a listing (AGENTS.md rule 7).

**Keys the Services tests use**: `board-filter-strip`, `board-chip-<all|bookmarked|categoryName>`, `corkboard`,
`business-featured`, `business-<id>`, `board-group-<categoryName>`, `board-empty`, `flyer-close`, `flyer-category`,
`flyer-name`, `flyer-description`, `flyer-price`, `flyer-hours`, `flyer-area`, `flyer-owner`, `flyer-bookmark`,
`flyer-status`, `flyer-gone`, `flyer-paper`, `flyer-message`, `flyer-message-button`, then the message sheet's
`message-box`, `message-send`, `sheet-confirmation`, `sheet-done`.

## Services since SRS slice 3: create, review, edit, delist, bookmarks, the admin dashboard

- **Create Service** (SRS 3.4): a row on Account opens the service form (name, kind of service, what you do, price,
  hours, where; every field "Required", a sentence under each wrong one, phone numbers refused). "Send for review"
  puts it in the review queue as **Waiting for review**: on the owner's Account, never on the Service Hub or in
  search. Approved, it goes on its college's Hub at once and its owner gets the **Business Owner** chip.
- **Review** (SRS 2.3 C, 4.1.4): "Try the demo" offers **Lander College staff** (Lander's data only) and **Developer
  (all colleges)** (every college, or one picked in the dashboard). Admin accounts see only the dashboard (plus
  Settings and a flyer preview); a student who asks for `/admin` is sent Home. The dashboard names the role and the
  college ("College staff · Lander College"), lists the waiting services with Preview, Turn down (a reason is
  required; the owner reads it on Account, edits and sends again) and Approve, and counts services and listings by
  status. The providers and the writes check role and college on their own, so no screen can show or change more.
- **Edit** (SRS 3.4): Edit on Account opens the same form; the service keeps its id, so the Hub, Home's search and
  Bookmarks show the new words at once.
- **Delist** (SRS 3.4): Delete on Account (or the form's delete button) asks once more; the service turns
  **Unlisted**: off the Hub, search and Account at once; anyone who bookmarked it sees it under a veil, "Service No
  Longer Available", for 30 days, can still open it (no Message), and then it is gone (the services read the demo
  clock from `core/demo/`, so "Jump ahead 31 days" shows it).
- **Bookmarks** (SRS 3.3, 3.6): a frame with an **Items | Services** switch; each world keeps its own list
  (since slice 5 one per student: `lcm.listings.saved_ids.<account>`, `lcm.businesses.bookmarked_ids.<account>`; the
  phone-wide lists of earlier builds, and the old `lcm.businesses.pinned_ids`, go to the student signed in when the
  app first opens). The flyer's bookmark, top right, adds a service; the same button, or the one on its poster in
  Bookmarks, removes it, with Undo.
- **Search** (SRS 3.3): words typed on Home also find services (name counts most, then kind, description, price,
  owner, where), shown in their own section above the listings.
- Every write answers with an Outcome (SRS 4.4), and the demo Connection control makes each one fail with its
  sentence and a Try again.

**Keys the slice-3 tests use**: `account-create-service`, `account-services`, `account-no-services`,
`account-service-<id>`, `account-service-status-<id>`, `account-service-edit-<id>`, `account-service-delete-<id>`,
`account-business-owner`, `service-<name|description|price|hours|area>`, `service-category-<name>`,
`service-error-<field>`, `service-intro`, `service-review-note`, `service-cancel`, `service-delete`,
`service-delete-confirm`, `service-delete-cancel`, `service-not-yours`, `service-submit`, `service-missing`,
`service-failure`, `bookmarks-switch`, `bookmarks-tab-<items|services>`, `bookmarks-services-summary`,
`bookmarks-services-empty`, `bookmarked-service-<id>`, `bookmarked-service-disc-<id>`, `service-unavailable-veil`,
`results-services`, `result-service-<id>`, `results-no-listings`, `admin-settings`, `admin-name`, `admin-context`,
`admin-scope`, `admin-college-switcher`, `admin-college-<all|id>`, `admin-queue`, `admin-queue-empty`,
`admin-queue-<id>`, `admin-preview-<id>`, `admin-reject-<id>`, `admin-approve-<id>`, `admin-reject-reason`,
`admin-reject-error`, `admin-reject-failure`, `admin-reject-confirm`, `admin-reject-cancel`, `admin-services-counts`,
`admin-services-<status>`, `admin-services-delisted`, `admin-delisted-<id>`, `admin-listings-counts`,
`admin-listings-<status>`, `admin-listings-removed`, `admin-removed-<id>`, `admin-sign-out`, and the demo sheet's
`demo-sign-in-demo-staff`, `demo-sign-in-demo-developer`.

## Messages and notifications since SRS slice 4

- **Sending** (SRS 3.5, Sending A Message): "Message seller" on an item, Message (or the tear-off strip) on a service's
  flyer, opens the message sheet. Send puts the words into a conversation about that item or service (one per
  student, item and other student; a second message continues it). The button says "Sending…" until the demo
  server accepts it (SRS 4.4: never "sent" before that); then "Message sent" with **Open chat**. With Settings → Demo
  controls → Connection on No connection or Blocked by a network filter, it fails with that sentence, keeps the
  words in the box, and Try again sends the same message (never a second copy). "Make offer" sends "Offer: $40" the
  same way (plan 2.7).
- **The other student is simulated** (plan section 4): the 14 demo sellers and 28 service owners are people in
  `features/auth/data/people.dart` nobody can sign in as; one answers 3 seconds after LCM accepts your message
  (`demo_peers.dart`). A message to a real account on this phone (Yoni, or one made in the wizard) gets no automatic
  answer: sign in as that student to read it. Settings → Demo controls → Simulated students switches the answers off.
- **Chat Archives** (SRS 3.5): the Chats tab lists your conversations, a PINNED group on top, then the rest, newest
  first. Each row: the other student, what it is about ("Item · Desk lamp"), the newest message ("You: …", or "Not
  sent: …" in red), when, and the unread count. Swipe a row left for **Pin** (or **Unpin**) and **Delete**; hold a row
  for the same two; VoiceOver offers both as actions. Delete asks twice ("Delete this conversation?", then "Delete
  for good?") and removes only your copy: the other student keeps theirs, and a new message from them starts a fresh
  copy for you.
- **A conversation** (SRS 3.5, Continuing; 4.1.3): over the tabs, the other student's name in the title, a glass chip
  under the header naming what it is about (it opens the item or flyer), the messages with the newest at the bottom,
  "Sending…" then "Sent" under your latest, a failed one outlined in red with its reason and Try again, one calm line
  at the top when the other student is simulated, and the text box with a round Send button.
- **Notifications** (SRS 3.3, 3.5; plan 2.8): a new message, a bookmark on your listing or service (a simulated
  student also bookmarks what you post 5 seconds later, and your service when staff approve it), and staff approving
  or turning down your service. Each goes into the recipient's list; for the student signed in now it also shows as
  a calm white banner under the header for five seconds (tap it to open what it is about). The Chats tab counts
  unread messages and a bell beside the gear counts new notifications; the bell opens the list (newest first, "New",
  Mark all as read). Settings → Notifications has one switch per kind (`lcm.notify.messages`, `lcm.notify.bookmarks`,
  `lcm.notify.approvals`): off stops that kind's banner and count, and the list keeps it. Phone (push) notifications
  arrive with LCM's server (SRS 4.3 makes them optional).
- Everything is in the phone's memory: gone when LCM closes, kept when you sign out, so you can sign in as the other
  student and find their copy and their notifications.

**Keys the slice-4 tests use**: the message sheet's `message-box`, `message-about`, `message-note`,
`message-problem`, `message-send`, `sheet-confirmation`, `sheet-open-chat`, `sheet-done`; Chat Archives'
`chats-empty`, `chats-pinned`, `chats-all`, `chat-row-<id>`, `chat-subject-<id>`, `chat-preview-<id>`,
`chat-unread-<id>`, `chat-pin-<id>`, `chat-unpin-<id>`, `chat-delete-<id>`, `chat-choice-pin`, `chat-choice-delete`,
`chat-delete-confirm`, `chat-delete-cancel`, `chat-delete-final`, `chat-delete-final-cancel`; a conversation's
`chat-subject`, `chat-messages`, `chat-message-<id>`, `chat-status-<id>`, `chat-failed-<id>`, `chat-retry-<id>`,
`chat-simulated-note`, `chat-box`, `chat-send`, `chat-gone`; the shell's `shell-notifications`; the banner's
`notification-banner`, `notification-banner-title`, `notification-banner-body`; the bell's page
`notifications-empty`, `notifications-read-all`, `notification-<id>`; Settings' `settings-demo-simulated`.

## How the tabs, signing in, Bookmarks, Account and Settings work

**The five tabs** (SRS conformance plan, section 2.2): Services · Bounties · Home · Chats · Bookmarks, opening on
Home. The page titles are Service Hub, Bounty Board, Home, Chat Archives and Bookmarks. The two corkboard pages sit
on the blue wall, left of Home; the two personal pages are light, right of it. On Home a round glass "+" sits
beside the bar, at its right end, and opens the post form (SRS 3.2); the bar narrows to make room for it, and a tab
label too wide for its fifth (only "Bookmarks", at 130 % text) shrinks a little instead of being cut.

**Sign-in is a mock.** There is no server yet, so: accounts stay on this phone; the password is kept only as a
salted hash (PBKDF2-HMAC-SHA256, 10,000 rounds, a fresh 16-byte salt per account, `password_hash.dart`), never as
typed; the school email's shape is checked against the chosen college's endings, but nothing is emailed; real
sign-in arrives with AWS Cognito. The router sends anyone who is not signed in to the login screen (username and
password; a wrong pair is refused with a sentence, the username stays, and the student may try again as often as
they like), from which "Create an account" opens the wizard: college, school email, username + password (typed
twice), major, then a picture or "Skip" for initials. Each step names its problem under the field it is about and
keeps what was typed when going Back. "Try the demo" (demo build only, `appIsDemo` in `core/app_info.dart`) signs
in with one tap as Yoni Adler, who has no password at all. Keys on the phone: `lcm.auth.accounts` (the accounts,
each with its salt, hash and rounds), `lcm.auth.session` (the signed-in account's id); the first prototype's
`lcm.auth.email` is removed when this build first opens. A new student has no real name (the SRS wizard asks none),
so they appear by their username, and their class year is hidden.

**Bookmarks** (since slice 3 a frame, `features/bookmarks/`, with an Items tab and a Services tab). Its Items tab
(`features/listings/presentation/bookmarked_items_tab.dart`, the old Saved tab) holds listings only:
`listings/data/bookmarked_listings.dart` turns the saved ids
(the listings' own key, one per student since slice 5: `lcm.listings.saved_ids.<account>`) into listings, sorts them (Recent, Ending soon, Price) and splits
them into "Auctions you are watching" (live auctions, as tickets) and the rest (a grid). The whole page is one
value, `SavedPage`, with its own `==`, so the once-a-minute clock redraws the tab only when something on it changed.
Tapping a filled bookmark takes the listing off the page, and a toast offers Undo for four seconds. With nothing
saved it shows a drawn bookmark and one button back to Home.

**Account and Settings** slide in over the tabs (`core/widgets/pushed_page.dart`). Account shows the signed-in
student (picture or initials, name or username, major, "Verified Lander student"), then the sections the router
hands it (today the items section: three counts, "Post a listing", the student's own listings with Edit, which opens
the post form filled in and saves under the same id, and the pickup spot), then DETAILS (username, college, school
email, major, class year when known) and Sign out, which asks first; signing out forgets who was signed in and the
router returns to the login screen, while the accounts and bookmarks stay on the phone. Settings keeps each choice
on the phone under its own key: the glass style (`lcm.glass.style`), four notification switches (`lcm.notify.*`:
messages, bookmarks on my posts, service approvals, and since slice 5 replies to my Looking For posts; since slice 4
they stop or allow that kind's banner and count),
the usual pickup spot (`lcm.listings.pickup_spot`; the
spots are in `features/listings/data/pickup_spots.dart`) and haptics (`lcm.feel.haptics`); About reads the version
from `core/app_info.dart`, which a test keeps equal to `pubspec.yaml`.

**Keys the tests use**: the login screen's `sign-in-card`, `sign-in-title`, `login-username`, `login-password`,
`login-username-error`, `login-password-error`, `login-error`, `login-submit`, `login-create`, `login-demo`, the
demo sheet's `demo-sign-in-<accountId>`; the wizard's `onboarding-back`, `onboarding-step`, `onboarding-card`,
`onboarding-continue`, `college-<id>`, `college-error`, `onboarding-email`, `onboarding-email-helper`,
`onboarding-email-error`, `onboarding-<username|password|repeat>` and each one's `-error`, `major-<name>`,
`major-error`, `onboarding-avatar`, `onboarding-pick-photo`, `onboarding-remove-photo`, `onboarding-photo-error`,
`onboarding-skip`; Bookmarks' `saved-summary`, `saved-sort`, `saved-sort-<recent|endingSoon|price>`,
`saved-auctions`, `saved-others`, `saved-empty`, `card-saved-<id>`, `card-saved-auctions-<id>`, `save-saved-<id>`,
`save-saved-auctions-<id>`, `toast`, `toast-action`; the empty Chats tab's `chats-empty`; the shell's
`shell-account`, `shell-settings`, `shell-post`, `shell-tab-bar`, `tab-<label>`, `tab-label-<label>`, the avatar's
`avatar-photo`, and the pushed pages' `page-back`; Account's `account-avatar`, `account-name`, `account-username`,
`account-major`, `account-verified`, `account-stat-<listings|saved|viewed>`, `account-post`,
`account-listing-<id>`, `account-edit-<id>`, `account-no-listings`, `account-pickup`, `account-college`,
`account-email`, `account-sign-out`, `sign-out-confirm`, `sign-out-cancel`; Settings' `glass-style-picker`,
`settings-notify-<messages|bookmarks|approvals|lookingFor>`, `settings-pickup`, `pickup-<spot>`, `settings-haptics`,
`settings-version`, `settings-team`, `settings-demo-data`, `settings-demo-server`.

## The Bounty Board, ratings, and bookmarks per student (SRS slice 5)

- **The board** (SRS 2.2, 3.7): the Bounties tab is a corkboard on the blue wall, drawn with the Service Hub's own
  cork (moved into `core/widgets/corkboard/`, so the board imports no businesses file). A masthead, a white card with
  the board's one main button, **Post what you're looking for**, and a sticky yellow note for every open request of
  your college, newest first: ITEM or SERVICE, what is wanted, the details, the most they would pay, who asked and
  when, and its status ("Open · 1 claim"; "Your request · …" on your own, which also hangs on a flame pin). Chips:
  All · Items · Services.
- **Posting** (SRS 3.7, Post A Bounty; SRS 2.2): the form asks what you need, item or service, the details and the
  most you would pay (whole dollars; $0 means "hoping for free"); every field says Required and a wrong one gets a
  sentence. **Confirm** first looks for up to five items and services already on LCM that may be it (words of the
  request found at the start of a word in a title, course, category, name or description; the two kinds take turns,
  the kind you asked for first). If there are any, a sheet lists them: tap one to open it (the form keeps your words),
  or **Post anyway**. With none, it posts at once.
- **Claiming** (SRS 3.7): a note opens the request full screen. **Claim Bounty** opens the message sheet; Send records
  your claim and sends the message tagged **Bounty**, which tells the requester ("… claimed your Looking For post",
  under the new Settings switch Replies to my Looking For posts). Several students may claim one request. A simulated
  seller (for an item) or service owner (for a service) claims a request you post about 8 seconds later (Settings →
  Demo controls → Simulated students).
- **Settling** (SRS 3.7): on your own request, or beside it on Account, **Settle Bounty** opens a page: pick who helped
  you, give 1 to 5 stars (each said in words: Poor, Fair, Good, Very good, Excellent), Settle Bounty. The request leaves
  the board for good, the helper is told, and their rating changes everywhere it shows. Account's MY LOOKING FOR POSTS
  also offers **Edit** and **Take down** (asks again) while a request is open.
- **Two at once** (SRS 6.2): any number of claims on an open request are all kept; a claim, or a second settle, that
  arrives after the request was settled or taken down is refused with a sentence and changes nothing.
- **Ratings** (SRS 3.7; SRS 1.2): kept per person in `features/auth/data/ratings.dart` (the demo people start with a few
  made-up ones; ratings given here stay in memory). Shown as a gold star and words on a listing's seller panel, a
  service flyer's RUN BY, the Account page, the top of a chat and a request. The Service Hub's top card is now the
  **TOP RATED** service: the one whose owner has the highest rating (ties: more ratings, then the old most-vouched rule).
- **Bookmarks and the last search are each student's own** (SRS 3.3: kept "in the user's archive collection"): item
  bookmarks under `lcm.listings.saved_ids.<account>`, service bookmarks under `lcm.businesses.bookmarked_ids.<account>`,
  recent searches under `lcm.listings.recent_searches.<account>`; the search box, the filters and the viewing history
  start afresh when someone else signs in. The phone-wide lists of earlier builds go to the student signed in when the
  app first opens (or the first student to sign in), and are then removed from the phone.
- Requests, claims and ratings given here live in the phone's memory, like posted listings; signing out keeps them.

**Keys the slice-5 tests use**: the board's `bounty-board`, `bounty-post`, `bounty-post-card`, `bounty-note-<id>`,
`bounty-note-status-<id>`, `bounty-chip-<all|items|services>`, `bounties-empty`; the form's `bounty-title`,
`bounty-kind-<item|service>`, `bounty-details`, `bounty-budget`, `bounty-error-<field>`, `bounty-intro`,
`bounty-cancel`, `bounty-submit`, `bounty-missing`, `bounty-failure`, `bounty-not-yours`; the suggestions sheet's
`bounty-suggestions`, `suggestion-<item|service>-<id>`, `bounty-post-anyway`, `bounty-keep-editing`; a request's
`bounty-detail`, `bounty-detail-<kind|title|status|details|budget|posted|owner-rating|claimants|claimed|closed|no-claims>`,
`bounty-claim`, `bounty-open-chat`, `bounty-settle`, `bounty-close`, `bounty-gone`; the settle page's `settle-intro`,
`settle-claimant-<id>`, `settle-star-<1-5>`, `settle-stars-words`, `settle-error-<claimant|stars>`, `settle-submit`,
`settle-cancel`, `settle-unavailable`; Account's `account-rating`, `account-requests`, `account-post-request`,
`account-no-requests`, `account-request-<id>`, `account-request-status-<id>`, `account-request-<settle|edit|take-down>-<id>`,
`bounty-take-down-confirm`, `bounty-take-down-cancel`; the ratings' `detail-seller-rating`, `flyer-owner-rating`,
`featured-rating`, `chat-peer-rating`; Settings' `settings-notify-lookingFor`.

## The staff and developer dashboards, and the status page (2026-12-02)

Three new pages, all in `features/admin/` (still a FRAME: it imports neither listings nor businesses):

- **`/dev`, the developer dashboard**, and **`/staff`, the staff dashboard**: ONE screen
  (`presentation/dashboard_screen.dart`) whose cards depend on what the SERVER says the signed-in person may open.
  Staff: the service review queue and their own college's figures. A developer, in this order: Health; AWS
  (database, email, machine, alarms, photo storage, cost); Colleges and figures; Students; Listings; the review
  queue; Sign-ins; the demo college; the activity log. It has TWO LAYOUTS, a phone's and a desktop's ("Two
  layouts, one core", below); on a phone a strip of section chips shows one section at a time.
- **`/status`, "Is LCM up?"** (`presentation/status_screen.dart`): open in EVERY sign-in state, signed out
  included. It asks every 10 seconds whether the server and its database answer. When the database is stopped it
  says what that means and takes the START PASSPHRASE (dots; sent once; never kept, never logged), because nobody
  can sign in while the database is off.

**Two layouts, one core (2026-12-02).** The dashboards and the status page were designed for a phone first; in a
laptop or desktop browser they now have a layout of their own, made for a mouse and a keyboard. Which one shows
depends only on the window's width: from **1024 points** (`AppDesk.from` in `core/theme/app_tokens.dart`) the
desktop layout, below it the phone layout, which did not change.

- **The desktop layout** (`presentation/dashboard_desktop.dart`) is a console. A RAIL is fixed down the left: the
  product and the dashboard's name, who is looking ("Developer · All colleges"), and the sections in groups
  (Overview; System: Health, AWS; Records: Colleges, Students, Listings, Review queue with the number waiting,
  Sign-ins; Tools: Demo college, Activity log); at its foot the public status page and the way back. From 1200
  points wide the rail shows its words (232 wide); between 1024 and 1200 it is icons only (72 wide, each with its
  name in a tooltip) and who is looking is said across the top of the page, so the tables keep the room. Beside
  the rail is ONE PAGE at a time, with its title, one sentence and the page's own button at the right, at most
  1360 points wide.
- **Overview** (`dashboard_desktop_overview.dart`) is the page a developer lands on, and the only one the phone
  does not have: six stat tiles (server and build, database, email, alarms, review queue, students and listings),
  the three daily charts side by side, and the newest lines of the activity log. It SHOWS NOTHING OF ITS OWN: every
  number is one a section already shows, read with that section's own call, and it never reads what the phone
  waits for a tap to read (above all not the month's cost). A test counts the calls.
- **Health, AWS, Demo college** (`dashboard_desktop_system.dart`) are grids of PANELS: three columns from about a
  1280-point window, two below. The panels are the phone's own cards drawing themselves for a mouse.
- **Colleges, Students, Listings, Review queue, Sign-ins, Activity log** (`dashboard_desktop_records.dart`,
  `dashboard_desktop_log.dart`) are TABLES: a toolbar (search, filters, the count), a header row that stays put,
  short rows, the row under the mouse tinted, the row's actions at its end with the one that removes something
  last, apart and red. A table lists every row the server answered with (the phone shows eight and "Show more").
  A student's role is a small menu in its own column; the college filter is a menu too. A value too long for its
  column ends in "…" and shows whole in a tooltip; text on a page can be selected and copied.
- **Confirmations are dialogs** in the middle of the window, not sheets from the bottom edge: the same words and
  the same keys (`showDashSheet` chooses). The box to type in has the keyboard at once, Enter presses the main
  button when it is not grey, Escape or a click outside cancels.
- **The keyboard.** Tab goes through the rail, then the page's header, a table's toolbar, and its rows; Enter and
  Space press what it is on; the down arrow opens a menu. What the keyboard is on gets a two-point outline, and
  only while the keyboard is being used (`deskKeyboardInUse`).
- **The status page** gets a page of its own too: the answer in large type at the left (with the Start form under
  it when the database is off), the "Right now" panel at the right.

How the two layouts stay the same underneath:

- **The cores.** Everything about a list that is not drawing lives in a class both layouts stand on
  (`StudentsCore`, `ListingsCore`, `ReviewCore`, `LoginsCore`, `FiguresCore` in `dashboard_records.dart`;
  `HealthCore` in `dashboard_system.dart`; `ActivityLogCore` in `dashboard_demo_log.dart`): the search and filters,
  the answer, each action and its confirmation. The phone's card and the desktop's table each extend the core and
  only draw.
- **One description per action.** A row's action is written once as a `DashDo` (key, words, what a screen reader
  says, colour, what it does); the phone draws it as a word you can tap, the desktop as a button or an icon.
- **The shared pieces know which layout they are in.** The desktop layout puts one `DashDesktop`
  (`dashboard_layout.dart`) around itself and around each dialog. Inside it a `DashCard` is a panel with its title
  inside, a `DashFact` is a shorter row, a `DashAction` is a button that shows the mouse and the keyboard, a
  `DashTextBox` is 40 tall. So a card built from those pieces shows the same facts and actions in both layouts
  without being written twice.
- **The tests** hold them together: `test/features/admin/dashboard_desktop_test.dart` compares, for the same
  made-up data, the rows and action keys of the phone list with those of the desktop table for every record type,
  and the facts of Health, AWS and the figures one for one.

The desktop's own sizes and its two colours are in `AppDesk` and `AppColors` (`rowHover`, `dangerDeep`,
`scrollThumb`). Its pieces (button, menu, table, panel, tile, chart, dialog) are in
`presentation/dashboard_desktop_parts.dart`.

**The server is the lock.** Any signed-in student can type `/dev`; the page asks the server what they may open
(`getAccess`) and shows "This page is for LCM's developers" and a way Home when the answer is nothing. Every card's
request is checked again on the server. The demo build keeps its old rule on top: a demo student who asks for
`/dev` or `/staff` is sent Home, as with `/admin`.

**One interface, two fillings** (`data/admin_api.dart`), like listings and chat:
`data/serverpod_admin_api.dart` calls the server's `admin` and `operations` endpoints and turns Serverpod's shapes
into the app's own (`data/admin_models.dart`); `data/demo_admin_api.dart` answers the same calls from made-up data
in memory, so the whole dashboard can be clicked through with no server (its database really goes available →
stopping → stopped → starting → available, a few seconds a step; the demo's start passphrase is shown on the demo
status page). `data/admin_providers.dart` says which one runs. A server-build test that opens Account or a
dashboard must hand in `adminApiProvider` (the demo stand-in does: `DemoAdminApi.as(...)`).

**Every answer** is the thing, or an `AdminProblem`: the server's own sentence, shown as it is, of one of four
kinds (invalid entry, not allowed, sign in again, did not get through). "Sign in again" (the server wants a password
typed in the last few minutes) signs out through the sign-in gateway and opens sign-in again, coming back to the
dashboard (`ServerSession.signInAgain`; in a browser the note `lcm.auth.sign_in_again` carries the address across
the two page loads, for five minutes at most).

**Dangerous actions go through one sheet** (`presentation/dashboard_sheets.dart`): what will happen, for a delete
what WOULD be removed (the server's preview), a box for the typed confirmation (the database server's name, the
student's username, the listing's title, the words `clear demo`), a button that stays grey until it matches, and
afterwards what WAS removed and the server's note. The soft action comes first on every row (Close account,
Unlist); "Delete for good" is last, on its own line, at the right, in red (`DashDangerLine`; the same for "Stop
database", "Remove sign-in" and "Clear the demo college"). A sheet is as tall as its words need; on a phone one with
a box to type in rests tall, scrolls, and keeps its box, its button and "Cancel" above the keyboard (a glass sheet
does not move when the keyboard comes up, so the sheet makes the room itself: `DashSheetBody`,
`DashTextBox.clearBelow`). In a window too narrow for the desktop layout a sheet is 608 points wide at most, in the
middle of the window (`showLcmGlassSheet`'s `maxWidth`); in the desktop layout the same content is a dialog.

**Stop can be switched off by the server.** The AWS reading says whether the server would accept a Stop at all
(`CloudOverview.stopAllowed`: false while no start passphrase is set on the machine, because nothing could start the
database again). The database card then shows one sentence in place of "Stop database" (`dash-database-stop-off`,
pointing at step 27 of the setup guide). The demo stand-in has one by default; a test sets
`DemoAdminApi.startPassphraseSet = false` to see the other case.

**The cost is never read by itself** (AWS bills a cent per fresh reading): the cost card does nothing until its
button is pressed.

**Ways in.** Demo build: "Try the demo" → Developer (or Lander College staff) → the row at the top of the admin
page; "Is LCM up?" top right of the sign-in screen. Server build: a row on the Account page, shown only when the
server says so (`presentation/dashboard_entry.dart`, handed in by the router), and the same "Is LCM up?" link (also
inside the sign-in card when LCM cannot be reached).

**Browsing the demo college** (server build): while a developer browses another college, the profile carries its
name (`browsingCollegeNameProvider` in `features/auth/data/session.dart`), Home shows one slim banner, "Browsing
... (read only)", with "Back to my college" (`presentation/browsing_banner.dart`, handed to Home by the router), and
the fetched listings start again whenever it changes.

**Keys the dashboard tests use**: the ways in `admin-open-dev`, `admin-open-staff`, `account-dashboard`,
`account-dashboard-<dev|staff>`, `login-status`, `login-status-card`; the page's `dash-context`, `dash-scope`,
`dash-browsing`, `dash-status-link`, `dash-sections`, `dash-section-<name>`, `dash-checking`,
`dash-unreachable`, `dash-not-for-you`, `dash-open-staff`, `dash-open-status`; the cards `dash-<health|database|
email|machine|alarms|storage|cost|colleges|figures|students|listings|review|logins|demo|log>` and `dash-aws-off`,
each with `-loading`, `-problem`, `-retry`, `-sign-in-again` and, for lists, `-empty`, `-search`, `-search-go`; rows
`dash-college-<id>`, `dash-student-<id>`, `dash-listing-<id>`, `dash-review-<id>`, `dash-login-<id>`,
`dash-alarm-<name>`, `dash-log-<id>`; row actions `dash-student-<role-<role>|close|reopen|delete>-<id>`,
`dash-listing-<unlist|restore|delete>-<id>`, `dash-review-<approve|reject>-<id>`,
`dash-login-<resend|remove>-<id>`, `dash-database-<refresh|snapshot|stop|stop-off|stop-note|open-status>`,
`dash-email-<address|add>`, `dash-cost-<unread|read|fresh|amount|read-at>`, `dash-colleges-add`,
`dash-college-<name|short|domains|submit|cancel>`, `dash-demo-<load|browse|back|clear|viewing|none>`,
`dash-log-<refresh|older>`; a sheet's `<prefix>-<title|type-this|typed|preview|permanent|problem|confirm|
sign-in-again|signed-in-again|cancel|done-title|done>` with the prefixes `dash-stop`, `dash-snapshot`, `dash-role`,
`dash-close`, `dash-delete-student`, `dash-unlist`, `dash-delete-listing`, `dash-turn-down`, `dash-remove-login`,
`dash-demo-load`, `dash-demo-browse`, `dash-demo-clear`; the status page's `status-card`, `status-server`,
`status-database`, `status-check-now`, `status-up`, `status-down`, `status-unreachable`, `status-aws-word`,
`status-passphrase`, `status-passphrase-note`, `status-start`, `status-start-problem`, `status-leave`; Home's
`home-browsing-banner`, `home-browsing-words`, `home-browsing-back`.

**Keys only the desktop layout has** (everything above is under the same key in both layouts): the rail `dash-rail`,
`dash-title`, `dash-nav-<overview|health|aws|colleges|students|listings|review|logins|demo|log|figures>`,
`dash-nav-review-count`; a page's `desk-page-title`; the Overview's `dash-overview`, `dash-overview-refresh`,
`dash-overview-<server|database|email|alarms|review|records|aws-off>`, `dash-overview-<signups|listings|messages>`,
`dash-overview-figures`, `dash-overview-log`, `dash-overview-open-<colleges|log>`; the menus
`dash-<students|listings|figures>-college-menu` and `dash-student-role-menu-<id>` (their lines carry the phone's
keys: `-college-all`, `-college-<id>`, `dash-student-role-<role>-<id>`); `dash-try-again`, `dash-go-home`; the status
page's `status-title`.
