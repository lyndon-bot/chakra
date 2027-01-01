import 'package:flutter/material.dart';

import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/usage_event_repository.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../profile/profile_form.dart';
import '../../theme/zen_buttons.dart';

/// First-run local profile onboarding (F-012).
///
/// The page collects the profile, targets, timezone, and explicit usage-event
/// consent. It performs no navigation itself: the root profile stream switches
/// to the app shell once [ProfileRepository.saveProfile] succeeds.
class OnboardingPage extends StatefulWidget {
  /// Creates onboarding with the production repositories.
  const OnboardingPage({
    super.key,
    required this.profileRepository,
    required this.usageEventRepository,
  });

  /// Local profile repository.
  final ProfileRepository profileRepository;

  /// Local usage-event repository (single consent writer).
  final UsageEventRepository usageEventRepository;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final GlobalKey<ProfileFieldsState> _fieldsKey =
      GlobalKey<ProfileFieldsState>();
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    final fields = _fieldsKey.currentState;
    if (fields == null || !fields.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.profileRepository.saveProfile(fields.settings);
      if (fields.usageEventsOptIn) {
        await widget.usageEventRepository.enableOptIn();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error =
            'Could not save your local profile. Please check the fields and '
            'try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ZenReveal(
                    beginOffset: Offset.zero,
                    beginScale: 0.9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/branding/zen_monkey_icon.png',
                        width: 28,
                        height: 28,
                        semanticLabel: 'Zen Monkey app icon',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Zen Monkey',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const ZenPageHeading(
                title: 'A calm place to begin',
                subtitle:
                    'Set up your local profile. You can change any of this '
                    'later from Profile.',
              ),
              const SizedBox(height: 20),
              const ZenInfoCard(
                icon: Icons.lock_outline,
                title: 'Stays on this device',
                message:
                    'No account, no server, no sync, and no password recovery. '
                    'Your profile and logs are stored locally on this device.',
              ),
              const SizedBox(height: 20),
              ZenCard(
                child: ProfileFields(
                  key: _fieldsKey,
                  initial: ProfileFormValues.onboardingDefaults,
                ),
              ),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('onboarding-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ZenFilledButton(
                key: const Key('onboarding-submit'),
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_saving ? 'Saving…' : 'Create local profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
