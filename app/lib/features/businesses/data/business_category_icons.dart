// The icon for each kind of business (design spec 2.7). It lives beside business.dart and not in
// core/theme/app_tokens.dart because the tokens file must never import a feature's category list.
import 'package:flutter/material.dart';

import 'business.dart';

/// The icon of each category by its fixed name: the practice copy's seven, and the server's own service categories
/// by their slugs (lcm_server's starting list). A category added on the dashboard later gets [_anyService].
const Map<String, IconData> _icons = <String, IconData>{
  'barbers': Icons.content_cut_rounded,
  'tailoring': Icons.checkroom_rounded,
  'food': Icons.lunch_dining_rounded,
  'techRepair': Icons.build_rounded,
  'bookBinding': Icons.auto_stories_rounded,
  'tutoring': Icons.school_rounded,
  'sukkahBuilding': Icons.carpenter_rounded,
  'barber-grooming': Icons.content_cut_rounded,
  'tailoring-alterations': Icons.checkroom_rounded,
  'food-catering': Icons.lunch_dining_rounded,
  'tech-repair': Icons.build_rounded,
  'design-printing-book-binding': Icons.auto_stories_rounded,
  'tutoring-lessons': Icons.school_rounded,
  'sukkah-building-holiday-help': Icons.carpenter_rounded,
  'car-rental-errands': Icons.directions_car_rounded,
  'moving-hauling': Icons.local_shipping_rounded,
};

const IconData _anyService = Icons.storefront_rounded;

/// `category.icon` gives the rounded Material icon the spec chose for that kind of business.
extension BusinessCategoryIcon on BusinessCategory {
  IconData get icon => _icons[name] ?? _anyService;
}
