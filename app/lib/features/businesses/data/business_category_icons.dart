// The icon for each kind of business (design spec 2.7). It lives beside business.dart and not in
// core/theme/app_tokens.dart because the tokens file must never import a feature's category list.
import 'package:flutter/material.dart';

import 'business.dart';

/// `category.icon` gives the rounded Material icon the spec chose for that kind of business.
extension BusinessCategoryIcon on BusinessCategory {
  IconData get icon => switch (this) {
        BusinessCategory.barbers => Icons.content_cut_rounded,
        BusinessCategory.tailoring => Icons.checkroom_rounded,
        BusinessCategory.food => Icons.lunch_dining_rounded,
        BusinessCategory.techRepair => Icons.build_rounded,
        BusinessCategory.bookBinding => Icons.auto_stories_rounded,
        BusinessCategory.tutoring => Icons.school_rounded,
        BusinessCategory.sukkahBuilding => Icons.carpenter_rounded,
      };
}
