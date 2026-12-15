// The post-a-listing form: a full page over the tabs, opened by the round "+" beside the tab bar on Home and by
// "Post a listing" on the Account page (SRS 3.2). Spec 4.7.
//
// The body is SOLID (white panels on the pale page): typing never happens on glass. Only the header floats.
// At the top is a live preview on one line: the picture Home will show beside the card's words, redrawn as the
// student types (grey stand-ins until then), with the photo buttons at its end. It stays one line with a photo
// too, so Title, Category and Condition always fit on the first screen.
//
// THE PRICE (SRS 3.2, 4A to 4C): a three-way switch, Price · Free · Auction. Each shows only its own fields (SRS
// 4.1.2, item entry): a price; nothing (Free); or a starting bid, a minimum bid increase ($5 to start) and when
// bidding ends (four quick choices, or an exact date and time, between 1 hour and 1 week away).
//
// FORM FEEDBACK (SRS 4.1.1): the fields that must be filled say "Required" before anything is pressed, and the line
// above the button says what is still needed. Pressing the button with something wrong does not post: each wrong
// field gets a red outline and a plain sentence under it, the form scrolls to the first one, and everything else
// typed stays as it was.
//
// THERE IS NO BACKEND YET. The button sends the draft through ListingWrites (listings_providers.dart), the pretend
// server, which answers with an Outcome. Posted: the listing's own page opens, and the listing lives in the phone's
// memory until the app is closed. Failed (Settings → Demo controls → Connection): a red sentence above the button
// says so, the button becomes "Try again", and nothing typed is lost (SRS 4.4, connection failure).
//
// A PHOTO comes from the phone's photo library, or its camera when it has one (SRS 4.2), and is kept in memory with
// the listing. Uploading it waits for the server.
//
// THE SAME FORM EDITS A LISTING. Opened with [PostListingScreen.editingId], it starts filled in from that listing,
// its title reads "Edit listing", and "Save changes" writes the listing back under its original id. Only the
// student who posted it may (SRS 5.2). A delete button sits top right (SRS 3.2, Removing an Item Listing): it asks
// once more, then the listing turns Unbrowsable, and then asks "Did it sell?" (did_it_sell_sheet.dart).
import 'dart:async';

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
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/dashboard/dashboard_layout.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/form_parts.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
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
import 'tiles/listing_tile.dart';

class PostListingScreen extends ConsumerStatefulWidget {
  const PostListingScreen({this.editingId, super.key});

  /// The id of the listing being edited, or null for a new one. An id that matches no listing is treated as
  /// a new listing.
  final String? editingId;

  @override
  ConsumerState<PostListingScreen> createState() => _PostListingScreenState();
}

/// Why the form refuses to open for editing.
enum _CannotEdit { notYours, deleted }

class _PostListingScreenState extends ConsumerState<PostListingScreen> {
  ListingDraft _draft = const ListingDraft();

  /// The listing being edited, read once when the form opens. Null for a new listing.
  Listing? _editing;

  /// Set when the listing asked for may not be edited here (another student's, or already deleted).
  _CannotEdit? _cannotEdit;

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

  @override
  void initState() {
    super.initState();
    _increase.text = _draft.increaseText;
    final String? id = widget.editingId;
    if (id == null) {
      // A new listing starts at the student's usual pickup spot, when they have chosen one in Settings.
      final String? usual = ref.read(usualPickupSpotProvider);
      if (usual != null) _draft = _draft.copyWith(pickupSpot: usual);
      return;
    }
    final Listing? listing = ref.read(listingByIdProvider(id));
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
    _draft = ListingDraft.fromListing(listing);
    _title.text = _draft.title;
    _price.text = _draft.priceText;
    _increase.text = _draft.increaseText;
    _course.text = _draft.course;
    _description.text = _draft.description;
  }

