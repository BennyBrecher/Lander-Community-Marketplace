// The save button: a small round bookmark on every listing card. Tap it and the listing is kept in the Items tab of
// Bookmarks; tap it again and it is taken out (SRS 3.3, 3.6).
//
// The disc itself (its look, its pop, what VoiceOver says) is core/widgets/bookmark_disc.dart, shared with the
// services' bookmark so both look the same; this file only ties it to the listings' own bookmark list.
//
// In the server build a tap is sent to the server. When the server refuses it or cannot be reached, the mark goes
// back by itself (server_saved_listings.dart) and [sayBookmarkTrouble] says why in a toast: the discs say it here, the
// listing's page and the Items tab of Bookmarks call it too, and it is said once however many of them are listening.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/server_bookmarks.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../../../core/widgets/toast.dart';
import '../data/listings_providers.dart';
import '../data/server_saved_listings.dart';

/// The refused bookmark change last said in a toast. Every refusal is a new [BookmarkTrouble], so comparing by
/// identity says each one once, however many discs and pages heard it.
BookmarkTrouble? _troubleSaid;

/// Says [trouble] (a listing's bookmark change the server refused or never got; savedListingTroubleProvider) in a
/// toast from [context], unless it was already said or [context] is not on screen (a hidden tab, a page under
/// another). Returns the function that takes the toast away, or null when nothing was shown.
VoidCallback? sayBookmarkTrouble(BuildContext context, BookmarkTrouble? trouble) {
  if (trouble == null || identical(trouble, _troubleSaid) || !context.mounted) return null;
  if (!TickerMode.valuesOf(context).enabled) return null;
  _troubleSaid = trouble;
  return showLcmToast(context, message: trouble.sentence);
}

class SaveDisc extends ConsumerWidget {
  const SaveDisc({
    required this.listingId,
    required this.title,
    this.onPicture = true,
    this.size = AppCards.saveDisc,
    super.key,
  });

  final String listingId;

  /// The listing's title, for VoiceOver (the iPhone's screen reader): "Bookmark Desk lamp".
  final String title;

  /// True when the disc sits on a picture (see [BookmarkDisc.onPicture]).
  final bool onPicture;

  /// How wide the disc is drawn. The tap area around it is never under 44.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Server build: a tap the server refused has already been put back; say why, once (see the top of this file).
    if (usesServer) {
      ref.listen<BookmarkTrouble?>(
        savedListingTroubleProvider,
        (_, BookmarkTrouble? trouble) => sayBookmarkTrouble(context, trouble),
      );
    }
    // `select` means: rebuild this disc only when ITS listing's saved state changes, not on every save.
    final bool saved = ref.watch(savedListingIdsProvider.select((Set<String> ids) => ids.contains(listingId)));
    return BookmarkDisc(
      bookmarked: saved,
      title: title,
      onPicture: onPicture,
      size: size,
      onToggle: () => ref.read(savedListingIdsProvider.notifier).toggle(listingId),
    );
  }
}
