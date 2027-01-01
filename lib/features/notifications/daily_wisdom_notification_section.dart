/// Settings section for F-022 opt-in local daily-wisdom notifications.
///
/// Shown in Profile → Edit profile & settings after Feedback when a service is
/// provided. Widget tests inject a fake-backed service; when no service exists
/// (tests/embedding) the host page omits this section entirely.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'daily_wisdom_notification_service.dart';

/// Explains and toggles the opt-in local daily reflection reminder.
class DailyWisdomNotificationSection extends StatelessWidget {
  /// Creates the settings section for [service].
  const DailyWisdomNotificationSection({super.key, required this.service});

  /// Shared daily-wisdom notification service.
  final DailyWisdomNotificationService service;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final canToggle = service.isLoaded && !service.busy;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ZenSectionTitle('Daily wisdom notification'),
            const SizedBox(height: 8),
            Text(
              'Optional local reflection reminders. Off by default. When on, '
              'Zen Monkey schedules one notification per day at 08:00 device '
              'local time for the next 60 days. Delivery is inexact, so '
              'Android may show it a little later. The 60-day window refreshes '
              'when you open the app; reminders stop after 60 days without '
              'opening it. After a device restart, open the app to restore '
              'the reminder schedule. No server push, no network, no catch-up '
              'messages, and no streak shaming.',
              style: textTheme.bodyMedium?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ZenCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    key: const Key('daily-wisdom-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Daily reflection reminder'),
                    subtitle: const Text(
                      'One local notification per day at 08:00 device local '
                      'time. Applies immediately; no profile save needed.',
                    ),
                    value: service.enabled,
                    onChanged: canToggle
                        ? (value) {
                            ZenSoundScope.play(
                              context,
                              value
                                  ? ZenSoundEvent.toggleEnable
                                  : ZenSoundEvent.toggleDisable,
                            );
                            unawaited(service.setEnabled(value));
                          }
                        : null,
                  ),
                  const Divider(height: 1, color: ZenColors.line),
                  const SizedBox(height: 10),
                  _DailyWisdomStatusText(
                    service: service,
                    textTheme: textTheme,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const ZenInfoCard(
              key: Key('daily-wisdom-gate-card'),
              icon: Icons.menu_book_outlined,
              title: 'Content and P1.8 gate',
              message:
                  'Reminders use the accepted local English quote library and '
                  'the device-local calendar date for quote selection; the '
                  'Home reflection uses the profile timezone and can differ '
                  'when the profile timezone is UTC. '
                  'Each quote reminder includes attribution, source, license, '
                  'the required source-credit line, and the P1.8 gate note: '
                  'legal review, release credits, and Spanish localization '
                  'review are still open. No final legal or Spanish approval '
                  'is claimed, and reminder content is English-only for now. '
                  'If the local quote library is empty or unreadable, a '
                  'generic local reflection reminder is sent instead. Content '
                  'comes only from this device; nothing is fetched or sent '
                  'over a network.',
            ),
          ],
        );
      },
    );
  }
}

class _DailyWisdomStatusText extends StatelessWidget {
  const _DailyWisdomStatusText({
    required this.service,
    required this.textTheme,
  });

  final DailyWisdomNotificationService service;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final isError =
        service.status == DailyWisdomNotificationStatus.permissionDenied ||
        service.status == DailyWisdomNotificationStatus.error;
    final message = _message();
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        key: const Key('daily-wisdom-status'),
        style: textTheme.bodySmall?.copyWith(
          color: isError ? ZenColors.error : ZenColors.muted,
          height: 1.4,
        ),
      ),
    );
  }

  String _message() {
    if (!service.isLoaded) {
      return 'Checking reminder settings…';
    }
    if (service.busy ||
        service.status == DailyWisdomNotificationStatus.loading) {
      return 'Updating reminder schedule…';
    }
    if (service.status == DailyWisdomNotificationStatus.permissionDenied) {
      return service.errorMessage ??
          'Notifications are blocked in Android settings.';
    }
    if (service.status == DailyWisdomNotificationStatus.error) {
      return service.errorMessage ?? 'Daily reminders could not be updated.';
    }
    if (service.enabled) {
      if (service.status == DailyWisdomNotificationStatus.scheduled) {
        final next = service.nextDeliveryLocal;
        final nextLabel = next == null ? null : _formatLocalDate(next);
        final nextText = nextLabel == null
            ? ''
            : ' Next reminder: $nextLabel at 08:00 device local time.';
        return 'Reminders scheduled for the next ${service.scheduledCount} '
            'days.$nextText Android may deliver them a little later.';
      }
      return 'Reminder is on. Scheduling is pending.';
    }
    return 'Off. No reminder is scheduled.';
  }

  String _formatLocalDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
