// The post-a-listing form: a full page over the tabs, opened by "Post a listing" on the Account page (and by the
// round Post button beside the tab bar, if Benny switches that on: core/router/app_shell.dart). Spec 4.7.
//
// The body is SOLID (white panels on the pale page): typing never happens on glass. Only the header floats.
// At the top is a live preview on one line: the picture Home will show beside the card's words, redrawn as the
// student types (grey stand-ins until then), with the photo buttons at its end. It stays one line with a photo
// too, so Title, Category and Condition always fit on the first screen.
//
// THERE IS NO BACKEND YET. "Post listing" adds the listing to a list kept in the phone's memory
// (postedListingsProvider). It shows on Home at once and is gone when the app is closed.
//
// A PHOTO comes from the phone's photo library (photoPickerProvider) and is kept in memory with the listing; it
// shows on the card, the listing's page and Account in place of the drawing. Uploading it waits for the server.
//
// THE SAME FORM EDITS A LISTING. Opened with [PostListingScreen.editingId], it starts filled in from that listing,
// its title reads "Edit listing", and "Save changes" writes the listing back under its original id (the edited
// copy then wins over the demo copy; see allListingsProvider).
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/glass/glass.dart';
import '../../../core/glass/lcm_glass.dart';
import '../../../core/router/route_paths.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/chrome_backing.dart';
import '../../../core/widgets/grouped_panel.dart';
import '../../../core/widgets/haptics.dart';
import '../../../core/widgets/inset_chip.dart';
import '../../../core/widgets/main_button.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/pushed_page.dart';
import '../../../core/widgets/toast.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../data/listing.dart';
import '../data/listing_categories.dart';
import '../data/listing_draft.dart';
import '../data/listing_photo.dart';
import '../data/listing_words.dart';
import '../data/listings_providers.dart';
import '../data/photo_picker.dart';
import '../data/pickup_spots.dart';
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

class _PostListingScreenState extends ConsumerState<PostListingScreen> {
  ListingDraft _draft = const ListingDraft();

  /// The listing being edited, read once when the form opens. Null for a new listing.
  Listing? _editing;

  // One controller per text box. A controller holds what was typed.
  final TextEditingController _title = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _course = TextEditingController();
  final TextEditingController _description = TextEditingController();

  @override
  void initState() {
    super.initState();
    final String? id = widget.editingId;
    if (id == null) {
      // A new listing starts at the student's usual pickup spot, when they have chosen one in Settings.
      final String? usual = ref.read(usualPickupSpotProvider);
      if (usual != null) _draft = _draft.copyWith(pickupSpot: usual);
      return;
    }
    final Listing? listing = ref.read(listingByIdProvider(id));
    if (listing == null) return;
    _editing = listing;
    _draft = ListingDraft.fromListing(listing);
    _title.text = _draft.title;
    _price.text = _draft.priceText;
    _course.text = _draft.course;
    _description.text = _draft.description;
  }

