// The "Glass style" control: Liquid, Frosted or Solid. Settings shows it, and so does the glass lab.
//
// On the website it offers Frosted and Solid only: Flutter's web engine has no filter that bends what is behind a piece
// of glass (`ImageFilter.shader`, Flutter 3.47.2), so Liquid cannot be drawn there, on any device.
//
// It is a plain (non-glass) control on purpose: it is what you use when glass is hard to read.
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/browser_window.dart';
import '../theme/app_tokens.dart';
import 'lcm_glass.dart';

class GlassStylePicker extends ConsumerWidget {
  const GlassStylePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool locked = ref.watch(glassLockedToSolidProvider);
    final GlassMode shown = ref.watch(glassModeProvider);
    final bool browser = ref.watch(onWebsiteProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // IgnorePointer + a lower opacity: while an iPhone accessibility switch forces Solid, the control shows
        // the answer but cannot be changed.
        IgnorePointer(
          ignoring: locked,
          child: Opacity(
            opacity: locked ? 0.55 : 1,
            child: CupertinoSlidingSegmentedControl<GlassMode>(
              key: const Key('glass-style-picker'),
              groupValue: shown,
              backgroundColor: AppColors.surfaceSunken,
              thumbColor: AppColors.surface,
              onValueChanged: (GlassMode? mode) {
                if (mode != null) ref.read(glassStyleChoiceProvider.notifier).choose(mode);
              },
              children: <GlassMode, Widget>{
                for (final GlassMode mode in GlassMode.values)
                  if (mode != GlassMode.liquid || !browser)
                    mode: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                      child: Text(mode.label, style: AppType.subheadStrong),
                    ),
              },
            ),
          ),
        ),
        if (locked)
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.s8),
            child: Text(
              'Locked to Solid because Reduce Transparency or Increase Contrast is on in the iPhone\'s settings.',
              style: AppType.footnote,
            ),
          ),
      ],
    );
  }
}
