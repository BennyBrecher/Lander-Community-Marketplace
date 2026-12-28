// The post-a-listing form: a full page over the tabs, opened by the round "+" beside the tab bar on Home and by
// "Post a listing" on the Account page (SRS 3.2). Spec 4.7.
//
// The body is SOLID (white panels on the pale page): typing never happens on glass. Only the header floats.
// At the top is a live preview on one line: the picture Home will show beside the card's words, redrawn as the
// student types (grey stand-ins until then), with the photo buttons at its end. It stays one line with a photo
// too, so Title, Category and Condition always fit on the first screen.
//
// THE PRICE (SRS 3.2, 4A to 4C): a three-way switch, Price · Free · Auction. Each shows only its own fields (SRS
// 4.1.2, item entry): a price; nothing (Free); or a starting bid, a minimum bid increase ($1 to start) and when
// bidding ends (four quick choices, or an exact date and time, between 1 hour and 1 week away).
//
// FORM FEEDBACK (SRS 4.1.1): the fields that must be filled say "Required" before anything is pressed, and the line
// above the button says what is still needed. Pressing the button with something wrong does not post: each wrong
// field gets a red outline and a plain sentence under it, the form scrolls to the first one, and everything else
// typed stays as it was. Two things are said at once, without waiting for the button, because each answers what the
// student has just done: a dot typed in a box for dollars ("Whole dollars only, no cents."; the box used to drop
// the dot, so 5.50 became $550), and the end-time wheels turning back from a time outside their limits.
//
// THE TWO BUILDS. The button sends the draft through ListingWrites (listings_providers.dart), which answers with an
// Outcome: LCM's server in the server build, a pretend one in the practice copy, where the listing lives in the
// phone's memory until the app is closed. Posted: the listing's own page opens (for a new listing it is told so, and
// then says whether students are looking for it). Failed (no connection; in the practice copy Settings → Demo
// controls → Connection): a red sentence above the button says so, the button becomes "Try again", and nothing typed
// is lost (SRS 4.4, connection failure).
//
// A PHOTO comes from the phone's photo library, or its camera when it has one (SRS 4.2), and is kept in memory with
// the listing. Uploading it waits for the server.
//
// THE SAME FORM EDITS A LISTING. Opened with [PostListingScreen.editingId], it starts filled in from that listing,
// its title reads "Edit listing", and "Save changes" writes the listing back under its original id. Only the
// student who posted it may (SRS 5.2). A delete button sits top right (SRS 3.2, Removing an Item Listing): it asks
// once more, then the listing turns Unbrowsable, and then asks "Did it sell?" (did_it_sell_sheet.dart).
// In the server build the listing is READ IN FULL before the fields show (LCM's loading sign meanwhile; a read that
// failed says so, with "Try again"): a card's short row, which is all My listings may hold, has no description and
// no exact auction numbers, and a form filled from it would save the description empty and the increase as $1.
//
// AN AUCTION BEING EDITED (bidding, 2026-12-27). With bids, its price rules are fixed: the sale-format switch, the
// starting bid, the minimum increase and the end time show greyed and cannot be changed, with one sentence under
// them saying why, and they are saved exactly as they were read. The preview card then shows the auction as it
// stands, "Top bid $8" over "2 bids", on the phone and the laptop: the box below still holds what it started at, and
// the card must not repeat that as if it were the price. With no bid they can change; opening the end-time
// wheels no longer moves an exact end time by itself (only turning a wheel does). Once it has ended there is no form
// at all: the page says so and has one button, "Did it sell?" when it had bids (it takes the listing down and asks
// whether it was handed over), "Delete listing" when nobody bid.
//
// IN THE STUDENTS' LAPTOP FRAME the form is two columns under a bar (a back control that cancels, the title, and
// "Delete listing" when editing): the fields in a column of a width a form reads well at, and the live preview beside
// them with the photo buttons under it. The preview STAYS where it is while the fields scroll past it
// ([_FieldsBesidePreview]), so what is being typed far down the form still shows in it. A box for a number or a
// course code is as wide as what goes in it (200 points), and an auction's two numbers, the starting bid and the
// minimum increase, stand side by side. The line of what is still needed and the one button stay at the foot of the
// page, the button as wide as its words, at the right. The same panels, fields, sentences and keys as the phone.
//
// Every box to type in has a name a screen reader says ("Title", "Price, in whole dollars"), on the phone too.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend.dart';
import '../../../core/demo/outcome.dart';
import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/leave_page.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/badge.dart';
import '../../../core/widgets/brand_spinner.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/dashboard/dashboard_desktop_parts.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/discard_changes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/keep_in_view.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/student_desk.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../auth/data/major_providers.dart';
import '../../auth/data/majors.dart';
import '../data/auction_words.dart';
import '../data/category_catalog.dart';
import '../data/category_providers.dart';
import '../data/listing.dart';
import '../data/listing_draft.dart';
import '../data/listing_photo.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import '../data/server_listings.dart';
import '../data/photo_picker.dart';
import '../data/pickup_spots.dart';
import 'did_it_sell_sheet.dart';
import 'listing_card.dart';
import 'listing_detail_screen.dart' show justPostedListingProvider;
import 'tiles/listing_tile.dart';

class PostListingScreen extends ConsumerStatefulWidget {
  const PostListingScreen({this.editingId, super.key});

  /// The id of the listing being edited, or null for a new one. An id that matches no listing is treated as
  /// a new listing.
  final String? editingId;

  @override
  ConsumerState<PostListingScreen> createState() => _PostListingScreenState();
}

/// Why the form refuses to open for editing: another student's listing, one already deleted, or an auction that has
/// ended while its listing is still up.
enum _CannotEdit { notYours, deleted, ended }

class _PostListingScreenState extends ConsumerState<PostListingScreen> {
  ListingDraft _draft = const ListingDraft();

  /// What the form opened with: empty (at the usual pickup spot) for a new listing, the listing for an edit. The form
  /// is changed while [_draft] differs from it, and leaving it then asks first (discard_changes.dart).
  ListingDraft _start = const ListingDraft();

  /// The listing being edited, read once when the form opens. Null for a new listing.
  Listing? _editing;

  /// Set when the listing asked for may not be edited here (another student's, already deleted, or an auction that
  /// has ended).
  _CannotEdit? _cannotEdit;

  /// Server build, editing: true until the listing was read in full, so no field shows what a card's short row has.
  bool _loading = false;

  /// Why that read did not get through, or null.
  Failed? _loadFailure;

  /// True once the button was pressed with something wrong: from then on each wrong field shows its sentence, and
  /// the sentences follow the typing (a fixed field loses its red at once).
  bool _tried = false;

  /// Sentences the pretend server sent back for fields (an Invalid outcome). Cleared by the next change.
  Map<DraftField, String> _serverProblems = const <DraftField, String>{};

  /// The red sentence above the button after a request did not go through, or null.
  String? _failure;

  /// False when the failure was "not allowed": pressing again would fail the same way.
  bool _canRetry = true;

  /// When the end-time wheels were opened (their limits are counted from then), or null while they are closed.
  DateTime? _wheelsOpenedAt;

  /// True from the moment the open wheels turned back from a time outside their limits until the student's next
  /// allowed choice: the sentence about the limits shows under them meanwhile.
  bool _wheelsRefused = false;

  // One controller per text box. A controller holds what was typed.
  final TextEditingController _title = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _increase = TextEditingController();
  final TextEditingController _course = TextEditingController();
  final TextEditingController _description = TextEditingController();

  /// One marker per field that can be wrong, so the form can scroll the first wrong one into view.
  final Map<DraftField, GlobalKey> _fieldKeys = <DraftField, GlobalKey>{
    for (final DraftField field in DraftField.values) field: GlobalKey(debugLabel: 'post-${field.name}'),
  };

  /// The line "Bidding ends …", the one just above the end time's red sentence (see [_scrollTo]).
  final GlobalKey _endWordsKey = GlobalKey(debugLabel: 'post-end-words-line');

  /// The sentence the wheels' refusal shows, and the bar at the form's foot it must not come up behind (see
  /// [_onWheelsRefused]).
  final GlobalKey _endRefusedKey = GlobalKey(debugLabel: 'post-end-refused-line');
  final GlobalKey _barKey = GlobalKey(debugLabel: 'post-submit-bar');

