import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/local_profile_reset.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/usage_event_repository.dart';
import '../../domain/owner_import/owner_journal_importer.dart';
import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import '../feedback/feedback_service.dart';
import '../feedback/zen_activity_scope.dart';
import '../notifications/daily_wisdom_notification_section.dart';
import '../notifications/daily_wisdom_notification_service.dart';
import '../tutorial/first_use_tutorial.dart';
import 'formula_reference_page.dart';
import 'owner_journal_import_page.dart';
import 'profile_form.dart';
import '../../theme/zen_buttons.dart';

/// Settings/edit screen for the local profile, targets, and consent (F-012).
class ProfileSettingsPage extends StatefulWidget {
  /// Creates the settings editor for [profile].
  const ProfileSettingsPage({
    super.key,
    required this.profile,
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
    this.ownerJournalImporter,
    this.feedbackService,
    this.notifications,
  });

  /// Current local profile being edited.
  final UserProfile profile;

  /// Local profile repository.
  final ProfileRepository profileRepository;

  /// Local usage-event repository (single consent writer).
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability.
  final LocalProfileReset profileReset;

  /// Optional owner-authorized journal importer entry (the production shell
  /// supplies it through its integrations bundle).
  final OwnerJournalImporter? ownerJournalImporter;

  /// Optional F-020 feedback service. When null the page reads the shared
  /// service from [ZenActivityScope].
  final FeedbackService? feedbackService;

  /// Optional F-022 local daily-wisdom notification service. When null the
  /// page reads [ZenActivityScope.notifications]; when that is also null the
  /// reminder section is hidden (tests/embedding).
  final DailyWisdomNotificationService? notifications;

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  final GlobalKey<ProfileFieldsState> _fieldsKey =
      GlobalKey<ProfileFieldsState>();
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    final fields = _fieldsKey.currentState;
    if (fields == null || !fields.validate()) return;

