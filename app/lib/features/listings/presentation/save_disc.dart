// The save button: a small round bookmark on every listing card. Tap it and the listing is kept in the Items tab of
// Bookmarks; tap it again and it is taken out (SRS 3.3, 3.6).
//
// The disc itself (its look, its pop, what VoiceOver says) is core/widgets/bookmark_disc.dart, shared with the
// services' bookmark so both look the same; this file only ties it to the listings' own bookmark list.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/bookmark_disc.dart';
import '../data/listings_providers.dart';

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
    // Server build: bookmarks are not connected to the server yet, so no disc is offered (a bookmark kept only on
    // this device, with no word to the owner, would pass for the real thing).
    if (usesServer) return const SizedBox.shrink();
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