  @override
  void initState() {
    super.initState();
    _increase.text = _draft.increaseText;
    final String? id = widget.editingId;
    if (id == null) {
      // A new listing starts at the student's usual pickup spot, when they have chosen one in Settings.
      final String? usual = ref.read(usualPickupSpotProvider);
      if (usual != null) _draft = _draft.copyWith(pickupSpot: usual);
      _start = _draft;
      return;
    }
    if (usesServer) {
      // The fields wait for the listing in full: the copy held may be a card's short row.
      _loading = true;
      unawaited(_readForEdit(id));
      return;
    }
    _openFor(ref.read(listingByIdProvider(id)));
  }

  /// Server build: reads the listing [id] in full, then fills the form from it.
  Future<void> _readForEdit(String id) async {
    final ListingAnswer answer = await ref.read(serverListingsProvider.notifier).load(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _loadFailure = answer.failure;
      // The store's copy is the read's, with any newer word of its auction; the answer's own stands in for it if
      // the store kept none.
      if (answer.failure == null) _openFor(ref.read(listingByIdProvider(id)) ?? answer.listing);
    });
  }

  /// Fills the form from [listing], the one being edited, or notes why it may not be edited here. Null (no such
  /// listing) leaves the form as a new listing's.
  void _openFor(Listing? listing) {
    if (listing == null) return;
    if (listing.seller.id != ref.read(currentStudentProvider).id) {
      _cannotEdit = _CannotEdit.notYours;
      return;
    }
    if (!listing.isAvailable) {
      _cannotEdit = _CannotEdit.deleted;
      return;
    }
    _editing = listing;
    final Auction? auction = listing.auction;
    if (auction != null && !auction.isLiveAt(_now)) {
      // No form: LCM would refuse every change. The page offers what is left to do.
      _cannotEdit = _CannotEdit.ended;
      return;
    }
    _draft = ListingDraft.fromListing(listing);
    _title.text = _draft.title;
    _price.text = _draft.priceText;
    _increase.text = _draft.increaseText;
    _course.text = _draft.course;
    _description.text = _draft.description;
    _start = _draft;
  }

  bool get _isEdit => _editing != null;

  /// True for an auction that has bids: its sale format, starting bid, minimum increase and end time are fixed, so
  /// the form shows them greyed and sends them back as they were read.
  bool get _rulesLocked => (_editing?.auction?.bidCount ?? 0) > 0;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _increase.dispose();
    _course.dispose();
    _description.dispose();
    super.dispose();
  }

  DateTime get _now => ref.read(listingsClockProvider)();

  void _change(ListingDraft next) => setState(() {
        _draft = next;
        _serverProblems = const <DraftField, String>{};
        // The wheels go with the Auction format, and what they said goes with them.
        if (!next.isAuction) _wheelsRefused = false;
      });

  void _choose(ListingDraft next) {
    playHaptic(ref, Haptic.selection);
    _change(next);
  }

  /// The photo button. On a phone with a camera it asks first: take a photo, or choose one (SRS 4.2). Without a
  /// camera (the iPhone Simulator) it goes straight to the library.
  Future<void> _addPhoto() async {
    final PhotoPicker picker = ref.read(photoPickerProvider);
    if (!picker.hasCamera) return _pickPhoto(fromCamera: false);
    Widget sheet(BuildContext sheetContext) => _PhotoSourceSheet(
          onChoose: (bool fromCamera) => Navigator.of(sheetContext).pop(fromCamera),
        );
    // In a laptop-width window the two choices are a dialog in the middle of it.
    final bool? camera = isDesktopWidth(context)
        ? await showDeskDialog<bool>(context, builder: sheet)
        : await showLcmGlassSheet<bool>(context: context, halfHeight: 260, builder: sheet);
    if (camera == null || !mounted) return;
    await _pickPhoto(fromCamera: camera);
  }

  /// Opens the library or the camera. Choosing a photo puts it on the preview at once; closing without choosing
  /// changes nothing.
  Future<void> _pickPhoto({required bool fromCamera}) async {
    final PhotoPicker picker = ref.read(photoPickerProvider);
    final ListingPhoto? photo;
    try {
      photo = fromCamera ? await picker.takePhoto() : await picker.pickFromLibrary();
    } on PlatformException {
      // The student said no to LCM using the camera or seeing their photos (the iPhone asks once). The other way
      // still works, so the message names it.
      if (mounted) {
        showLcmToast(
          context,
          message: fromCamera
              ? 'LCM cannot use the camera. Choose a photo from your library instead.'
              : 'LCM cannot open your photos. Allow it in the iPhone\'s Settings.',
        );
      }
      return;
    }
    if (photo == null || !mounted) return;
    _choose(_draft.copyWith(photo: photo));
  }

  /// "Pick a date and time": opens the iPhone's own wheels inside the form, starting at the end time the draft has
  /// now, or closes them again. (They sit in the form, not in a sheet: a glass sheet takes every up-and-down drag
  /// for itself, so wheels inside one could not be turned; seen in the simulator, 2026-10-25.)
  void _toggleWheels() {
    if (_rulesLocked) return;
    playHaptic(ref, Haptic.selection);
    if (_wheelsOpenedAt != null) {
      setState(() {
        _wheelsOpenedAt = null;
        _wheelsRefused = false;
      });
      return;
    }
    final DateTime now = _now;
    final _EndTimeRange range = _EndTimeRange(now);
    setState(() {
      _wheelsOpenedAt = now;
      _wheelsRefused = false;
      // An exact end time the draft already holds (an auction being edited came with one) stays as it is until a
      // wheel is turned. Writing the wheels' own rounding of it here changed the deadline of an auction whose wheels
      // were only opened and closed, and LCM judges a changed deadline against its one-hour rule again.
      if (_draft.endsAt != null) return;
      _draft = _draft.endingAt(range.clamp(_EndTimeRange.upToStep(_draft.endTime(now))));
      _serverProblems = const <DraftField, String>{};
    });
  }

  /// The wheels were let go on a time less than an hour or more than a week away and are turning back to the nearest
  /// allowed one. They did it without a word (2026-12-27): now the sentence about the limits shows under them. On a
  /// short phone that line can come up behind the bar at the form's foot, so the page then goes where a rejected end
  /// time takes it ([_scrollTo]); a line already in view moves nothing.
  void _onWheelsRefused() {
    if (!_wheelsRefused) setState(() => _wheelsRefused = true);
    // Measured once the line has been drawn.
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted) return;
      final RenderObject? line = _endRefusedKey.currentContext?.findRenderObject();
      final RenderObject? bar = _barKey.currentContext?.findRenderObject();
      if (line is! RenderBox || bar is! RenderBox || !line.attached || !bar.attached) return;
      final double lineEnd = line.localToGlobal(Offset(0, line.size.height)).dy;
      if (lineEnd > bar.localToGlobal(Offset.zero).dy - AppMetrics.chromeFade) _scrollTo(DraftField.endTime);
    });
  }

  /// The student left the wheels on an allowed time: what the wheels said is answered.
  void _onWheelsAllowed() {
    if (_wheelsRefused) setState(() => _wheelsRefused = false);
  }

  /// The sentences shown under fields right now. Until the button is pressed, only the one about a dot in a box for
  /// dollars: it answers what was just typed, and waiting for the button would leave "5.50" looking taken.
  Map<DraftField, String> _shownProblems(DateTime now) => <DraftField, String>{
        for (final MapEntry<DraftField, String> found in _draft.problems(now: now, editing: _editing).entries)
          if (_tried || found.value == wholeDollarsWords) found.key: found.value,
        ..._serverProblems,
      };

  /// Scrolls so the field [field] sits a little below the header. The end time's red sentence is drawn under the
  /// wheels, and on a small phone the wheels fill what shows below the field's name; so while the wheels are open the
  /// page goes to the line just above that sentence instead, half-way down, and both the wheels and the sentence show.
  void _scrollTo(DraftField field) {
    final bool underWheels = field == DraftField.endTime && _wheelsOpenedAt != null;
    final BuildContext? target = (underWheels ? _endWordsKey : _fieldKeys[field])?.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: underWheels ? 0.5 : 0.25,
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.move,
        curve: AppMotion.moveCurve,
      ),
    );
  }

  /// True between pressing Post and the answer, so a second press does not post the listing twice.
  bool _sending = false;

  Future<void> _post() async {
    if (_sending) return;
    final DateTime now = _now;
    final Map<DraftField, String> problems = _draft.problems(now: now, editing: _editing);
    if (problems.isNotEmpty) {
      // Rejected here, before anything is sent: every wrong field gets its sentence, nothing typed is touched.
      playHaptic(ref, Haptic.error);
      setState(() {
        _tried = true;
        _failure = null;
      });
      _scrollTo(problems.keys.first);
      return;
    }
    final ListingWrites writes = ref.read(listingWritesProvider);
    final Listing? editing = _editing;
    _sending = true;
    final Outcome outcome = await (editing == null ? writes.post(_draft) : writes.saveEdit(editing.id, _draft));
    _sending = false;
    if (!mounted) return;
    switch (outcome) {
      case Succeeded(:final String? id):
        playHaptic(ref, Haptic.success);
        // Saved: the form goes without asking.
        AsksBeforeDiscarding.release(context);
        // A NEW listing: its page is told it was posted a moment ago, and then says whether students are looking
        // for it (listing_detail_screen.dart). Nothing here waits for that: the listing is already posted.
        if (editing == null && id != null) ref.read(justPostedListingProvider.notifier).posted(id);
        // The form gives way to the listing's own page, so posting always ends somewhere real.
        context.pushReplacement(RoutePaths.listing(id ?? editing!.id));
      case Invalid(:final Map<String, String> problems):
        playHaptic(ref, Haptic.error);
        final Map<DraftField, String> byField = <DraftField, String>{
          for (final DraftField field in DraftField.values)
            if (problems[field.name] != null) field: problems[field.name]!,
        };
        setState(() {
          _tried = true;
          _serverProblems = byField;
          // A sentence about something the form has no field line for (the description, say) is shown as the
          // form's own message, so no refusal is ever silent.
          _failure = byField.isEmpty && problems.isNotEmpty ? problems.values.first : null;
          _canRetry = true;
        });
        if (byField.isNotEmpty) _scrollTo(byField.keys.first);
      case NotAllowed(:final String reason):
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = reason;
          _canRetry = false;
        });
      case final Failed failed:
        playHaptic(ref, Haptic.error);
        setState(() {
          _failure = failed.sentence(_isEdit ? 'Not saved' : 'Not posted');
          _canRetry = true;
        });
    }
  }

  /// The delete button (edit only). SRS 3.2: it asks once more, and Delete turns the listing Unbrowsable. The steps
  /// and their words are [deleteAndAsk]'s (did_it_sell_sheet.dart), so that the listing's own page can run the very
  /// same ones ("Take it down" on an auction that ended with no bid).
  Future<void> _delete() async {
    final Listing? editing = _editing;
    if (editing == null) return;
    playHaptic(ref, Haptic.selection);
    await deleteAndAsk(
      context,
      editing,
      // After a delete the form is left first: there is nothing more to save on it, and its "Ready to save" line must
      // not stay behind the question. What follows is asked from the navigator's place, which stays when the form has
      // gone, and its toast shows where the form went back to (Account), where the listing now shows as taken down.
      onDeleted: () {
        if (!mounted) return;
        AsksBeforeDiscarding.release(context);
        leavePage(context);
      },
    );
  }

  /// "Did it sell?" on the page of an auction that ended with bids: it asks once, takes the listing down and asks
  /// whether it was handed over (did_it_sell_sheet.dart). Once the listing is down there is nothing left to do here,
  /// so the page is left, as it is after a delete.
  Future<void> _didItSell(Listing ended) async {
    playHaptic(ref, Haptic.selection);
    await takeDownAndAsk(context, ended);
    if (!mounted) return;
    final Listing? now = ref.read(listingByIdProvider(ended.id));
    if (now == null || !now.isAvailable) leavePage(context);
  }

  /// What the preview card shows while the form is still half empty. [standing] is the auction being edited as the
  /// app holds it now, when it has bids: the card then shows where it stands (its top bid, its bids) and not what it
  /// started at.
  Listing _preview(Seller seller, DateTime now, {Auction? standing}) {
    final ListingDraft d = _draft;
    final int amount = d.isFree ? 0 : (d.price ?? 0);
    return Listing(
      id: 'preview',
      title: d.title.trim().isEmpty ? 'Your title' : d.title.trim(),
      price: amount,
      categorySlug: d.categorySlug ?? otherCategorySlug,
      condition: d.condition,
      description: d.description,
      seller: seller,
      pickupSpot: d.pickupSpot ?? '',
      postedAt: now,
      photoCount: d.photo == null ? 0 : 1,
      photo: d.photo,
      course: d.course.trim().isEmpty ? null : d.course.trim().toUpperCase(),
      auction: !d.isAuction
          ? null
          : standing ?? Auction(currentBid: amount, bidCount: 0, endsAt: d.endTime(now)),
    );
  }

  /// The list of majors changed while the form is open: one that got a new name stays ticked, under that name.
  void _majorsNowCalled(MajorCatalog now) {
    Set<String> called(Set<String> majors) => <String>{for (final String m in majors) now.nowCalled(m)};
    _start = _start.copyWith(majors: called(_start.majors));
    _draft = _draft.copyWith(majors: called(_draft.majors));
  }

  /// The page, which asks before it is left while the form is changed.
  @override
  Widget build(BuildContext context) => AsksBeforeDiscarding(changed: _draft != _start, child: _page(context));

  Widget _page(BuildContext context) {
    // Server build: the listing is being read in full, or that read did not get through.
    final Failed? loadFailure = _loadFailure;
    if (_loading || loadFailure != null) {
      return PushedPage(
        title: 'Edit listing',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: loadFailure == null
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpace.s32, vertical: AppSpace.s40 + AppSpace.s24),
                    child: Center(child: BrandSpinner(key: Key('post-loading'), size: AppMetrics.spinnerPage)),
                  )
                : EmptyState(
                    key: const Key('post-load-failed'),
                    icon: AppIcons.connection,
                    title: 'This listing did not load',
                    message: loadFailure.plainSentence,
                    actionLabel: 'Try again',
                    actionKey: const Key('post-load-retry'),
                    onAction: () {
                      setState(() {
                        _loading = true;
                        _loadFailure = null;
                      });
                      unawaited(_readForEdit(widget.editingId!));
                    },
                  ),
          ),
        ],
      );
    }

    final _CannotEdit? cannot = _cannotEdit;
    final Listing? ended = cannot == _CannotEdit.ended ? _editing : null;
    if (ended != null) {
      // An auction that has ended: nothing about it can change. With bids its seller says whether it was handed
      // over; with none, all that is left is to take it down.
      final bool hadBids = (ended.auction?.bidCount ?? 0) > 0;
      return PushedPage(
        title: 'Edit listing',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              key: const Key('post-ended'),
              icon: AppIcons.bids,
              title: 'This auction has ended',
              message: auctionEndedNoEditWords,
              actionLabel: hadBids ? didItSellTitle : 'Delete listing',
              actionKey: Key(hadBids ? 'post-did-it-sell' : 'post-delete'),
              onAction: hadBids ? () => unawaited(_didItSell(ended)) : () => unawaited(_delete()),
            ),
          ),
        ],
      );
    }
    if (cannot != null) {
      // SRS 5.2: only the student who posted a listing may change it.
      return PushedPage(
        title: 'Edit listing',
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: EmptyState(
              key: const Key('post-not-yours'),
              icon: AppIcons.edit,
              title: cannot == _CannotEdit.notYours ? 'Not your listing' : 'This listing was deleted',
              message: cannot == _CannotEdit.notYours
                  ? 'Only the student who posted a listing can edit it.'
                  : 'A deleted listing cannot be edited.',
            ),
          ),
        ],
      );
    }

    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Seller seller = ref.watch(currentStudentProvider);
    final DateTime now = ref.watch(listingsNowProvider);
    // The majors offered: the list the sign-up asks from. A major the listing being edited has, or one ticked here,
    // that is not on that list (any more) keeps its chip, so that it can be seen and taken off.
    final MajorCatalog majorList = ref.watch(majorCatalogProvider);
    ref.listen(majorCatalogProvider, (MajorCatalog? _, MajorCatalog now) => setState(() => _majorsNowCalled(now)));
    final List<String> majors = <String>{...majorList.open, ..._start.majors, ..._draft.majors}.toList();
    final ListingDraft d = _draft;
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    // The top-level category picked (the family of what the listing is filed under), and the "Type" choices under it.
    final String? pickedTop = d.categorySlug == null ? null : catalog.familyOf(d.categorySlug!);
    final List<CatalogCategory> types = pickedTop == null ? const <CatalogCategory>[] : catalog.offeredChildrenOf(pickedTop);
    final bool textbook = pickedTop == textbooksCategorySlug;
    final Map<DraftField, String> problems = _shownProblems(now);
    // The line above the button: in red what failed, or what to fix, what is still needed, or that it is ready.
    final String? barLine = _failure != null
        ? null
        : _tried && problems.isNotEmpty
            ? _fixSentence(problems.length)
            : d.problems(now: now, editing: _editing).isNotEmpty
                ? d.missingSentenceAt(now, editing: _editing)
                : _isEdit
                    ? _draft == _start
                        ? nothingChangedYetWords
                        : 'Ready to save. The listing changes at once.'
                    : 'Ready to post. It will show on Home at once.';
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure);
    // The laptop's layout (see the top of this file).
    final bool desk = StudentDesk.of(context);

    /// The red sentence for [field], under it, or nothing.
    List<Widget> errorFor(DraftField field) => <Widget>[
          if (problems[field] != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(problems[field]!, key: Key('post-error-${field.name}')),
          ],
        ];

    /// [box] with the name a screen reader says for it. (The word above a box is drawn text; a box needs a name of
    /// its own to be announced with.) `container` gives the box an entry of its own, so its name is not run together
    /// with the panel's other words; and the name is a label and nothing more, because said to be a text field as
    /// well it could not join the box's own entry (two "text fields" never merge).
    Widget named(String name, Widget box) => Semantics(container: true, label: name, child: box);

    // An auction with bids: its sale format, its two numbers and its end time show greyed and cannot be changed.
    final bool locked = _rulesLocked;
    // The same auction as the app holds it now (a bid can land while the form is open), for the preview card.
    final Listing? editing = _editing;
    final Auction? held = editing == null ? null : (ref.watch(listingByIdProvider(editing.id)) ?? editing).auction;
    final Auction? standing = held != null && held.bidCount > 0 ? held : null;
    // The switch's parts: the formats LCM offers for a new listing, and the one the listing being edited already has
    // (an auction stays an auction on its own form, whether or not a new one can be posted here).
    final List<SaleFormat> formats = <SaleFormat>[
      for (final SaleFormat format in SaleFormat.values)
        if (offeredSaleFormats.contains(format) || format == _editing?.format) format,
    ];

    /// [part] greyed and out of reach while the auction's rules are fixed; as it is otherwise. [name] is the part's
    /// own, for its key ("post-locked-price").
    Widget fixed(String name, Widget part) => locked ? _Locked(key: Key('post-locked-$name'), child: part) : part;

    /// [part] marked for the laptop page as a box with what belongs under it ([KeepInView]); the phone's is unchanged.
    Widget deskKept(Widget part) => desk ? KeepInView(child: part) : part;

    /// A box for a short answer (a number, a course code): the panel's width on the phone; on the laptop as wide as
    /// what goes in it, at the start of the line.
    Widget short(Widget box) => desk
        ? Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(width: _deskShortBox, child: box),
          )
        : box;

    // The two number boxes and the sentence under the second, built once: the phone stacks them, the laptop sets an
    // auction's two side by side.
    final Widget priceBox = fixed(
      'price',
      named(
        d.isAuction ? 'Starting bid, in whole dollars' : 'Price, in whole dollars',
        FormTextBox(
          key: const Key('post-price'),
          controller: _price,
          placeholder: '0',
          prefix: '\$',
          keyboard: TextInputType.number,
          // Digits, and a dot so that it is not dropped unseen: the sentence under the box answers it.
          formatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(dollarKeys)],
          error: problems.containsKey(DraftField.price),
          onChanged: (String text) => _change(d.copyWith(priceText: text)),
        ),
      ),
    );
    final Widget increaseBox = fixed(
      'increase',
      named(
        'Minimum bid increase, in whole dollars',
        FormTextBox(
          key: const Key('post-increase'),
          controller: _increase,
          placeholder: '$defaultBidIncrease',
          prefix: '\$',
          keyboard: TextInputType.number,
          formatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(dollarKeys)],
          error: problems.containsKey(DraftField.increase),
          onChanged: (String text) => _change(d.copyWith(increaseText: text)),
        ),
      ),
    );
    const Widget increaseMeaning = Padding(
      padding: EdgeInsets.only(top: AppSpace.s8),
      child: Text('Each new bid must beat the top bid by at least this much.', style: AppType.footnote),
    );

    // The form's panels. Both layouts show the same ones: the phone one under the other with the preview first, the
    // laptop the fields in a column with the preview beside them.
    final Widget preview = GroupedPanel(
      label: 'Preview',
      // One line either way, about the picture: without a photo, where the drawing comes from; with
      // one, where it will show. Keeping a line in both states keeps the form's first screen the same
      // (review round 3: without it, the Price heading slid up to sit alone above the Post bar).
      note: d.photo == null
          ? 'No photo? LCM draws one from the title and category.'
          : 'Buyers will see this photo on Home and on its page.',
      children: <Widget>[
        // One line in every state (review round 3): the picture beside the card's words, and the
        // photo buttons at the end. It used to grow into the full standard card once there was a
        // title or a photo, which pushed Condition down under the Post bar.
        _PreviewLine(
          listing: _preview(seller, now, standing: standing),
          hasTitle: d.title.trim().isNotEmpty,
          // Until a price is typed (or Free is chosen), the line says "Price" in grey.
          hasPrice: d.isFree || d.price != null,
          showCategory: d.categorySlug != null,
          hasPhoto: d.photo != null,
          // Beside the fields the preview is a narrow column: the photo buttons go under the line.
          buttonsUnder: desk,
          // The laptop's preview shows the sale format as the card will: an auction's tag and its starting bid.
          formatLook: desk,
          onPick: () => unawaited(_addPhoto()),
          onRemove: () => _choose(d.copyWith(removePhoto: true)),
        ),
      ],
    );

    final List<Widget> fields = <Widget>[
      GroupedPanel(
        label: 'What is it',
        children: <Widget>[
          FormFieldLabel('Title', required: true, key: _fieldKeys[DraftField.title]),
          named(
            'Title',
            FormTextBox(
              key: const Key('post-title'),
              controller: _title,
              placeholder: 'Desk lamp with USB port',
              maxLength: titleMaxLength,
              capitalization: TextCapitalization.sentences,
              error: problems.containsKey(DraftField.title),
              onChanged: (String text) => _change(d.copyWith(title: text)),
            ),
          ),
          ...errorFor(DraftField.title),
          const SizedBox(height: AppSpace.s16),
          FormFieldLabel('Category', required: true, key: _fieldKeys[DraftField.category]),
          InsetChipWrap(
            children: <Widget>[
              for (final CatalogCategory category in catalog.offeredTopLevel)
                InsetChip(
                  key: Key('post-category-${category.slug}'),
                  label: category.name,
                  selected: pickedTop == category.slug,
                  oneOf: true,
                  // Choosing a category files the listing under it, with no Type picked yet.
                  onTap: () => _choose(d.copyWith(categorySlug: category.slug)),
                ),
            ],
          ),
          ...errorFor(DraftField.category),
          // A second, optional picker when the category has kinds of its own: the listing is then filed
          // under the kind picked, or under the category itself when none is.
          if (types.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            const FormFieldLabel('Type', key: Key('post-type-label')),
            InsetChipWrap(
              children: <Widget>[
                for (final CatalogCategory type in types)
                  InsetChip(
                    key: Key('post-type-${type.slug}'),
                    label: type.name,
                    selected: d.categorySlug == type.slug,
                    oneOf: true,
                    // Tapping the Type picked again takes it off, leaving the category itself.
                    onTap: () => _choose(
                      d.copyWith(categorySlug: d.categorySlug == type.slug ? pickedTop : type.slug),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.s16),
          const FormFieldLabel('Condition'),
          InsetChipWrap(
            children: <Widget>[
              for (final ListingCondition condition in ListingCondition.values)
                InsetChip(
                  key: Key('post-condition-${condition.name}'),
                  label: condition.label,
                  selected: d.condition == condition,
                  oneOf: true,
                  onTap: () => _choose(d.copyWith(condition: condition)),
                ),
            ],
          ),
        ],
      ),
      const SizedBox(height: AppSpace.groupGap),
      GroupedPanel(
        label: 'Price',
        children: <Widget>[
          fixed(
            'format',
            KeyedSubtree(
              key: _fieldKeys[DraftField.format],
              child: _SwitchWidth(
                desk: desk,
                // Each of the three parts is a stop for the Tab key, chosen by Enter or Space, with the ring round it
                // (2026-12-17). The switch's own keyboard place is left out: it was one stop for the chosen part only,
                // changed with the arrow keys, and showed no ring. The stops lie over the parts and take no taps.
                // The switch is as wide as its parts need (on a laptop less than its 360-point column, more so with two
                // parts in the server build): the stops lie over the switch only, one over each part (2026-12-17: they
                // were laid over the whole column, so the first ran past the switch and the last was an empty box).
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Stack(
                    children: <Widget>[
                      ExcludeFocus(
                        child: CupertinoSlidingSegmentedControl<SaleFormat>(
                          key: const Key('post-sale-kind'),
                          groupValue: d.format,
                          backgroundColor: AppColors.surfaceSunken,
                          thumbColor: AppColors.surface,
                          onValueChanged: (SaleFormat? format) {
                            if (format != null) _choose(d.copyWith(format: format));
                          },
                          children: <SaleFormat, Widget>{
                            for (final SaleFormat format in formats)
                              format: Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                                child: Text(format.formLabel, style: AppType.subheadStrong),
                              ),
                          },
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: Row(
                              children: <Widget>[
                                for (final SaleFormat format in formats)
                                  Expanded(
                                    child: KeyboardReach(
                                      key: Key('post-sale-kind-${format.name}'),
                                      onPressed: () => _choose(_draft.copyWith(format: format)),
                                      ringRadius: AppRadius.thumb,
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ...errorFor(DraftField.format),
          const SizedBox(height: AppSpace.s16),
          if (d.isFree)
            const Padding(
              key: Key('post-free-note'),
              padding: EdgeInsets.only(bottom: AppSpace.s8),
              child: Text(
                'Free: buyers see "Free" and message you to take it. There is no price to type.',
                style: AppType.footnote,
              ),
            )
          else if (desk && d.isAuction)
            // The laptop: an auction's two numbers side by side, each box as wide as a number. The second column
            // takes the rest of the line, so the sentence under its box is not squeezed.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: _deskShortBox,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      FormFieldLabel('Starting bid', required: true, key: _fieldKeys[DraftField.price]),
                      priceBox,
                      ...errorFor(DraftField.price),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      FormFieldLabel('Minimum bid increase', required: true, key: _fieldKeys[DraftField.increase]),
                      short(increaseBox),
                      increaseMeaning,
                      ...errorFor(DraftField.increase),
                    ],
                  ),
                ),
              ],
            )
          else ...<Widget>[
            FormFieldLabel(
              d.isAuction ? 'Starting bid' : 'Price',
              required: true,
              key: _fieldKeys[DraftField.price],
            ),
            short(priceBox),
            ...errorFor(DraftField.price),
          ],
          if (d.isAuction) ...<Widget>[
            // The phone: the second number under the first.
            if (!desk) ...<Widget>[
              const SizedBox(height: AppSpace.s16),
              FormFieldLabel('Minimum bid increase', required: true, key: _fieldKeys[DraftField.increase]),
              increaseBox,
              increaseMeaning,
              ...errorFor(DraftField.increase),
            ],
            const SizedBox(height: AppSpace.s16),
            FormFieldLabel('Bidding ends', required: true, key: _fieldKeys[DraftField.endTime]),
            fixed(
              'endTime',
              InsetChipWrap(
                children: <Widget>[
                  for (final AuctionLength length in AuctionLength.values)
                    InsetChip(
                      key: Key('post-length-${length.name}'),
                      label: length.label,
                      selected: d.endsAt == null && d.auctionLength == length,
                      onTap: () {
                        _wheelsOpenedAt = null;
                        _wheelsRefused = false;
                        _choose(d.endingAfter(length));
                      },
                    ),
                  InsetChip(
                    key: const Key('post-end-pick'),
                    label: d.endsAt == null ? 'Pick a date and time' : 'Exact time',
                    selected: d.endsAt != null,
                    onTap: _toggleWheels,
                  ),
                ],
              ),
            ),
            if (_wheelsOpenedAt != null)
              _EndTimeWheels(
                range: _EndTimeRange(_wheelsOpenedAt!),
                initial: d.endTime(_wheelsOpenedAt!),
                onChanged: (DateTime at) => _change(d.endingAt(at)),
                onRefused: _onWheelsRefused,
                onAllowed: _onWheelsAllowed,
              ),
            Padding(
              key: _endWordsKey,
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: Row(
                children: <Widget>[
                  const Icon(AppIcons.endTime, size: AppSpace.s16, color: AppColors.inkSecondary),
                  const SizedBox(width: AppSpace.s4 + AppSpace.s2),
                  Expanded(
                    child: Text(
                      'Bidding ends ${endTimeWords(d.endTime(now), now)}',
                      key: const Key('post-end-words'),
                      style: AppType.footnote,
                    ),
                  ),
                ],
              ),
            ),
            ...errorFor(DraftField.endTime),
            // The wheels turned back from a time outside their limits: the field's own sentence says why, in the
            // field's own place, until the next allowed choice. (When the field already shows it, once is enough.)
            if (_wheelsRefused && _wheelsOpenedAt != null && problems[DraftField.endTime] == null) ...<Widget>[
              const SizedBox(height: AppSpace.s8),
              KeyedSubtree(
                key: _endRefusedKey,
                child: const ErrorLine(endTimeLimitsWords, key: Key('post-end-refused')),
              ),
            ],
            if (locked) ...<Widget>[
              const SizedBox(height: AppSpace.s8),
              const Text(lockedRulesNote, key: Key('post-auction-locked'), style: AppType.footnote),
            ],
          ],
        ],
      ),
      // The server build asks for the majors only: its listing table (SDD 5.3) has no column for a course or a pickup
      // spot, so those two could not be kept.
      const SizedBox(height: AppSpace.groupGap),
      GroupedPanel(
        label: 'Details',
        children: <Widget>[
          if (textbook && !usesServer) ...<Widget>[
            const FormFieldLabel('Course'),
            short(
              named(
                'Course',
                FormTextBox(
                  key: const Key('post-course'),
                  controller: _course,
                  placeholder: 'MCON 251',
                  maxLength: 12,
                  capitalization: TextCapitalization.characters,
                  onChanged: (String text) => _change(d.copyWith(course: text)),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
          ],
          const FormFieldLabel('Useful for these majors'),
          InsetChipWrap(
            children: <Widget>[
              for (final String major in majors)
                InsetChip(
                  key: Key('post-major-$major'),
                  label: major,
                  selected: d.majors.contains(major),
                  onTap: () => _choose(
                    d.copyWith(
                      majors: d.majors.contains(major)
                          ? (Set<String>.of(d.majors)..remove(major))
                          : <String>{...d.majors, major},
                    ),
                  ),
                ),
            ],
          ),
          if (!usesServer) ...<Widget>[
            const SizedBox(height: AppSpace.s16),
            const FormFieldLabel('Pickup spot'),
            InsetChipWrap(
              children: <Widget>[
                for (final String spot in pickupSpots)
                  InsetChip(
                    key: Key('post-pickup-$spot'),
                    label: spot,
                    // None is shown chosen until the student picks one (or has a usual spot in Settings).
                    selected: d.pickupSpot == spot,
                    oneOf: true,
                    onTap: () => _choose(d.copyWith(pickupSpot: spot)),
                  ),
              ],
            ),
          ],
        ],
      ),
      const SizedBox(height: AppSpace.groupGap),
      // On a laptop, Tab to the box brings the line under the panel into view with it (core/widgets/student_desk.dart).
      deskKept(
        GroupedPanel(
          label: 'Description',
          note: 'Meet somewhere public on campus. Never share a home address.',
          children: <Widget>[
            named(
              'Description',
              FormTextBox(
                key: const Key('post-description'),
                controller: _description,
                placeholder: 'What should a buyer know? Any marks, what comes with it, when you are free.',
                lines: 5,
                maxLength: 600,
                capitalization: TextCapitalization.sentences,
                onChanged: (String text) => _change(d.copyWith(description: text)),
              ),
            ),
          ],
        ),
      ),
    ];

    final FormSubmitBar submitBar = FormSubmitBar(
      key: _barKey,
      height: barHeight,
      line: barLine,
      failure: _failure,
      label: _failure != null && _canRetry
          ? 'Try again'
          : _isEdit
              ? 'Save changes'
              : 'Post listing',
      onPost: _failure != null && !_canRetry ? null : _post,
      keyPrefix: 'post',
    );

    if (desk) {
      return StudentDeskPage(
        title: _isEdit ? 'Edit listing' : 'New listing',
        // The back control is the phone's "Cancel": it leaves the form.
        lead: DeskIconButton(
          key: const Key('post-cancel'),
          icon: AppIcons.back,
          label: 'Cancel',
          size: AppDesk.control,
          onTap: () => leavePage(context),
        ),
        actions: <Widget>[
          if (_isEdit)
            DeskButton(
              key: const Key('post-delete'),
              label: 'Delete listing',
              icon: AppIcons.delete,
              colour: AppColors.danger,
              onTap: () => unawaited(_delete()),
            ),
        ],
        maxWidth: _deskWidth,
        foot: submitBar,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Padding(
              // The panels set themselves in by 16; 4 more makes the page's 20.
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter - AppSpace.chromeInset),
              child: _FieldsBesidePreview(
                fields: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: fields),
                preview: preview,
                previewWidth: _deskPreviewWidth,
              ),
            ),
          ),
        ],
      );
    }

    return GlassSchemeScope(
      scheme: GlassScheme.light,
      child: GlassScaffold(
        backgroundColor: AppColors.canvas,
        statusBarStyle: GlassStatusBarStyle.dark,
        edgeFade: false,
        // The soft backing: the form fades into the page colour just under the header and just above the Post
        // bar, instead of being sliced by their edges.
        bodyOverlays: <Widget>[
          Positioned.fill(
            child: ChromeBacking(
              topCover: PushedPage.headerBottom(context),
              bottomCover: safe.bottom + barHeight,
            ),
          ),
        ],
        appBar: LcmGlassHeader(
          title: _isEdit ? 'Edit listing' : 'New listing',
          leading: LcmGlassTextButton(
            key: const Key('post-cancel'),
            label: 'Cancel',
            onPressed: () => leavePage(context),
          ),
          // SRS 3.2: "a clearly visible 'delete' button-icon in the top right corner of the form".
          trailing: _isEdit
              ? LcmGlassIconButton(
                  key: const Key('post-delete'),
                  label: 'Delete listing',
                  icon: AppIcons.delete,
                  onPressed: () => unawaited(_delete()),
                )
              : null,
        ),
        bottomBar: submitBar,
        bottomBarHeight: barHeight,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          // The whole form is built even off screen (it is only a few screens long), so a rejected field far above
          // or below can always be scrolled to.
          scrollCacheExtent: const ScrollCacheExtent.pixels(3000),
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + barHeight + AppMetrics.chromeFade,
              ),
              sliver: SliverList.list(
                children: <Widget>[
                  preview,
                  const SizedBox(height: AppSpace.groupGap),
                  ...fields,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The laptop's two columns together: the fields at a width a form reads well at, and the preview beside them.
  static const double _deskPreviewWidth = 360;
  static const double _deskWidth = AppDesk.readingWidth + _deskPreviewWidth + 2 * AppSpace.gutter;

  /// How wide the laptop draws a box for a number or a course code: room for six digits and the dollar sign, or
  /// twelve letters, with air.
  static const double _deskShortBox = 200;

  /// "Fix the 2 fields marked in red. Everything else you typed is kept."
  static String _fixSentence(int count) =>
      'Fix the ${count == 1 ? 'field' : '$count fields'} marked in red. Everything else you typed is kept.';
}

/// A part of the form that shows its answer and cannot be changed: greyed, out of reach of a finger and of the
/// mouse, and no stop for the Tab key. An auction's price rules once it has bids.
class _Locked extends StatelessWidget {
  const _Locked({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeFocus(child: Opacity(opacity: AppMetrics.lockedOpacity, child: child)),
      );
}

/// The laptop's two columns: the form's [fields], which scroll with the page, and the [preview] beside them, which
/// stays where it is. The preview is moved down by exactly as far as the page has scrolled, so on the screen it does
/// not move at all: it keeps its place under the bar from the first field to the last, and never slides under the
/// bar's soft edge. It is moved when the page is painted, not laid out, so scrolling costs no layout.
///
/// A preview too tall for the window (a very short window, very large text) is left to scroll with the fields: kept
/// in place, its end could never be reached.
class _FieldsBesidePreview extends StatelessWidget {
  const _FieldsBesidePreview({required this.fields, required this.preview, required this.previewWidth});

  final Widget fields;
  final Widget preview;
  final double previewWidth;

  @override
  Widget build(BuildContext context) {
    // The page's own scrolling (the desk page's one scroll area).
    final ScrollPosition scrolled = Scrollable.of(context).position;
    // Tab goes down the fields first and then to the photo button beside them, rather than across to it between two
    // lines of chips (each column is one group for the Tab key, in this order).
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Stack(
        children: <Widget>[
          // The fields give the pair its height; the preview's column runs the whole of it.
          Padding(
            padding: EdgeInsets.only(right: previewWidth),
            child: FocusTraversalOrder(
              order: const NumericFocusOrder(1),
              child: FocusTraversalGroup(child: fields),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: previewWidth,
            child: Flow(
              key: const Key('post-preview-pinned'),
              delegate: _StaysInView(scrolled),
              children: <Widget>[
                FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: FocusTraversalGroup(child: preview),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints its one child as far down its column as the page has scrolled (never past the column's end).
class _StaysInView extends FlowDelegate {
  _StaysInView(this.scrolled) : super(repaint: scrolled);

  final ScrollPosition scrolled;

  /// The room kept clear around the child for it to count as fitting the window: the soft edge above the first
  /// field and the room the page leaves under the last.
  static const double _around = AppMetrics.chromeFade + AppSpace.s40;

  /// How far down [child] sits in a column [column] tall.
  double offsetFor(Size column, Size child) {
    if (!scrolled.hasPixels || !scrolled.hasViewportDimension) return 0;
    if (child.height + _around > scrolled.viewportDimension) return 0;
    return scrolled.pixels.clamp(0.0, math.max(0.0, column.height - child.height)).toDouble();
  }

  // As wide as the column, as tall as it likes.
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    final Size child = context.getChildSize(0) ?? Size.zero;
    context.paintChild(0, transform: Matrix4.translationValues(0, offsetFor(context.size, child), 0));
  }

  @override
  bool shouldRepaint(_StaysInView old) => old.scrolled != scrolled;
}

/// The Price · Free · Auction switch's width: the panel's on a phone; on the laptop no wider than three short words
/// need, at the start of the line, so it is not stretched across the column.
class _SwitchWidth extends StatelessWidget {
  const _SwitchWidth({required this.desk, required this.child});

  final bool desk;
  final Widget child;

  static const double deskWidth = 360;

  @override
  Widget build(BuildContext context) => desk
      ? Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: deskWidth, child: child),
        )
      : child;
}

/// The preview: one line in every state. The picture Home will show (the student's photo, or the drawing LCM
/// makes from the title and category), then the card's own words: the small line, the title and the price, with
/// grey stand-ins ("Your title", "Price") until they are typed. At the end, the photo buttons: "Photo" to add
/// one; "Change" and "Remove" once there is one. Above 130 % text the buttons move under the line, so the words
/// keep their width; and so they do wherever the words beside them would be left under 100 points (130 at 130 %).
class _PreviewLine extends ConsumerWidget {
  const _PreviewLine({
    required this.listing,
    required this.hasTitle,
    required this.hasPrice,
    required this.showCategory,
    required this.hasPhoto,
    required this.onPick,
    required this.onRemove,
    this.buttonsUnder = false,
    this.formatLook = false,
  });

  final Listing listing;
  final bool hasTitle;
  final bool hasPrice;
  final bool showCategory;
  final bool hasPhoto;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  /// True puts the photo buttons under the line whatever the text size (the laptop's narrow preview column).
  final bool buttonsUnder;

  /// True shows the sale format the way the card will (the laptop's preview): an auction gets the card's tag on its
  /// picture ("Auction · 3d 0h") and its price line says "Starts at $22", as the change from Price to Auction is
  /// made. (Until 2026-12-15 the preview kept the plain price whatever the format.)
  final bool formatLook;

  /// The picture: a small landscape tile in the proportions of the card's own (172 x 142). At this height, on
  /// the reference phone, the first screen of the form ends in the gap under the Price · Free · Auction switch,
  /// so nothing sits half-faded above the Post bar at rest, with or without a photo.
  static const Size tileSize = Size(120, 100);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final TextStyle placeholder = AppType.subheadStrong.copyWith(color: AppColors.inkTertiary);
    // An auction, when the preview shows the format.
    final Auction? auction = formatLook ? listing.auction : null;
    // An auction that has bids (one being edited): the line says where it stands, in its card's words, on the phone
    // and the laptop alike. It read "Starts at $5" under a top bid of $8 (2026-12-27).
    final Auction? standing = (listing.auction?.bidCount ?? 0) > 0 ? listing.auction : null;
    // The picture and the words are for looking at only (a screen reader reads them from the form below).
    final Widget look = ExcludeSemantics(
      child: Row(
        children: <Widget>[
          SizedBox.fromSize(
            size: tileSize,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ListingTile(listing: listing, corners: const BorderRadius.all(Radius.circular(AppRadius.thumb))),
                if (auction != null)
                  Positioned(
                    key: const Key('post-preview-auction-tag'),
                    left: AppSpace.s4 + AppSpace.s2,
                    right: AppSpace.s4 + AppSpace.s2,
                    bottom: AppSpace.s4 + AppSpace.s2,
                    // Whole on the small picture: it shrinks a little rather than be cut.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: LcmBadge(
                        label: auctionTagWords(auction.endsAt.difference(listing.postedAt)),
                        tone: BadgeTone.timed,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _PreviewKicker(words: kickerChoices(listing, catalog, showCategory: showCategory).first),
                const SizedBox(height: AppSpace.s4),
                // Three lines here, not a card's two: this column is narrower than a card (about 124 points
                // against 172), so a title Home shows whole on two lines still fits whole here.
                if (hasTitle)
                  WholeWordText(cardTitle(listing), maxLines: 3, style: AppType.subheadStrong)
                else
                  Text('Your title', style: placeholder),
                const SizedBox(height: AppSpace.s2),
                if (standing != null) ...<Widget>[
                  Text(
                    'Top bid ${PriceTag.format(listing.currentPrice.toDouble())}',
                    key: const Key('post-preview-top-bid'),
                    style: AppType.priceSmall,
                  ),
                  Text(
                    bidCountWords(standing.bidCount),
                    key: const Key('post-preview-bid-count'),
                    style: AppType.footnote,
                  ),
                ] else if (hasPrice && auction != null)
                  Text(
                    'Starts at ${PriceTag.format(listing.currentPrice.toDouble())}',
                    key: const Key('post-preview-starting-bid'),
                    style: AppType.priceSmall,
                  )
                else if (hasPrice)
                  PriceTag(amount: listing.currentPrice.toDouble(), perMonth: pricedPerMonth(catalog, listing.categorySlug))
                else
                  Text(
                    auction != null ? 'Starting bid' : 'Price',
                    style: AppType.priceSmall.copyWith(color: AppColors.inkTertiary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    // The server build offers no photo yet: uploading needs the server's Photos part, which is not connected.
    final Widget buttons = usesServer
        ? const SizedBox.shrink()
        : hasPhoto
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              _PhotoPill(key: const Key('post-photo-change'), label: 'Change', spoken: 'Change photo', onTap: onPick),
              _RemovePhoto(onTap: onRemove),
            ],
          )
        : _PhotoPill(key: const Key('post-photo-add'), label: 'Photo', spoken: 'Add a photo', onTap: onPick);
    final Widget line = KeyedSubtree(key: const Key('post-preview'), child: look);
    final Widget under = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        line,
        const SizedBox(height: AppSpace.s8),
        Align(alignment: Alignment.centerRight, child: buttons),
      ],
    );
    if (buttonsUnder || MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove) return under;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        // Beside the picture and the buttons the words must keep the width of their longest word at its smallest
        // (see [_PreviewKicker]); where they would not (a 375-wide phone once "Change" and "Remove" stand there, or
        // at 130 % text), the buttons go under the line, as they do at larger text.
        final double words =
            room.maxWidth - tileSize.width - AppSpace.s16 - AppSpace.s12 - _buttonsWidth(context, hasPhoto: hasPhoto);
        if (words < _leastWordsBeside * MediaQuery.textScalerOf(context).scale(1)) return under;
        return Row(
          children: <Widget>[
            Expanded(child: line),
            const SizedBox(width: AppSpace.s12),
            buttons,
          ],
        );
      },
    );
  }

  /// The least room the words keep beside the picture and the photo buttons at the ordinary text size (more, in
  /// step, at a larger one): what the longest category name needs to show whole on its three lines ("SPORTS," /
  /// "HOBBIES &" / "PERSONAL CARE", 97 points), which also keeps a title's words whole. (It was 64, the longest word
  /// "ELECTRONICS" at its smallest, which on a 375 or 393 phone left that name "SPORTS…" and cut titles to a word a
  /// line.) Phones from 440 wide keep the buttons beside the line.
  static const double _leastWordsBeside = 100;

  /// How wide the photo buttons are drawn at this phone's text size: "Photo", or "Change" above "Remove" (the pill's
  /// and the plain button's own margins and icon, [_PhotoPill] and [_RemovePhoto]). None in the server build.
  static double _buttonsWidth(BuildContext context, {required bool hasPhoto}) {
    if (usesServer) return 0;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final TextStyle base = DefaultTextStyle.of(context).style;
    double wordWidth(String label, TextStyle style) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: label, style: base.merge(style)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double width = painter.width;
      painter.dispose();
      return width;
    }

    double pill(String label) =>
        2 * AppCards.insetChipPadding + AppMetrics.discIcon + AppSpace.s8 + wordWidth(label, AppType.subheadStrong);
    if (!hasPhoto) return pill('Photo');
    final double remove = 2 * AppCards.insetChipPadding + wordWidth('Remove', AppType.subhead);
    final double change = pill('Change');
    return change > remove ? change : remove;
  }
}

/// The preview's small line of capitals ("ELECTRONICS · LIKE NEW"), never cut inside a word. It used to be held to
/// one line and faded at the column's edge ("ELECTRONICS · LIKE"), and beside the picture and the photo button a phone
/// leaves the words only 65 to 130 points.
///
/// On one line where the column is wide enough. Where it is not, the category and the condition take a line each,
/// without the dot between them. A category longer than the column wraps between its words, onto three lines at
/// most; the one name that needs more on a narrow phone ends after a whole word with "…" ("SPORTS, HOBBIES &
/// PERSONAL…"). Where a word is wider than the column (a 375-wide phone's 68 points hold "ELECTRONICS" at 9 points,
/// not at 11), every line of it is drawn at the largest size at which that word fits, never under the smallest size
/// of the tab bar's labels.
class _PreviewKicker extends StatelessWidget {
  const _PreviewKicker({required this.words});

  /// The whole line, its parts joined by " · ".
  final String words;

  /// The most lines a part of it takes.
  static const int _partLines = 3;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints room) {
        final TextScaler scaler = MediaQuery.textScalerOf(context);
        final TextStyle measured = DefaultTextStyle.of(context).style.merge(AppType.kicker);
        final TextPainter painter = TextPainter(
          text: TextSpan(text: words, style: measured),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        final bool onOneLine = painter.width <= room.maxWidth;
        painter.dispose();
        const Key key = Key('post-preview-kicker');
        if (onOneLine) return Text(words, key: key, maxLines: 1, softWrap: false, style: AppType.kicker);
        final List<String> parts = words.split(' · ');
        // One size for every line of it: the largest at which its longest word fits the column.
        final TextScaler fitted = WholeWordText.scalerForWholeWords(
          parts.join(' '),
          style: measured,
          maxWidth: room.maxWidth,
          textScaler: scaler,
          smallest: AppType.tabLabelSmallest / AppType.kicker.fontSize!,
        );
        final List<Widget> lines = <Widget>[];
        for (final String part in parts) {
          lines.add(
            Text(
              WholeWordText.fit(
                part,
                style: measured,
                maxLines: _partLines,
                maxWidth: room.maxWidth,
                textScaler: fitted,
              ),
              maxLines: _partLines,
              overflow: TextOverflow.ellipsis,
              textScaler: fitted,
              style: AppType.kicker,
            ),
          );
        }
        return Column(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: lines,
        );
      },
    );
  }
}

/// A photo button: a small flat pill (glass is never used inside the form) with the photo icon, 36 tall in a
/// 44 tap row. "Photo" adds one; "Change" swaps the one chosen.
class _PhotoPill extends StatelessWidget {
  const _PhotoPill({required this.label, required this.spoken, required this.onTap, super.key});

  final String label;

  /// What a screen reader says: the whole job, not just the word on the pill.
  final String spoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget),
          child: Center(
            widthFactor: 1,
            // A stop for the Tab key, pressed by Enter and Space, with the ring round the pill while the keyboard is
            // on it.
            child: KeyboardReach(
              onPressed: onTap,
              child: DecoratedBox(
                decoration: const ShapeDecoration(color: AppColors.insetChipFill, shape: StadiumBorder()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppCards.insetChipPadding, vertical: AppSpace.s8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(AppIcons.addPhoto, size: AppMetrics.discIcon, color: AppColors.brandBlueBright),
                      const SizedBox(width: AppSpace.s8),
                      Text(label, style: AppType.subheadStrong.copyWith(color: AppColors.brandBlueBright)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Remove" under the Change pill: red words, no fill, a 44 tap area. It takes the photo off the listing.
class _RemovePhoto extends StatelessWidget {
  const _RemovePhoto({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remove photo',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('post-photo-remove'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: KeyboardReach(
          onPressed: onTap,
          ringRadius: AppRadius.thumb,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppMetrics.minTapTarget, minWidth: AppMetrics.minTapTarget),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppCards.insetChipPadding),
                child: Text('Remove', style: AppType.subhead.copyWith(color: AppColors.danger)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The two ways to add a photo on a phone that has a camera (SRS 4.2: the camera is offered, never required).
class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet({required this.onChoose});

  /// Called with true for the camera, false for the library.
  final ValueChanged<bool> onChoose;

  @override
  Widget build(BuildContext context) {
    Widget row(Key key, IconData icon, String label, bool camera) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: KeyboardReach(
            onPressed: () => onChoose(camera),
            ringRadius: AppRadius.thumb,
            child: GestureDetector(
              key: key,
              behavior: HitTestBehavior.opaque,
              onTap: () => onChoose(camera),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppCards.formRow),
                child: Row(
                  children: <Widget>[
                    Icon(icon, size: AppMetrics.chromeIcon, color: AppColors.brandBlueBright),
                    const SizedBox(width: AppSpace.s12),
                    Text(label, style: AppType.body),
                  ],
                ),
              ),
            ),
          ),
        );
    return Padding(
      // The top 20 points of a sheet hold its drag handle.
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s20 + AppSpace.s16, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(header: true, child: const Text('Add a photo', style: AppType.title3)),
          const SizedBox(height: AppSpace.s8),
          row(const Key('photo-source-camera'), AppIcons.camera, 'Take photo', true),
          row(const Key('photo-source-library'), AppIcons.photo, 'Choose from library', false),
        ],
      ),
    );
  }
}

/// The limits of the end-time wheels: from 1 hour to 1 week after [from], in whole steps of 5 minutes.
class _EndTimeRange {
  _EndTimeRange(DateTime from)
      : soonest = upToStep(from.add(shortestAuction)),
        latest = upToStep(from.add(longestAuction)).subtract(const Duration(minutes: step));

  /// The wheels turn in steps of this many minutes.
  static const int step = 5;

  final DateTime soonest;
  final DateTime latest;

  /// [time] moved up to the next whole step ("6:02" becomes "6:05"), with seconds dropped.
  static DateTime upToStep(DateTime time) {
    final DateTime whole = DateTime(time.year, time.month, time.day, time.hour, time.minute);
    final int over = whole.minute % step;
    final bool exact = over == 0 && time.second == 0 && time.millisecond == 0;
    return exact ? whole : whole.add(Duration(minutes: step - over));
  }

  /// [time] kept inside the limits.
  DateTime clamp(DateTime time) => time.isBefore(soonest)
      ? soonest
      : time.isAfter(latest)
          ? latest
          : time;
}

/// The exact date and time bidding ends: the iPhone's own wheels (day, hour, minute), inside the form, limited to
/// between 1 hour and 1 week away in steps of 5 minutes. Every turn changes the draft at once; the line under the
/// chips says the result in words.
///
/// THE WHEELS REFUSE A TIME OUTSIDE THOSE LIMITS: let go on one, they turn back by themselves to the nearest allowed
/// time. (It is the hour and minute wheels that turn back. The day wheel offers only days that hold an allowed time,
/// and stops at the first and the last of them.) The form is told ([onRefused]) so it can say why under them, and
/// told again when the student next leaves them on an allowed time ([onAllowed]).
///
/// The picker does not say when it refuses: it reports allowed times and keeps the rest to itself. So this reads the
/// wheels' own scroll notices and keeps the rows they stood on when a time was last reported ([_toldRows]). Wheels
/// that come to rest on other rows than those stand on a time the picker would not report: a refused one. (Rows, and
/// not simply "the last move reported nothing": carrying the hour wheel across noon reports nothing until the AM/PM
/// wheel has followed.)
class _EndTimeWheels extends StatefulWidget {
  const _EndTimeWheels({
    required this.range,
    required this.initial,
    required this.onChanged,
    required this.onRefused,
    required this.onAllowed,
  });

  final _EndTimeRange range;
  final DateTime initial;

  /// Every allowed time the wheels pass or stop on, the ones on their own way back from a refusal too.
  final ValueChanged<DateTime> onChanged;

  /// The wheels were let go on a time outside the limits, and are turning back.
  final VoidCallback onRefused;

  /// The student left the wheels on an allowed time.
  final VoidCallback onAllowed;

  /// Tall enough for five rows of the wheels.
  static const double height = 180;

  @override
  State<_EndTimeWheels> createState() => _EndTimeWheelsState();
}

class _EndTimeWheelsState extends State<_EndTimeWheels> {
  /// The wheels that are turning now.
  final Set<BuildContext?> _turning = <BuildContext?>{};

  /// The row each wheel stood on at its last scroll notice, and at the last notice a time was reported with. A wheel
  /// is in both from the first time it starts: until then it has not moved.
  final Map<BuildContext?, int> _rows = <BuildContext?, int>{};
  Map<BuildContext?, int> _toldRows = <BuildContext?, int>{};

  /// True when the picker reported a time while the scroll notice now being read was on its way up to here.
  bool _told = false;

  /// True when it has reported one since the wheels last came to rest: this turn of the wheels changed the time.
  bool _toldThisTurn = false;

  /// True once a wheel has started turning with no finger on it since the wheels last came to rest.
  bool _startedAlone = false;

  /// True while the wheels turn back after a refusal: the allowed time they stop on is the picker's choice, not the
  /// student's, so what the form says stays.
  bool _turningBack = false;

  /// True when the wheels stand on a time the picker did not report: one outside the limits.
  bool get _outside => _rows.entries.any((MapEntry<BuildContext?, int> wheel) => _toldRows[wheel.key] != wheel.value);

  void _changed(DateTime at) {
    _told = true;
    _toldThisTurn = true;
    widget.onChanged(at);
  }

  /// A wheel started, moved or stopped. The picker has read the same notice first (it is nearer the wheel), so a
  /// time it reports for this move has already arrived.
  bool _onScroll(ScrollNotification notice) {
    final ScrollMetrics metrics = notice.metrics;
    if (metrics is! FixedExtentMetrics) return false;
    final BuildContext? wheel = notice.context;
    _toldRows.putIfAbsent(wheel, () => _rows[wheel] ?? metrics.itemIndex);
    _rows[wheel] = metrics.itemIndex;
    if (_told) _toldRows = Map<BuildContext?, int>.of(_rows);
    _told = false;
    if (notice is ScrollStartNotification) {
      _turning.add(wheel);
      if (notice.dragDetails == null) {
        _startedAlone = true;
      } else {
        // A finger on a wheel: what follows is the student's own choice again.
        _turningBack = false;
      }
    } else if (notice is ScrollEndNotification) {
      _turning.remove(wheel);
      if (_turning.isEmpty) _cameToRest();
    }
    return false;
  }

  /// No wheel is turning any more.
  void _cameToRest() {
    final bool chose = _toldThisTurn;
    _toldThisTurn = false;
    if (!_outside) {
      // On an allowed time: where the picker's own turn back ends (what the form says stays), or where the student
      // left them. A day wheel pulled past its last day and let go has chosen nothing, and answers nothing.
      if (_turningBack) {
        _turningBack = false;
      } else if (chose) {
        widget.onAllowed();
      }
      return;
    }
    widget.onRefused();
    // The picker starts its turn back after this frame, and asked for that before this is asked for: so by the time
    // this runs, a wheel that is to turn back has started with no finger on it.
    _startedAlone = false;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) _turningBack = _startedAlone;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8),
      child: SizedBox(
        height: _EndTimeWheels.height,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CupertinoDatePicker(
            key: const Key('post-end-wheels'),
            initialDateTime: widget.range.clamp(_EndTimeRange.upToStep(widget.initial)),
            minimumDate: widget.range.soonest,
            maximumDate: widget.range.latest,
            minuteInterval: _EndTimeRange.step,
            onDateTimeChanged: _changed,
          ),
        ),
      ),
    );
  }
}
