// Wizard step 3: a unique username and a password, typed twice (SRS 3.1, step 2). Every problem is shown at once,
// each under the field it is about, and nothing typed is cleared (SRS 4.1.1). The rules live in
// features/auth/data/account_rules.dart; whether the username is taken is asked of the accounts on this phone.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_paths.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/haptics.dart';
import '../../data/account_rules.dart';
import '../../data/accounts_repository.dart';
import '../../data/tenants.dart';
import '../gate_parts.dart';
import 'onboarding_draft.dart';
import 'onboarding_frame.dart';

class AccountStep extends ConsumerStatefulWidget {
  const AccountStep({super.key});

  @override
  ConsumerState<AccountStep> createState() => _AccountStepState();
}

/// The step's three fields.
enum _Field { username, password, repeat }

class _AccountStepState extends ConsumerState<AccountStep> {
  // Each starts with what was typed before, so Back and forward again keeps everything.
  late final TextEditingController _username =
      TextEditingController(text: ref.read(onboardingDraftProvider).username);
  late final TextEditingController _password =
      TextEditingController(text: ref.read(onboardingDraftProvider).password);
  late final TextEditingController _repeat =
      TextEditingController(text: ref.read(onboardingDraftProvider).passwordRepeat);
  final Map<_Field, FocusNode> _focus = <_Field, FocusNode>{for (final _Field f in _Field.values) f: FocusNode()};

  /// The sentence under each field after a refused Continue. A field with no problem has no entry.
  Map<_Field, String> _problems = const <_Field, String>{};

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _repeat.dispose();
    for (final FocusNode node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// Saves what was typed into the draft and clears that field's problem (the others stay until fixed).
  void _typed(_Field field) {
    ref.read(onboardingDraftProvider.notifier).update(
          (OnboardingDraft d) => d.copyWith(
            username: _username.text,
            password: _password.text,
            passwordRepeat: _repeat.text,
          ),
        );
    if (_problems.containsKey(field)) setState(() => _problems = Map<_Field, String>.of(_problems)..remove(field));
  }

  void _continue(Tenant tenant) {
    final String? usernameRule = usernameProblem(_username.text);
    final Map<_Field, String> problems = <_Field, String>{
      _Field.username: ?(usernameRule ??
          (ref.read(accountsProvider.notifier).isUsernameTaken(_username.text, tenant.id)
              ? 'That username is taken at ${tenant.name}. Try another.'
              : null)),
      _Field.password: ?passwordProblem(_password.text),
      _Field.repeat: ?passwordRepeatProblem(_password.text, _repeat.text),
    };
    if (problems.isNotEmpty) {
      playHaptic(ref, Haptic.error);
      setState(() => _problems = problems);
      // The cursor goes to the first field with a problem.
      _focus[_Field.values.firstWhere(problems.containsKey)]!.requestFocus();
      return;
    }
    playHaptic(ref, Haptic.selection);
    unawaited(context.push(RoutePaths.onboarding(OnboardingStep.major.name)));
  }

  @override
  Widget build(BuildContext context) {
    final Tenant tenant = ref.watch(onboardingDraftProvider.select((OnboardingDraft d) => d.tenant)) ?? landerCollege;
    return OnboardingFrame(
      step: OnboardingStep.account,
      title: 'Choose a username and password',
      lead: 'You sign in with these. Other students see your username.',
      buttonLabel: 'Continue',
      onContinue: () => _continue(tenant),
      // AutofillGroup lets the iPhone offer to save the new username and password together.
      card: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const GateLabel('Username', required: true),
            const SizedBox(height: AppSpace.s8),
            _field(
              _Field.username,
              _username,
              placeholder: 'For example yoni.adler',
              autofill: AutofillHints.newUsername,
            ),
            _note(
              _Field.username,
              '$usernameMinLength to $usernameMaxLength letters, numbers, dots or underscores.',
            ),
            const SizedBox(height: AppSpace.s16),
            const GateLabel('Password', required: true),
            const SizedBox(height: AppSpace.s8),
            _field(_Field.password, _password, obscure: true, autofill: AutofillHints.newPassword),
            _note(_Field.password, 'At least $passwordMinLength characters.'),
            const SizedBox(height: AppSpace.s16),
            const GateLabel('Password again', required: true),
            const SizedBox(height: AppSpace.s8),
            _field(
              _Field.repeat,
              _repeat,
              obscure: true,
              autofill: AutofillHints.newPassword,
              done: () => _continue(tenant),
            ),
            _note(_Field.repeat, null),
          ],
        ),
      ),
    );
  }

  Widget _field(
    _Field field,
    TextEditingController controller, {
    required String autofill,
    String? placeholder,
    bool obscure = false,
    VoidCallback? done,
  }) {
    final _Field? after = field.index + 1 < _Field.values.length ? _Field.values[field.index + 1] : null;
    return GateField(
      key: Key('onboarding-${field.name}'),
      controller: controller,
      focus: _focus[field],
      error: _problems.containsKey(field),
      placeholder: placeholder,
      obscure: obscure,
      action: done == null ? TextInputAction.next : TextInputAction.done,
      autofill: <String>[autofill],
      onChanged: (_) => _typed(field),
      // The keyboard's return key moves to the next field, and on the last one presses Continue.
      onSubmitted: done ?? (after == null ? null : _focus[after]!.requestFocus),
    );
  }

  /// Under a field: its problem in red, or else a quiet hint ([hint] null = nothing).
  Widget _note(_Field field, String? hint) {
    final String? problem = _problems[field];
    if (problem != null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpace.s8),
        child: GateError(problem, key: Key('onboarding-${field.name}-error')),
      );
    }
    if (hint == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8),
      child: Text(hint, style: AppType.footnote),
    );
  }
}
