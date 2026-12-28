// The posts LCM staff deleted for good on the PRACTICE dashboard, by id (export F, 2026-12-28).
//
// The practice copy's own made-up posts come from a fixed list, so one of them cannot be taken out of it. Its id is
// kept here instead, and each world leaves its deleted ids out of its list. In memory only, like every other practice
// change. Listings and services keep one of these each, in their own world (AGENTS.md rule 7); the server build never
// writes to either.
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeletedPosts extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void add(String id) => state = Set<String>.unmodifiable(<String>{...state, id});
}
