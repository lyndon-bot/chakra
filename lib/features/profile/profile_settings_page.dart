import 'package:flutter/material.dart';

import '../../data/repositories/local_profile_reset.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/usage_event_repository.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'profile_form.dart';

/// Settings/edit screen for the local profile, targets, and consent (F-012).
class ProfileSettingsPage extends StatefulWidget {
  /// Creates the settings editor for [profile].
  const ProfileSettingsPage({
    super.key,
    required this.profile,
    required this.profileRepository,
    required this.usageEventRepository,
    required this.profileReset,
  });

  /// Current local profile being edited.
  final UserProfile profile;

  /// Local profile repository.
  final ProfileRepository profileRepository;

  /// Local usage-event repository (single consent writer).
  final UsageEventRepository usageEventRepository;

  /// Local profile reset capability.
  final LocalProfileReset profileReset;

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
            TextButton(
              key: const Key('cancel-reset-button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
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
              FilledButton(
                key: const Key('profile-save-button'),
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_busy ? 'Saving…' : 'Save changes'),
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
              OutlinedButton.icon(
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
            ],
          ),
        ),
      ),
    );
  }
}