    final settings = fields.settings;
    final consent = fields.usageEventsOptIn;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await widget.profileRepository.saveProfile(settings);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not save your profile. Please check the fields.';
      });
      return;
    }

    if (consent != widget.profile.usageEventsOptIn) {
      try {
        if (consent) {
          await widget.usageEventRepository.enableOptIn();
        } else {
          await widget.usageEventRepository.disableAndPurge();
        }
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error =
              'Profile saved, but local screen-view context could not be '
              'updated. Try again.';
        });
        return;
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _openFormulaReference() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => const FormulaReferencePage(),
      ),
    );
  }

  void _openOwnerImport() {
    final importer = widget.ownerJournalImporter;
    if (importer == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => OwnerJournalImportPage(importer: importer),
      ),
    );
  }

  Future<void> _showTutorial() async {
    await showFirstUseTutorial(context, onDone: () {}, onSkip: () {});
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: ZenColors.surface,
          title: const Text('Clear local profile?'),
          content: const Text(
            'This removes your name, targets, and preferences from this '
            'device. It also turns off local screen-view context and deletes '
            'saved screen views. Logged entries are not deleted. This cannot '
            'be undone.',
          ),
          actions: [
            ZenTextButton(
              key: const Key('cancel-reset-button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ZenFilledButton(
              key: const Key('confirm-reset-button'),
              style: FilledButton.styleFrom(
                backgroundColor: ZenColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Clear profile'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) await _reset();
  }

  Future<void> _reset() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // UsageEventRepository is the single consent writer; clear it first so
      // no local screen views remain after the profile row is removed.
      await widget.usageEventRepository.disableAndPurge();
      await widget.profileReset.clearProfile();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not clear the local profile. Please try again.';
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final feedback =
        widget.feedbackService ?? ZenActivityScope.maybeRead(context)?.feedback;
    final notifications =
        widget.notifications ??
        ZenActivityScope.maybeRead(context)?.notifications;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ZenInfoCard(
                icon: Icons.lock_outline,
                title: 'Local data on this device',
                message:
                    'No account, no server, and no sync. There is no password '
                    'recovery. Clearing your profile removes it from this '
                    'device.',
              ),
              const SizedBox(height: 16),
              ZenCard(
                child: ProfileFields(
                  key: _fieldsKey,
                  initial: ProfileFormValues.fromProfile(widget.profile),
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('settings-error'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: ZenColors.error,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ZenFilledButton(
                key: const Key('profile-save-button'),
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_busy ? 'Saving…' : 'Save changes'),
              ),
              const SizedBox(height: 28),
              const ZenSectionTitle('Formula reference'),
              const SizedBox(height: 8),
              Text(
                'A read-only guide to the rules the app uses for Zen Coins, '
                'cardio points, strength volume, muscle attribution, the load '
                'check, weekly bonuses, and the daily quote.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenOutlinedButton.icon(
                key: const Key('open-formula-reference'),
                onPressed: _busy ? null : _openFormulaReference,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('How Zen Monkey calculates things'),
              ),
              if (feedback != null) ...[
                const SizedBox(height: 28),
                const ZenSectionTitle('Feedback'),
                const SizedBox(height: 8),
                Text(
                  'These switches apply immediately and are stored on this '
                  'device.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: ZenColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: feedback,
                  builder: (context, _) {
                    return ZenCard(
                      child: Column(
                        children: [
                          SwitchListTile(
                            key: const Key('feedback-haptics-switch'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Haptics'),
                            subtitle: const Text(
                              'Light vibration when you save a log or finish a '
                              'workout. Follows your device haptic settings.',
                            ),
                            value: feedback.hapticsEnabled,
                            onChanged: (value) {
                              ZenSoundScope.play(
                                context,
                                value
                                    ? ZenSoundEvent.toggleEnable
                                    : ZenSoundEvent.toggleDisable,
                              );
                              unawaited(feedback.setHapticsEnabled(value));
                            },
                          ),
                          const Divider(height: 1, color: ZenColors.line),
                          SwitchListTile(
                            key: const Key('feedback-sounds-switch'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Sounds'),
                            subtitle: const Text(
                              'Bundled tap, chime, and chakra sounds for '
                              'buttons, logs, and rewards. Off by default; '
                              'follows device silent mode and media volume.',
                            ),
                            value: feedback.soundsEnabled,
                            onChanged: (value) {
                              if (value) {
                                unawaited(feedback.setSoundsEnabled(true));
                                ZenSoundScope.play(
                                  context,
                                  ZenSoundEvent.toggleEnable,
                                );
                              } else {
                                ZenSoundScope.play(
                                  context,
                                  ZenSoundEvent.toggleDisable,
                                );
                                unawaited(feedback.setSoundsEnabled(false));
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              if (notifications != null) ...[
                const SizedBox(height: 28),
                DailyWisdomNotificationSection(service: notifications),
              ],
              const SizedBox(height: 28),
              const ZenSectionTitle('Guided tour'),
              const SizedBox(height: 8),
              Text(
                'Replay the short walkthrough of Home, Training, Nutrition, '
                'and Wellbeing whenever you like.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenOutlinedButton.icon(
                key: const Key('profile-replay-tutorial'),
                onPressed: _busy ? null : _showTutorial,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.tour_outlined),
                label: const Text('Replay app tour'),
              ),
              const SizedBox(height: 28),
              const ZenSectionTitle('Reset'),
              const SizedBox(height: 8),
              Text(
                'Clear your local profile and return to onboarding. Logged '
                'entries are kept.',
                style: textTheme.bodyMedium?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              ZenOutlinedButton.icon(
                key: const Key('profile-reset-button'),
                onPressed: _busy ? null : _confirmReset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ZenColors.error,
                  side: const BorderSide(color: ZenColors.error),
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Clear local profile'),
              ),
              if (widget.ownerJournalImporter != null) ...[
                const SizedBox(height: 28),
                const ZenSectionTitle('Owner history import'),
                const SizedBox(height: 8),
                const ZenInfoCard(
                  icon: Icons.history,
                  title: 'Owner-authorized journal import',
                  message:
                      'Import the owner journal JSON from this device. This '
                      'explicit import path earns Zen Coins and workout '
                      'streaks for imported dated sessions under the D-50 '
                      'owner exception; ordinary imported history stays '
                      'excluded. The file is not uploaded or bundled.',
                ),
                const SizedBox(height: 12),
                ZenOutlinedButton.icon(
                  key: const Key('open-owner-import'),
                  onPressed: _busy ? null : _openOwnerImport,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  icon: const Icon(Icons.file_open_outlined),
                  label: const Text('Owner journal import'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
