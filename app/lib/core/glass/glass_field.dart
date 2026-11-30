// The glass search field: a pill you can type in, floating over the page. Tier `field` (spec 3.2), which is
// tinted enough for typed text and for the grey placeholder to stay readable over any picture. It is the ONLY
// text field in the app that is glass; every other field is solid, because typing on glass is tiring (spec 3.4).
//
// It is built on LcmGlassSurface, so in `solid` mode it becomes an opaque pill of the same size by itself.
import 'package:flutter/cupertino.dart';

import '../theme/app_tokens.dart';
import 'lcm_glass.dart';

class LcmGlassSearchField extends StatelessWidget {
  const LcmGlassSearchField({
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.scheme,
    super.key,
  });

  /// Holds the typed text. The screen owns it, so the screen can clear it.
  final TextEditingController controller;

  /// Says whether the field is in use (has the keyboard). The screen owns it for the same reason.
  final FocusNode focusNode;

  final String placeholder;

  /// Runs on every keystroke: search in LCM is live, there is nothing to press.
  final ValueChanged<String>? onChanged;

  /// Runs when the keyboard's Search key is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Runs after the clear button empties the field.
  final VoidCallback? onCleared;

  final GlassScheme? scheme;

  @override
  Widget build(BuildContext context) {
    final GlassScheme room = scheme ?? GlassSchemeScope.of(context);
    final Color ink = lcmOnGlass(room);
    // Grey is allowed on `field` glass in the light room (5.52 at worst); on the board everything is white.
    final Color quiet = room == GlassScheme.light ? AppColors.inkSecondary : AppColors.white;

    return LcmGlassSurface(
      tier: GlassTier.field,
      scheme: room,
      radius: lcmPillRadius,
      height: AppMetrics.controlSize,
      child: Row(
        children: <Widget>[
          Expanded(
            // Text inside chrome stops growing at 130 %, so huge text cannot burst the pill.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: AppType.chromeMaxTextScale,
              child: CupertinoTextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                placeholder: placeholder,
                placeholderStyle: AppType.body.copyWith(color: quiet),
                style: AppType.body.copyWith(color: ink),
                cursorColor: lcmAccentOnGlass(room),
                // No box of its own: the glass pill is the box.
                decoration: null,
                // Text stays 10 or more in from the glass edge, where the rim bends what is under it (spec 3.5).
                padding: const EdgeInsets.only(left: AppSpace.s20, right: AppSpace.s4),
                textInputAction: TextInputAction.search,
                autocorrect: false,
                enableSuggestions: false,
                maxLines: 1,
              ),
            ),
          ),
          // The clear button shows only while there is something to clear.
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (BuildContext context, TextEditingValue value, Widget? _) {
              if (value.text.isEmpty) return const SizedBox(width: AppSpace.s16);
              return Semantics(
                button: true,
                label: 'Clear search',
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('search-clear'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller.clear();
                    onChanged?.call('');
                    onCleared?.call();
                  },
                  child: SizedBox.square(
                    dimension: AppMetrics.minTapTarget,
                    child: Icon(AppIcons.clear, size: AppMetrics.discIcon, color: quiet),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
