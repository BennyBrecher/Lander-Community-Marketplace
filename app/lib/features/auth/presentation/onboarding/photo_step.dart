// Wizard step 5: a profile picture, and making the account (SRS 3.1, step 4: "if left empty will just be
// initials"). The picture comes from the phone's photo library, shrunk to 512 pixels on its longest side; "Skip"
// (top right) makes the account with initials instead.
//
// "Create account" saves the account on this phone with the password kept only as a salted hash
// (features/auth/data/accounts_repository.dart), signs the student in, and the router takes them to Home.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/account_avatar.dart';
import '../../../../core/widgets/haptics.dart';
import '../../../listings/data/listing_photo.dart';
import '../../../listings/data/photo_picker.dart';
import '../../data/account.dart';
import '../../data/accounts_repository.dart';
import '../../data/session.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

/// The longest side of a profile picture, in pixels. The biggest place it is drawn is the Account page's 96-point
/// disc, 288 pixels on this phone, so 512 is plenty.
const double profilePhotoLongestSide = 512;

/// The picker the wizard uses. Tests replace it with one that hands back a picture straight away.
final Provider<PhotoPicker> profilePhotoPickerProvider =
    Provider<PhotoPicker>((Ref ref) => LibraryPhotoPicker(null, profilePhotoLongestSide));

class PhotoStep extends ConsumerStatefulWidget {
  const PhotoStep({super.key});

  @override
  ConsumerState<PhotoStep> createState() => _PhotoStepState();
}

class _PhotoStepState extends ConsumerState<PhotoStep> {
  /// A sentence under the picture when the library could not be opened, or null.
  String? _pickProblem;

  Future<void> _pick() async {
    playHaptic(ref, Haptic.selection);
    final ListingPhoto? photo;
    try {
      photo = await ref.read(profilePhotoPickerProvider).pickFromLibrary();
    } on PlatformException {
      // The student has said no to LCM seeing their photos (the iPhone asks once). SRS 4.3: say so.
      if (mounted) {
        setState(() => _pickProblem = 'LCM cannot open your photos. Allow it in the iPhone\'s Settings, or skip.');
      }
      return;
    }
    if (photo == null || !mounted) return; // closed the library without choosing: nothing changes
    final Uint8List bytes = photo.bytes;
    ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(photo: bytes));
    setState(() => _pickProblem = null);
  }

  void _remove() {
    playHaptic(ref, Haptic.selection);
    ref.read(onboardingDraftProvider.notifier).update((OnboardingDraft d) => d.copyWith(clearPhoto: true));
  }

  /// Makes the account ([withPhoto] false = initials, whatever was chosen) and signs in.
  void _create({required bool withPhoto}) {
    final OnboardingDraft draft = ref.read(onboardingDraftProvider);
    // The router only opens this step once the others are done; this is the last check before anything is saved.
    final OnboardingStep? unfinished = draft.firstUnfinishedBefore(OnboardingStep.photo);
    if (unfinished != null) {
      context.go(RoutePaths.onboarding(unfinished.name));
      return;
    }
    final Account account = ref.read(accountsProvider.notifier).create(
          NewAccount(
            tenantId: draft.tenantId!,
            email: draft.email,
            username: draft.username,
            major: draft.major!,
            photo: withPhoto ? draft.photo : null,
          ),
          draft.password,
        );
    playHaptic(ref, Haptic.success);
    // The password leaves memory with the draft. Signing in makes the router swap the wizard for Home.
    ref.read(onboardingDraftProvider.notifier).reset();
    ref.read(sessionProvider.notifier).signInAs(account.id);
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingDraft draft = ref.watch(onboardingDraftProvider);
    final Uint8List? photo = draft.photo;
    return OnboardingFrame(
      step: OnboardingStep.photo,
      title: 'Add a profile picture',
      lead: 'Optional. Without one, your initials show instead.',
      buttonLabel: 'Create account',
      onContinue: () => _create(withPhoto: true),
      trailing: photo == null
          ? GateLink(
              key: const Key('onboarding-skip'),
              label: 'Skip',
              onBlue: true,
              onTap: () => _create(withPhoto: false),
            )
          : null,
      card: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AccountAvatar(
            key: const Key('onboarding-avatar'),
            initials: initialsFromName(draft.username),
            photo: photo,
            size: AppCards.profileDisc + AppSpace.s24,
          ),
          const SizedBox(height: AppSpace.s12),
          Text(draft.username.trim(), style: AppType.headline, textAlign: TextAlign.center),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpace.s16,
            children: <Widget>[
              GateLink(
                key: const Key('onboarding-pick-photo'),
                label: photo == null ? 'Choose a photo' : 'Change photo',
                onTap: _pick,
              ),
              if (photo != null)
                GateLink(key: const Key('onboarding-remove-photo'), label: 'Remove photo', onTap: _remove),
            ],
          ),
          if (_pickProblem != null) ...<Widget>[
            const SizedBox(height: AppSpace.s8),
            GateError(_pickProblem!, key: const Key('onboarding-photo-error')),
          ],
        ],
      ),
    );
  }
}