  bool get _isEdit => _editing != null;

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
    final bool? camera = await showLcmGlassSheet<bool>(
      context: context,
      halfHeight: 260,
      builder: (BuildContext sheetContext) => _PhotoSourceSheet(
        onChoose: (bool fromCamera) => Navigator.of(sheetContext).pop(fromCamera),
      ),
    );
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
    playHaptic(ref, Haptic.selection);
    if (_wheelsOpenedAt != null) {
      setState(() => _wheelsOpenedAt = null);
      return;
    }
    final DateTime now = _now;
    final _EndTimeRange range = _EndTimeRange(now);
    setState(() {
      _wheelsOpenedAt = now;
      _draft = _draft.endingAt(range.clamp(_EndTimeRange.upToStep(_draft.endTime(now))));
      _serverProblems = const <DraftField, String>{};
    });
  }

  /// The sentences shown under fields right now.
  Map<DraftField, String> _shownProblems(DateTime now) => <DraftField, String>{
        if (_tried) ..._draft.problems(now: now, editing: _editing),
        ..._serverProblems,
      };

  /// Scrolls so the field [field] sits a little below the header.
  void _scrollTo(DraftField field) {
    final BuildContext? target = _fieldKeys[field]?.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.25,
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

  /// The delete button (edit only). SRS 3.2: it asks once more, and Confirm turns the listing Unbrowsable.
  Future<void> _delete() async {
    final Listing? editing = _editing;
    if (editing == null) return;
    playHaptic(ref, Haptic.selection);
    // After a delete the form is left first: there is nothing more to save on it, and its "Ready to save" line must
    // not stay behind the question. What follows is asked from the navigator's place, which stays when the form has
    // gone.
    final BuildContext stays = Navigator.of(context).context;
    final bool deleted = await showConfirmSheet(
      context,
      title: 'Delete this listing?',
      message: 'It leaves Home and search at once. Anyone who bookmarked it sees "Item No Longer Available" for 30 '
          'days; after that it is gone for good.',
      confirmLabel: 'Confirm',
      cancelLabel: 'Keep it',
      notDone: 'Not deleted',
      onConfirm: () => ref.read(listingWritesProvider).remove(editing.id),
      confirmKey: const Key('delete-confirm'),
      cancelKey: const Key('delete-cancel'),
      // In a laptop-width window a dialog in the middle of it, as "Did it sell?" after it is.
      asDialog: isDesktopWidth(context),
    );
    if (!deleted || !mounted || !stays.mounted) return;
    leavePage(context);
    // Then "Did it sell?" (rules approved by Benny): the seller may name the buyer, say someone else or that it did
    // not sell, or say nothing. It is asked after the take-down, so the take-down never waits on it.
    String? notAsked;
    await askDidItSell(stays, listing: editing, problem: (String why) => notAsked = why);
    if (!stays.mounted) return;
    // The toast lives above every page, where the form went back to (Account), and the listing now shows there as
    // taken down. That page has no tab bar, so in a laptop-width window the toast sits low.
    showLcmToast(
      stays,
      message: notAsked == null
          ? 'Listing deleted. Bookmarks show it as no longer available for 30 days.'
          : 'Listing deleted. $notAsked You can say who bought it under My listings.',
      bottomGap: isDesktopWidth(stays) ? toastGapWithoutTabBar : null,
    );
  }

  /// What the preview card shows while the form is still half empty.
  Listing _preview(Seller seller, DateTime now) {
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
      pickupSpot: d.pickupSpot ?? pickupSpots.first,
      postedAt: now,
      photoCount: d.photo == null ? 0 : 1,
      photo: d.photo,
      course: d.course.trim().isEmpty ? null : d.course.trim().toUpperCase(),
      auction: d.isAuction ? Auction(currentBid: amount, bidCount: 0, endsAt: d.endTime(now)) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final _CannotEdit? cannot = _cannotEdit;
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
    final List<String> majors = ref.watch(listingMajorsProvider);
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
                    ? 'Ready to save. The listing changes at once.'
                    : 'Ready to post. It will show on Home at once.';
    final double barHeight = FormSubmitBar.heightFor(context, line: barLine, failure: _failure);

    /// The red sentence for [field], under it, or nothing.
    List<Widget> errorFor(DraftField field) => <Widget>[
          if (problems[field] != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            ErrorLine(problems[field]!, key: Key('post-error-${field.name}')),
          ],
        ];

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
        bottomBar: FormSubmitBar(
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
        ),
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
                  GroupedPanel(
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
                        listing: _preview(seller, now),
                        hasTitle: d.title.trim().isNotEmpty,
                        // Until a price is typed (or Free is chosen), the line says "Price" in grey.
                        hasPrice: d.isFree || d.price != null,
                        showCategory: d.categorySlug != null,
                        hasPhoto: d.photo != null,
                        onPick: () => unawaited(_addPhoto()),
                        onRemove: () => _choose(d.copyWith(removePhoto: true)),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'What is it',
                    children: <Widget>[
                      FormFieldLabel('Title', required: true, key: _fieldKeys[DraftField.title]),
                      FormTextBox(
                        key: const Key('post-title'),
                        controller: _title,
                        placeholder: 'Desk lamp with USB port',
                        maxLength: titleMaxLength,
                        capitalization: TextCapitalization.sentences,
                        error: problems.containsKey(DraftField.title),
                        onChanged: (String text) => _change(d.copyWith(title: text)),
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
                      KeyedSubtree(
                        key: _fieldKeys[DraftField.format],
                        child: CupertinoSlidingSegmentedControl<SaleFormat>(
                          key: const Key('post-sale-kind'),
                          groupValue: d.format,
                          backgroundColor: AppColors.surfaceSunken,
                          thumbColor: AppColors.surface,
                          onValueChanged: (SaleFormat? format) {
                            if (format != null) _choose(d.copyWith(format: format));
                          },
                          children: <SaleFormat, Widget>{
                            for (final SaleFormat format in offeredSaleFormats)
                              format: Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                                child: Text(format.formLabel, style: AppType.subheadStrong),
                              ),
                          },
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
                      else ...<Widget>[
                        FormFieldLabel(
                          d.isAuction ? 'Starting bid' : 'Price',
                          required: true,
                          key: _fieldKeys[DraftField.price],
                        ),
                        FormTextBox(
                          key: const Key('post-price'),
                          controller: _price,
                          placeholder: '0',
                          prefix: '\$',
                          keyboard: TextInputType.number,
                          formatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                          error: problems.containsKey(DraftField.price),
                          onChanged: (String text) => _change(d.copyWith(priceText: text)),
                        ),
                        ...errorFor(DraftField.price),
                      ],
                      if (d.isAuction) ...<Widget>[
                        const SizedBox(height: AppSpace.s16),
                        FormFieldLabel('Minimum bid increase', required: true, key: _fieldKeys[DraftField.increase]),
                        FormTextBox(
                          key: const Key('post-increase'),
                          controller: _increase,
                          placeholder: '$defaultBidIncrease',
                          prefix: '\$',
                          keyboard: TextInputType.number,
                          formatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                          error: problems.containsKey(DraftField.increase),
                          onChanged: (String text) => _change(d.copyWith(increaseText: text)),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: AppSpace.s8),
                          child: Text(
                            'Each new bid must beat the top bid by at least this much.',
                            style: AppType.footnote,
                          ),
                        ),
                        ...errorFor(DraftField.increase),
                        const SizedBox(height: AppSpace.s16),
                        FormFieldLabel('Bidding ends', required: true, key: _fieldKeys[DraftField.endTime]),
                        InsetChipWrap(
                          children: <Widget>[
                            for (final AuctionLength length in AuctionLength.values)
                              InsetChip(
                                key: Key('post-length-${length.name}'),
                                label: length.label,
                                selected: d.endsAt == null && d.auctionLength == length,
                                onTap: () {
                                  _wheelsOpenedAt = null;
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
                        if (_wheelsOpenedAt != null)
                          _EndTimeWheels(
                            range: _EndTimeRange(_wheelsOpenedAt!),
                            initial: d.endTime(_wheelsOpenedAt!),
                            onChanged: (DateTime at) => _change(d.endingAt(at)),
                          ),
                        Padding(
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
                      ],
                    ],
                  ),
                  // The server build does not ask for these three: the design's listing table (SDD 5.3) has no
                  // column for a course, majors or a pickup spot, so they could not be kept.
                  if (!usesServer) ...<Widget>[
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'Details',
                    children: <Widget>[
                      if (textbook) ...<Widget>[
                        const FormFieldLabel('Course'),
                        FormTextBox(
                          key: const Key('post-course'),
                          controller: _course,
                          placeholder: 'MCON 251',
                          maxLength: 12,
                          capitalization: TextCapitalization.characters,
                          onChanged: (String text) => _change(d.copyWith(course: text)),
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
                      const SizedBox(height: AppSpace.s16),
                      const FormFieldLabel('Pickup spot'),
                      InsetChipWrap(
                        children: <Widget>[
                          for (final String spot in pickupSpots)
                            InsetChip(
                              key: Key('post-pickup-$spot'),
                              label: spot,
                              selected: (d.pickupSpot ?? pickupSpots.first) == spot,
                              onTap: () => _choose(d.copyWith(pickupSpot: spot)),
                            ),
                        ],
                      ),
                    ],
                  ),
                  ],
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'Description',
                    note: 'Meet somewhere public on campus. Never share a home address.',
                    children: <Widget>[
                      FormTextBox(
                        key: const Key('post-description'),
                        controller: _description,
                        placeholder: 'What should a buyer know? Any marks, what comes with it, when you are free.',
                        lines: 5,
                        maxLength: 600,
                        capitalization: TextCapitalization.sentences,
                        onChanged: (String text) => _change(d.copyWith(description: text)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "Fix the 2 fields marked in red. Everything else you typed is kept."
  static String _fixSentence(int count) =>
      'Fix the ${count == 1 ? 'field' : '$count fields'} marked in red. Everything else you typed is kept.';
}

/// The preview: one line in every state. The picture Home will show (the student's photo, or the drawing LCM
/// makes from the title and category), then the card's own words: the small line, the title and the price, with
/// grey stand-ins ("Your title", "Price") until they are typed. At the end, the photo buttons: "Photo" to add
/// one; "Change" and "Remove" once there is one. Above 130 % text the buttons move under the line, so the words
/// keep their width.
class _PreviewLine extends ConsumerWidget {
  const _PreviewLine({
    required this.listing,
    required this.hasTitle,
    required this.hasPrice,
    required this.showCategory,
    required this.hasPhoto,
    required this.onPick,
    required this.onRemove,
  });

  final Listing listing;
  final bool hasTitle;
  final bool hasPrice;
  final bool showCategory;
  final bool hasPhoto;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  /// The picture: a small landscape tile in the proportions of the card's own (172 x 142). At this height, on
  /// the reference phone, the first screen of the form ends in the gap under the Price · Free · Auction switch,
  /// so nothing sits half-faded above the Post bar at rest, with or without a photo.
  static const Size tileSize = Size(120, 100);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final CategoryCatalog catalog = ref.watch(categoryCatalogProvider);
    final TextStyle placeholder = AppType.subheadStrong.copyWith(color: AppColors.inkTertiary);
    // The picture and the words are for looking at only (a screen reader reads them from the form below).
    final Widget look = ExcludeSemantics(
      child: Row(
        children: <Widget>[
          SizedBox.fromSize(
            size: tileSize,
            child: ListingTile(listing: listing, corners: const BorderRadius.all(Radius.circular(AppRadius.thumb))),
          ),
          const SizedBox(width: AppSpace.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  kickerChoices(listing, catalog, showCategory: showCategory).first,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: AppType.kicker,
                ),
                const SizedBox(height: AppSpace.s4),
                // Three lines here, not a card's two: this column is narrower than a card (about 124 points
                // against 172), so a title Home shows whole on two lines still fits whole here.
                if (hasTitle)
                  WholeWordText(cardTitle(listing), maxLines: 3, style: AppType.subheadStrong)
                else
                  Text('Your title', style: placeholder),
                const SizedBox(height: AppSpace.s2),
                if (hasPrice)
                  PriceTag(amount: listing.currentPrice.toDouble(), perMonth: pricedPerMonth(catalog, listing.categorySlug))
                else
                  Text('Price', style: AppType.priceSmall.copyWith(color: AppColors.inkTertiary)),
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
    if (MediaQuery.textScalerOf(context).scale(1) > AppType.stackRowsAbove) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          line,
          const SizedBox(height: AppSpace.s8),
          Align(alignment: Alignment.centerRight, child: buttons),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: line),
        const SizedBox(width: AppSpace.s12),
        buttons,
      ],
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
class _EndTimeWheels extends StatelessWidget {
  const _EndTimeWheels({required this.range, required this.initial, required this.onChanged});

  final _EndTimeRange range;
  final DateTime initial;
  final ValueChanged<DateTime> onChanged;

  /// Tall enough for five rows of the wheels.
  static const double height = 180;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8),
      child: SizedBox(
        height: height,
        child: CupertinoDatePicker(
          key: const Key('post-end-wheels'),
          initialDateTime: range.clamp(_EndTimeRange.upToStep(initial)),
          minimumDate: range.soonest,
          maximumDate: range.latest,
          minuteInterval: _EndTimeRange.step,
          onDateTimeChanged: onChanged,
        ),
      ),
    );
  }
}