  bool get _isEdit => _editing != null;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _course.dispose();
    _description.dispose();
    super.dispose();
  }

  void _change(ListingDraft next) => setState(() => _draft = next);

  void _choose(ListingDraft next) {
    playHaptic(ref, Haptic.selection);
    _change(next);
  }

  /// Opens the phone's photo library. Choosing a photo puts it on the preview at once; closing the library
  /// without choosing changes nothing.
  Future<void> _pickPhoto() async {
    final ListingPhoto? photo;
    try {
      photo = await ref.read(photoPickerProvider).pickFromLibrary();
    } on PlatformException {
      // The student has said no to LCM seeing their photos (the iPhone asks once).
      if (mounted) showLcmToast(context, message: 'LCM cannot open your photos. Allow it in the iPhone\'s Settings.');
      return;
    }
    if (photo == null || !mounted) return;
    _choose(_draft.copyWith(photo: photo));
  }

  void _post() {
    if (!_draft.isReady) return;
    final PostedListings posted = ref.read(postedListingsProvider.notifier);
    final Listing? editing = _editing;
    final Listing listing = _draft.toListing(
      // An edit keeps its id and its posting time; a new listing gets the next free id and is posted now.
      id: editing?.id ?? posted.nextId(),
      postedAt: editing?.postedAt,
      seller: editing?.seller ?? ref.read(currentStudentProvider),
      now: ref.read(listingsClockProvider)(),
      pickupFallback: ref.read(usualPickupSpotProvider) ?? pickupSpots.first,
    );
    // No backend yet: the listing is kept in the phone's memory only (see the top of this file).
    posted.add(listing);
    playHaptic(ref, Haptic.success);
    // The form gives way to the listing's own page, so posting always ends somewhere real.
    context.pushReplacement(RoutePaths.listing(listing.id));
  }

  /// What the preview card shows while the form is still half empty.
  Listing _preview(Seller seller, DateTime now) {
    final ListingDraft d = _draft;
    final int amount = d.isFree ? 0 : (d.price ?? 0);
    return Listing(
      id: 'preview',
      title: d.title.trim().isEmpty ? 'Your title' : d.title.trim(),
      price: amount,
      category: d.category ?? ListingCategory.other,
      condition: d.condition,
      description: d.description,
      seller: seller,
      pickupSpot: d.pickupSpot ?? pickupSpots.first,
      postedAt: now,
      photoCount: d.photo == null ? 0 : 1,
      photo: d.photo,
      course: d.course.trim().isEmpty ? null : d.course.trim().toUpperCase(),
      auction: d.isAuction ? Auction(currentBid: amount, bidCount: 0, endsAt: now.add(d.auctionLength.duration)) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final Seller seller = ref.watch(currentStudentProvider);
    final DateTime now = ref.watch(listingsNowProvider);
    final List<String> majors = ref.watch(listingMajorsProvider);
    final ListingDraft d = _draft;
    final bool textbook = d.category == ListingCategory.textbooks;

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
              bottomCover: safe.bottom + _PostBar.height,
            ),
          ),
        ],
        appBar: LcmGlassHeader(
          title: _isEdit ? 'Edit listing' : 'New listing',
          leading: LcmGlassTextButton(
            key: const Key('post-cancel'),
            label: 'Cancel',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        bottomBar: _PostBar(draft: d, onPost: _post, isEdit: _isEdit),
        bottomBarHeight: _PostBar.height,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            SliverPadding(
              padding: EdgeInsets.only(
                top: PushedPage.headerBottom(context) + AppMetrics.chromeFade,
                bottom: safe.bottom + _PostBar.height + AppMetrics.chromeFade,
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
                        // Until a price is typed (or Free is on), the line says "Price" in grey.
                        hasPrice: d.isFree || d.price != null,
                        showCategory: d.category != null,
                        hasPhoto: d.photo != null,
                        onPick: _pickPhoto,
                        onRemove: () => _choose(d.copyWith(removePhoto: true)),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'What is it',
                    children: <Widget>[
                      const _FieldLabel('Title'),
                      _Field(
                        key: const Key('post-title'),
                        controller: _title,
                        placeholder: 'Desk lamp with USB port',
                        maxLength: titleMaxLength,
                        capitalization: TextCapitalization.sentences,
                        onChanged: (String text) => _change(d.copyWith(title: text)),
                      ),
                      const SizedBox(height: AppSpace.s16),
                      const _FieldLabel('Category'),
                      InsetChipWrap(
                        children: <Widget>[
                          for (final ListingCategory category in ListingCategory.values)
                            InsetChip(
                              key: Key('post-category-${category.name}'),
                              label: category.label,
                              selected: d.category == category,
                              onTap: () => _choose(d.copyWith(category: category)),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s16),
                      const _FieldLabel('Condition'),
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
                      CupertinoSlidingSegmentedControl<SaleKind>(
                        key: const Key('post-sale-kind'),
                        groupValue: d.saleKind,
                        backgroundColor: AppColors.surfaceSunken,
                        thumbColor: AppColors.surface,
                        onValueChanged: (SaleKind? kind) {
                          if (kind != null) _choose(d.copyWith(saleKind: kind));
                        },
                        children: <SaleKind, Widget>{
                          for (final SaleKind kind in SaleKind.values)
                            kind: Padding(
                              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                              child: Text(kind.label, style: AppType.subheadStrong),
                            ),
                        },
                      ),
                      const SizedBox(height: AppSpace.s16),
                      _FieldLabel(d.isAuction ? 'Starting bid' : 'Price'),
                      // While Free is on there is no price to type, so the box greys out.
                      Opacity(
                        opacity: d.isFree ? 0.45 : 1,
                        child: IgnorePointer(
                          ignoring: d.isFree,
                          child: _Field(
                            key: const Key('post-price'),
                            controller: _price,
                            placeholder: '0',
                            prefix: '\$',
                            keyboard: TextInputType.number,
                            formatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                            onChanged: (String text) => _change(d.copyWith(priceText: text)),
                          ),
                        ),
                      ),
                      if (!d.isAuction) ...<Widget>[
                        const SizedBox(height: AppSpace.s8),
                        _SwitchRow(
                          key: const Key('post-free'),
                          label: 'Free',
                          hint: 'Give it away',
                          value: d.free,
                          onChanged: (bool on) => _choose(d.copyWith(free: on)),
                        ),
                      ],
                      if (d.isAuction) ...<Widget>[
                        const SizedBox(height: AppSpace.s16),
                        const _FieldLabel('Bidding stays open for'),
                        InsetChipWrap(
                          children: <Widget>[
                            for (final AuctionLength length in AuctionLength.values)
                              InsetChip(
                                key: Key('post-length-${length.name}'),
                                label: length.label,
                                selected: d.auctionLength == length,
                                onTap: () => _choose(d.copyWith(auctionLength: length)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'Details',
                    children: <Widget>[
                      if (textbook) ...<Widget>[
                        const _FieldLabel('Course'),
                        _Field(
                          key: const Key('post-course'),
                          controller: _course,
                          placeholder: 'MCON 251',
                          maxLength: 12,
                          capitalization: TextCapitalization.characters,
                          onChanged: (String text) => _change(d.copyWith(course: text)),
                        ),
                        const SizedBox(height: AppSpace.s16),
                      ],
                      const _FieldLabel('Useful for these majors'),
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
                      const _FieldLabel('Pickup spot'),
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
                  const SizedBox(height: AppSpace.groupGap),
                  GroupedPanel(
                    label: 'Description',
                    note: 'Meet somewhere public on campus. Never share a home address.',
                    children: <Widget>[
                      _Field(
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
}

/// The preview: one line in every state. The picture Home will show (the student's photo, or the drawing LCM
/// makes from the title and category), then the card's own words: the small line, the title and the price, with
/// grey stand-ins ("Your title", "Price") until they are typed. At the end, the photo buttons: "Photo" to add
/// one; "Change" and "Remove" once there is one. Above 130 % text the buttons move under the line, so the words
/// keep their width.
class _PreviewLine extends StatelessWidget {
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
  /// the reference phone, the first screen of the form ends in the gap under the Fixed price / Auction switch,
  /// so nothing sits half-faded above the Post bar at rest, with or without a photo.
  static const Size tileSize = Size(120, 100);

  @override
  Widget build(BuildContext context) {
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
                  kickerChoices(listing, showCategory: showCategory).first,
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
                  PriceTag(amount: listing.currentPrice.toDouble(), perMonth: pricedPerMonth(listing.category))
                else
                  Text('Price', style: AppType.priceSmall.copyWith(color: AppColors.inkTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
    final Widget buttons = hasPhoto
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

/// The small word above a box or a set of chips.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s8),
        child: Text(text, style: AppType.subheadStrong),
      );
}

/// A box to type in: solid white with an outline, 56 tall (taller when it holds several lines).
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.placeholder,
    required this.onChanged,
    this.prefix,
    this.lines = 1,
    this.maxLength,
    this.keyboard,
    this.formatters,
    this.capitalization = TextCapitalization.none,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String> onChanged;

  /// Something fixed in front of the typed text, such as the dollar sign.
  final String? prefix;
  final int lines;
  final int? maxLength;
  final TextInputType? keyboard;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppCards.formRow),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.field)),
          side: BorderSide(color: AppColors.fieldBorder),
        ),
      ),
      child: CupertinoTextField(
        controller: controller,
        onChanged: onChanged,
        placeholder: placeholder,
        placeholderStyle: AppType.body.copyWith(color: AppColors.inkTertiary),
        style: AppType.body,
        cursorColor: AppColors.brandBlue,
        keyboardType: keyboard,
        inputFormatters: formatters,
        textCapitalization: capitalization,
        maxLength: maxLength,
        minLines: lines,
        maxLines: lines,
        textAlignVertical: lines > 1 ? TextAlignVertical.top : TextAlignVertical.center,
        // Keeps the box being typed in clear of the button pinned at the bottom of the page.
        scrollPadding: const EdgeInsets.only(bottom: _PostBar.height + AppSpace.s40),
        prefix: prefix == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: AppSpace.s16),
                child: Text(prefix!, style: AppType.body.copyWith(color: AppColors.inkSecondary)),
              ),
        padding: EdgeInsets.fromLTRB(
          prefix == null ? AppSpace.s16 : AppSpace.s4,
          AppSpace.s16,
          AppSpace.s16,
          AppSpace.s16,
        ),
        // No box of its own: the white box around it is the box.
        decoration: null,
      ),
    );
  }
}

/// A switch with its words. The WHOLE row is one tap area, not just the small switch (spec 4.12).
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: '$label. $hint',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppCards.formRow),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(label, style: AppType.body),
                    Text(hint, style: AppType.footnote),
                  ],
                ),
              ),
              // The switch shows the state; the row around it takes the tap.
              IgnorePointer(
                child: CupertinoSwitch(
                  value: value,
                  activeTrackColor: AppColors.brandBlueBright,
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bottom of the form: what is still missing, and the one main button. It is solid, not glass, and it
/// stays put while the form scrolls under it.
class _PostBar extends StatelessWidget implements PreferredSizeWidget {
  const _PostBar({required this.draft, required this.onPost, required this.isEdit});

  final ListingDraft draft;
  final VoidCallback onPost;

  /// True while an existing listing is being edited: the button says so.
  final bool isEdit;

  /// The button (56), the line above it (18), and the gaps around them: 12 above the line, 8 between, 8 under
  /// the button. The home bar's strip comes on top of this. (It counted 12 under the button until round 2,
  /// four more than the bar draws, so the soft backing stopped 4 points short of the bar.)
  static const double height = AppCards.formRow + AppSpace.s12 + 18 + AppSpace.s8 + AppSpace.s8;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final double safeBottom = MediaQuery.paddingOf(context).bottom;
    final bool ready = draft.isReady;
    // No line along the top: the form dissolves into this bar through the soft backing above it.
    return ColoredBox(
      color: AppColors.canvas,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s12, AppSpace.gutter, safeBottom + AppSpace.s8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              !ready
                  ? draft.missingSentence
                  : isEdit
                      ? 'Ready to save. The listing changes at once.'
                      : 'Ready to post. It will show on Home at once.',
              key: const Key('post-missing'),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppType.footnote,
            ),
            const SizedBox(height: AppSpace.s8),
            MainButton(
              key: const Key('post-submit'),
              label: isEdit ? 'Save changes' : 'Post listing',
              onPressed: ready ? onPost : null,
            ),
          ],
        ),
      ),
    );
  }
}
