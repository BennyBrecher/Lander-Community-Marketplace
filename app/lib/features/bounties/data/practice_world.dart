// What the PRACTICE copy's matching needs of the other worlds, which the Bounty Board may not import (AGENTS.md rule 7):
// the category list, and the listing or service behind an id as it stands now. The router, the one file that reaches
// them all, fills it in as the app opens; the server build leaves it empty (there the server knows).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bounty.dart';
import 'bounty_category.dart';

/// A listing or a service as matching reads it: its top-level category's id, the parts of the text the model reads, the
/// words the word rule reads (a listing's title; a service's name and kind), and whether students can see it.
typedef PracticeThing = ({String? category, List<String> textParts, String wordsTitle, bool isUp});

class PracticeWorld {
  /// Every category of every board, retired ones included, followed by whoever asks with a provider's own [Ref].
  List<BountyCategory> Function(Ref ref)? categories;

  /// The [kind] thing [id], or null when there is none.
  PracticeThing? Function(BountyKind kind, String id)? thing;
}

final Provider<PracticeWorld> practiceWorldProvider = Provider<PracticeWorld>((Ref ref) => PracticeWorld());
