// What a dashboard says at its top and in place of itself, written once for both layouts:
//
// - [DashWho]: who is looking and what the dashboard covers, in words (a chip, one sentence, sometimes a second).
// - [DashNotice]: what the page says INSTEAD of the dashboard when it could not ask the server, or the server said
//   "not yours": a title, one sentence, a main button and sometimes a second, quieter one.
//
// Each is described once and drawn by whichever layout is showing, so the two layouts never say different things.
import 'package:flutter/widgets.dart';

import '../../theme/app_tokens.dart';
import '../empty_state.dart';
import 'dashboard_desktop_parts.dart';
import 'dashboard_parts.dart';

/// Where a [DashWho] is drawn.
enum DashWhoPlace {
  /// At the top of the phone's page: centred, one under the other.
  phone,

  /// In the desktop rail, under the dashboard's name: one under the other, from the left.
  rail,

  /// Across the top of a desktop page, when the rail is down to icons: side by side.
  top,
}

/// Who is looking and what this dashboard covers (SRS 4.1.4, administrative context), under the same keys in every
/// layout: `dash-context` (the chip), `dash-scope` (the sentence) and `dash-browsing` (the second sentence).
class DashWho extends StatelessWidget {
  const DashWho({
    required this.icon,
    required this.words,
    required this.scope,
    required this.place,
    this.also,
    this.after = const <Widget>[],
    super.key,
  });

  /// The chip: a small icon and a few words ("Developer · All colleges").
  final IconData icon;
  final String words;

  /// One sentence on what the dashboard covers.
  final String scope;

  /// A second, stronger sentence, when there is one ("You are browsing ... (read only).").
  final String? also;

  /// On a phone only: words you can tap under the sentences (the public status page).
  final List<Widget> after;
  final DashWhoPlace place;

  @override
  Widget build(BuildContext context) {
    final bool phone = place == DashWhoPlace.phone;
    final Widget chip = Container(
      key: const Key('dash-context'),
      constraints: BoxConstraints(minHeight: phone ? AppCards.verifiedChipHeight : AppSpace.s24 + AppSpace.s4),
      padding: EdgeInsets.symmetric(horizontal: phone ? AppSpace.s12 : AppSpace.s12 - 2, vertical: AppSpace.s4),
      // On a phone a pill. In the rail a pill while its words fit on one line; when a long college name takes a
      // second line there, the same corner makes it a rounded box and not a lozenge.
      decoration: ShapeDecoration(
        color: AppColors.emblemFill,
        shape: phone
            ? const StadiumBorder()
            : const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppSpace.s12 + AppSpace.s2)),
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: AppSpace.s16, color: AppColors.brandBlue),
          const SizedBox(width: AppSpace.s4 + AppSpace.s2),
          Flexible(
            child: Text(words, style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue)),
          ),
        ],
      ),
    );
    final String? also = this.also;
    switch (place) {
      case DashWhoPlace.phone:
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.gutter, AppSpace.s8, AppSpace.gutter, 0),
          child: Column(
            children: <Widget>[
              chip,
              const SizedBox(height: AppSpace.s8),
              Text(
                scope,
                key: const Key('dash-scope'),
                textAlign: TextAlign.center,
                style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
              ),
              if (also != null) ...<Widget>[
                const SizedBox(height: AppSpace.s4),
                Text(
                  also,
                  key: const Key('dash-browsing'),
                  textAlign: TextAlign.center,
                  style: AppType.subheadStrong,
                ),
              ],
              ...after,
            ],
          ),
        );
      case DashWhoPlace.top:
        return Row(
          children: <Widget>[
            chip,
            const SizedBox(width: AppSpace.s12),
            Expanded(child: Text(scope, key: const Key('dash-scope'), style: AppType.footnote)),
            if (also != null) ...<Widget>[
              const SizedBox(width: AppSpace.s12),
              Text(also, key: const Key('dash-browsing'), style: AppType.footnoteStrong),
            ],
          ],
        );
      case DashWhoPlace.rail:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            chip,
            const SizedBox(height: AppSpace.s8),
            Text(scope, key: const Key('dash-scope'), style: AppType.footnote),
            if (also != null) ...<Widget>[
              const SizedBox(height: AppSpace.s4),
              Text(also, key: const Key('dash-browsing'), style: AppType.footnoteStrong),
            ],
          ],
        );
    }
  }
}

/// What the page says in place of the dashboard when it could not ask the server, or the server said "not yours":
/// a title, one sentence, a main button and sometimes a second, quieter one. Written once; each layout draws it.
@immutable
class DashNotice {
  const DashNotice({
    required this.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    this.more,
  });

  final Key key;
  final IconData icon;
  final String title;
  final String message;
  final DashDo action;
  final DashDo? more;

  /// The phone's drawing: the app's own "nothing to show" picture, title, sentence and button, and the second
  /// action as a word you can tap under it.
  Widget forPhone() => Column(
    children: <Widget>[
      EmptyState(
        key: key,
        icon: icon,
        title: title,
        message: message,
        actionLabel: action.label,
        onAction: action.onTap,
      ),
      if (more != null) more!.asAction(),
    ],
  );

  /// The desktop's drawing: the same, with buttons a keyboard can reach.
  Widget forDesktop() => DeskNotice(key: key, icon: icon, title: title, message: message, action: action, more: more);
}

/// The desktop's drawing of a [DashNotice]: the same title, sentence and buttons as the phone's, with buttons a
/// keyboard can reach. [action] is the main one; [more] a second, quieter one.
class DeskNotice extends StatelessWidget {
  const DeskNotice({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    this.more,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final DashDo action;
  final DashDo? more;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      ExcludeSemantics(
        child: Container(
          width: 96,
          height: 96,
          decoration: const ShapeDecoration(
            color: AppColors.emblemFill,
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.feature))),
          ),
          child: Icon(icon, size: AppSpace.s40, color: AppColors.brandBlue),
        ),
      ),
      const SizedBox(height: AppSpace.s20),
      Semantics(
        header: true,
        child: Text(title, textAlign: TextAlign.center, style: AppType.title2),
      ),
      const SizedBox(height: AppSpace.s8),
      Text(
        message,
        textAlign: TextAlign.center,
        style: AppType.subhead.copyWith(color: AppColors.inkSecondary),
      ),
      const SizedBox(height: AppSpace.s24),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: <Widget>[
          if (more != null)
            DeskButton(
              key: more!.key,
              label: more!.label,
              kind: DeskButtonKind.plain,
              height: DeskButton.dialogHeight,
              onTap: more!.onTap,
            ),
          DeskButton(
            key: action.key,
            label: action.label,
            kind: DeskButtonKind.filled,
            colour: AppColors.brandBlue,
            height: DeskButton.dialogHeight,
            autofocus: true,
            onTap: action.onTap,
          ),
        ],
      ),
    ],
  );
}
