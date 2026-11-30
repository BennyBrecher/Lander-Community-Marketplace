// The glass lab: a debug page for MEASURING glass, not for students. Spec 3.6.
//
// Four colours scroll behind one sample of every tier in both schemes: black, the darkest blue, white and flame.
// A capture of this page in the simulator gives real pixels to check the contrast sums against: light glass is
// measured over black (the worst thing that could be behind it) and board glass over white.
//
// How to open it: in a debug build, hold a finger on the title pill of any tab. It is not in a release build.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_tokens.dart';
import '../widgets/chrome_backing.dart';
import '../widgets/main_button.dart';
import '../widgets/toast.dart';
import 'glass.dart';
import 'lcm_glass.dart';

class GlassLab extends ConsumerWidget {
  const GlassLab({super.key});

  /// Each band of colour is this tall: taller than the block of samples, so at rest every sample in a column
  /// sits over ONE colour.
  static const double bandHeight = 300;

  /// The samples: 48 tall, 16 apart. Fixed numbers, so a capture can be measured at known points.
  static const double sampleHeight = 48;
  static const double sampleGap = 16;

  // The left column (light glass) starts over black; the right column (board glass) starts over white. Those
  // are the two worst cases, so the first capture shows both.
  static const List<Color> _left = <Color>[
    AppColors.black,
    AppColors.brandBlueDeep,
    AppColors.white,
    AppColors.brandFlame,
  ];
  static const List<Color> _right = <Color>[
    AppColors.white,
    AppColors.brandFlame,
    AppColors.black,
    AppColors.brandBlueDeep,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final GlassMode mode = ref.watch(glassModeProvider);
    final double top = safe.top + AppMetrics.headerHeight + AppMetrics.chromeFade;

    return GlassScaffold(
      backgroundColor: AppColors.canvas,
      statusBarStyle: GlassStatusBarStyle.dark,
      edgeFade: false,
      bodyOverlays: <Widget>[Positioned.fill(child: ChromeBacking(topCover: safe.top + AppMetrics.headerHeight))],
      appBar: LcmGlassHeader(
        title: 'Glass lab',
        leading: LcmGlassIconButton(
          key: const Key('page-back'),
          label: 'Back',
          icon: AppIcons.back,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Stack(
        children: <Widget>[
          // The scrolling bands of colour.
          Positioned.fill(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: 12,
              itemBuilder: (BuildContext context, int i) => SizedBox(
                height: i == 0 ? bandHeight + top : bandHeight,
                child: Row(
                  // Stretch: each half fills the band's full height (a box with nothing in it would
                  // otherwise shrink to no height at all).
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: ColoredBox(color: _left[i % _left.length])),
                    Expanded(child: ColoredBox(color: _right[i % _right.length])),
                  ],
                ),
              ),
            ),
          ),
          // The samples float over the bands and do not scroll.
          Positioned(
            top: top,
            left: AppSpace.chromeInset,
            right: AppSpace.chromeInset,
            child: IgnorePointer(
              child: GlassIsolationScope(
                isolated: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Expanded(child: _SampleColumn(scheme: GlassScheme.light)),
                    const SizedBox(width: AppSpace.s16),
                    const Expanded(child: _SampleColumn(scheme: GlassScheme.board)),
                  ],
                ),
              ),
            ),
          ),
          // The mode switch, on a solid panel so it can always be read.
          Positioned(
            left: AppSpace.chromeInset,
            right: AppSpace.chromeInset,
            bottom: safe.bottom + AppSpace.s16,
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.surface,
                shadows: AppShadows.lift,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.panel))),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('GLASS STYLE · NOW ${mode.label.toUpperCase()}', style: AppType.kicker),
                    const SizedBox(height: AppSpace.s8),
                    const GlassStylePicker(),
                    const SizedBox(height: AppSpace.s12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: MainButton(
                            key: const Key('lab-open-sheet'),
                            label: 'Open a sheet',
                            height: 44,
                            onPressed: () => showLcmGlassSheet<void>(
                              context: context,
                              builder: (_) => const _LabSheet(),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s12),
                        Expanded(
                          child: MainButton(
                            key: const Key('lab-show-toast'),
                            label: 'Show a toast',
                            height: 44,
                            onPressed: () => showLcmToast(
                              context,
                              message: 'Removed from Bookmarks',
                              actionLabel: 'Undo',
                              onAction: () {},
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s8),
                    const Text(
                      'Left: light glass, starting over black. Right: board glass, starting over white. '
                      'Scroll to move other colours under the samples.',
                      style: AppType.footnote,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the lab's sheet holds: plain words on the sheet's glass, and nothing that is glass itself.
class _LabSheet extends StatelessWidget {
  const _LabSheet();

  @override
  Widget build(BuildContext context) {
    final Color main = lcmOnGlass(GlassSchemeScope.of(context));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s32, AppSpace.s24, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('A glass sheet', style: AppType.title3.copyWith(color: main)),
          const SizedBox(height: AppSpace.s8),
          Text(
            'This is the most tinted glass in the app, because whole sentences sit on it. '
            'The page behind it is dimmed.',
            style: AppType.body.copyWith(color: main),
          ),
        ],
      ),
    );
  }
}

/// One sample of each tier, top to bottom: clear, chrome, field, sheet.
class _SampleColumn extends StatelessWidget {
  const _SampleColumn({required this.scheme});

  final GlassScheme scheme;

  @override
  Widget build(BuildContext context) {
    final bool light = scheme == GlassScheme.light;
    final Color main = lcmOnGlass(scheme);
    // The second colour each tier is allowed to carry (spec 3.5): on light glass, Lander blue on `chrome` and
    // the quieter grey on `field` and `sheet`; on board glass, flame everywhere.
    final Color accent = light ? AppColors.brandBlue : AppColors.brandFlame;
    final String accentName = light ? 'blue' : 'flame';
    final Color quiet = light ? AppColors.inkSecondary : AppColors.brandFlame;
    final String quietName = light ? 'grey' : 'flame';

    return GlassSchemeScope(
      scheme: scheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // `clear` carries an icon and never text.
          Row(
            children: <Widget>[
              LcmGlassIconButton(label: 'clear sample', icon: AppIcons.settings, onPressed: () {}),
              const SizedBox(width: AppSpace.s8),
              LcmGlassIconButton(label: 'clear sample', icon: AppIcons.filters, onPressed: () {}),
            ],
          ),
          const SizedBox(height: GlassLab.sampleGap),
          _Sample(tier: GlassTier.chrome, name: 'chrome', main: main, second: accent, secondName: accentName),
          const SizedBox(height: GlassLab.sampleGap),
          _Sample(tier: GlassTier.field, name: 'field', main: main, second: quiet, secondName: quietName),
          const SizedBox(height: GlassLab.sampleGap),
          _Sample(tier: GlassTier.sheet, name: 'sheet', main: main, second: quiet, secondName: quietName),
          const SizedBox(height: GlassLab.sampleGap),
          // The two small primitives: a chip you can remove, and a one-word text button.
          Row(
            children: <Widget>[
              LcmGlassChip(label: 'Chip', onDeleted: () {}),
              const SizedBox(width: AppSpace.s8),
              LcmGlassTextButton(label: 'Cancel', onPressed: () {}),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample({
    required this.tier,
    required this.name,
    required this.main,
    required this.second,
    required this.secondName,
  });

  final GlassTier tier;
  final String name;
  final Color main;
  final Color second;
  final String secondName;

  @override
  Widget build(BuildContext context) {
    return LcmGlassSurface(
      tier: tier,
      radius: lcmPillRadius,
      height: GlassLab.sampleHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      alignment: Alignment.centerLeft,
      // The words stop well short of the right-hand end, which is left bare so its colour can be measured.
      child: Row(
        children: <Widget>[
          Text(name, style: AppType.headline.copyWith(color: main)),
          const SizedBox(width: AppSpace.s8),
          Text(secondName, style: AppType.subheadStrong.copyWith(color: second)),
        ],
      ),
    );
  }
}
