import 'package:flutter/material.dart';

import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'credits_page.dart';
import '../../theme/zen_buttons.dart';

/// Profile tab showing the current local profile and an entry to settings.
class ProfilePage extends StatelessWidget {
  /// Creates the profile summary page.
  const ProfilePage({
    super.key,
    required this.profile,
    required this.onEdit,
    this.extraSection,
  });

  /// Current local profile.
  final UserProfile profile;

  /// Opens the profile/settings editor.
  final VoidCallback onEdit;

  /// Optional host-provided section appended inside the Profile scroll view
  /// (the production shell embeds the P2.6 milestone/quote cards here).
  final Widget? extraSection;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenPageHeading(
            title: 'Your profile',
            subtitle:
                'These preferences shape logging and targets. Nothing here '
                'leaves this device.',
          ),
          const SizedBox(height: 16),
          ZenCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SummaryRow(
                  label: 'Display name',
                  value: profile.name.isEmpty ? 'Not set' : profile.name,
                ),
                const _SummaryDivider(),
                _SummaryRow(
                  label: 'Weight unit',
                  value: profile.weightUnit == WeightUnit.kg ? 'kg' : 'lb',
                ),
                const _SummaryDivider(),
                _SummaryRow(
                  label: 'Height',
                  value: profile.heightCm == null
                      ? 'Not set'
                      : '${profile.heightCm} cm',
                ),
                const _SummaryDivider(),
                _SummaryRow(label: 'Sleep target', value: _sleepText(profile)),
                const _SummaryDivider(),
                _SummaryRow(
                  label: 'Daily water target',
                  value: profile.waterTargetCups == null
                      ? 'Not set'
                      : '${profile.waterTargetCups} cups',
                ),
                const _SummaryDivider(),
                _SummaryRow(label: 'Cup volume', value: '${profile.cupMl} ml'),
                const _SummaryDivider(),
                _SummaryRow(
                  label: 'Time zone',
                  value: _timeZoneLabel(profile.timeZone),
                ),
                const _SummaryDivider(),
                _SummaryRow(
                  label: 'Local screen-view context',
                  value: profile.usageEventsOptIn ? 'On' : 'Off',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ZenFilledButton.icon(
            key: const Key('open-profile-settings'),
            onPressed: onEdit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit profile & settings'),
          ),
          const SizedBox(height: 12),
          ZenOutlinedButton.icon(
            key: const Key('open-credits-page'),
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const CreditsPage()),
              );
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.library_books_outlined),
            label: const Text('Sources & licenses'),
          ),
          const SizedBox(height: 16),
          Text(
            'Local-only profile: there is no account, server, or password '
            'recovery. You can clear this profile at any time from settings.',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.4,
            ),
          ),
          if (extraSection != null) ...[
            const SizedBox(height: 20),
            const Divider(height: 1, color: ZenColors.line),
            const SizedBox(height: 20),
            extraSection!,
          ],
        ],
      ),
    );
  }

  String _sleepText(UserProfile profile) {
    final minimum = profile.sleepTargetMin;
    final maximum = profile.sleepTargetMax;
    if (minimum == null || maximum == null) return 'Not set';
    return '${_hoursText(minimum)} – ${_hoursText(maximum)}';
  }

  String _hoursText(int minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes % 60;
    if (remainder == 0) return '$hours h';
    return '$hours h $remainder min';
  }

  String _timeZoneLabel(String timeZone) {
    switch (timeZone) {
      case 'local':
        return 'Device time zone';
      case 'UTC':
        return 'UTC';
      default:
        return timeZone;
    }
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(color: ZenColors.muted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 16, color: ZenColors.line);
  }
}
