import 'package:flutter/material.dart';

import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../theme/zen_sound_scope.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';

/// Initial values for the shared profile/onboarding form.
final class ProfileFormValues {
  /// Creates form values.
  const ProfileFormValues({
    required this.name,
    required this.weightUnit,
    required this.heightCm,
    required this.sleepTargetMin,
    required this.sleepTargetMax,
    required this.waterTargetCups,
    required this.cupMl,
    required this.timeZone,
    required this.usageEventsOptIn,
  });

  /// Values for a brand-new local profile (usage context off by default).
  static const ProfileFormValues onboardingDefaults = ProfileFormValues(
    name: '',
    weightUnit: WeightUnit.kg,
    heightCm: null,
    sleepTargetMin: null,
    sleepTargetMax: null,
    waterTargetCups: null,
    cupMl: 240,
    timeZone: 'local',
    usageEventsOptIn: false,
  );

  /// Reads editable values from an existing profile.
  factory ProfileFormValues.fromProfile(UserProfile profile) {
    return ProfileFormValues(
      name: profile.name,
      weightUnit: profile.weightUnit,
      heightCm: profile.heightCm,
      sleepTargetMin: profile.sleepTargetMin,
      sleepTargetMax: profile.sleepTargetMax,
      waterTargetCups: profile.waterTargetCups,
      cupMl: profile.cupMl,
      timeZone: profile.timeZone,
      usageEventsOptIn: profile.usageEventsOptIn,
    );
  }

  /// Display name.
  final String name;

  /// Body-weight unit.
  final WeightUnit weightUnit;

  /// Optional height in centimetres.
  final int? heightCm;

  /// Optional sleep target minimum in minutes.
  final int? sleepTargetMin;

  /// Optional sleep target maximum in minutes.
  final int? sleepTargetMax;

  /// Optional daily water target in cups.
  final int? waterTargetCups;

  /// Millilitres in one cup.
  final int cupMl;

  /// `'local'` or `'UTC'`.
  final String timeZone;

  /// Local screen-view context consent.
  final bool usageEventsOptIn;
}

/// Shared editable profile/settings fields used by onboarding and settings.
///
/// Display name is required by the forms even though the P1.5 repository
/// contract allows the schema default; sleep target bounds are both-or-neither
/// in the forms while the repository only enforces ordering when both exist.
class ProfileFields extends StatefulWidget {
  /// Creates the fields with [initial] values.
  const ProfileFields({super.key, required this.initial});

  /// Initial field values.
  final ProfileFormValues initial;

  @override
  State<ProfileFields> createState() => ProfileFieldsState();
}

/// State and validated value access for [ProfileFields].
class ProfileFieldsState extends State<ProfileFields> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _heightController;
  late final TextEditingController _sleepMinController;
  late final TextEditingController _sleepMaxController;
  late final TextEditingController _waterTargetController;
  late final TextEditingController _cupMlController;
  late WeightUnit _weightUnit;
  late String _timeZone;
  late bool _usageEventsOptIn;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial.name);
    _heightController = TextEditingController(
      text: initial.heightCm?.toString() ?? '',
    );
    _sleepMinController = TextEditingController(
      text: _hoursText(initial.sleepTargetMin),
    );
    _sleepMaxController = TextEditingController(
      text: _hoursText(initial.sleepTargetMax),
    );
    _waterTargetController = TextEditingController(
      text: initial.waterTargetCups?.toString() ?? '',
    );
    _cupMlController = TextEditingController(text: initial.cupMl.toString());
    _weightUnit = initial.weightUnit;
    _timeZone = initial.timeZone;
    _usageEventsOptIn = initial.usageEventsOptIn;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _sleepMinController.dispose();
    _sleepMaxController.dispose();
    _waterTargetController.dispose();
    _cupMlController.dispose();
    super.dispose();
  }

  /// Validates all fields and surfaces inline errors.
  bool validate() {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) ZenSoundScope.play(context, ZenSoundEvent.errorSoft);
    return valid;
  }

  /// Whether the user chose local screen-view context.
  bool get usageEventsOptIn => _usageEventsOptIn;

  /// Builds the validated profile settings. Call only after [validate].
  ProfileSettings get settings {
    return ProfileSettings(
      name: _nameController.text.trim(),
      weightUnit: _weightUnit,
      heightCm: _optionalInt(_heightController.text),
      sleepTargetMin: _optionalMinutes(_sleepMinController.text),
      sleepTargetMax: _optionalMinutes(_sleepMaxController.text),
      waterTargetCups: _optionalInt(_waterTargetController.text),
      cupMl: int.parse(_cupMlController.text.trim()),
      timeZone: _timeZone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ZenSectionTitle('About you'),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('profile-name'),
            controller: _nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Display name',
              helperText: 'Only stored on this device.',
            ),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) {
                return 'Enter a display name.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Weight unit',
            style: textTheme.labelLarge?.copyWith(color: ZenColors.ink),
          ),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: 'Weight unit',
            child: SegmentedButton<WeightUnit>(
              key: const Key('profile-weight-unit'),
              segments: const [
                ButtonSegment(
                  value: WeightUnit.kg,
                  label: Text('kg'),
                  tooltip: 'Kilograms',
                ),
                ButtonSegment(
                  value: WeightUnit.lb,
                  label: Text('lb'),
                  tooltip: 'Pounds',
                ),
              ],
              selected: {_weightUnit},
              onSelectionChanged: (selection) {
                setState(() => _weightUnit = selection.first);
              },
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('profile-height'),
            controller: _heightController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Height (optional)',
              suffixText: 'cm',
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return null;
              final height = int.tryParse(text);
              if (height == null) return 'Enter a whole number in cm.';
              if (height <= 0) return 'Enter a height above 0 cm.';
              return null;
            },
          ),
          const Divider(height: 40, color: ZenColors.line),
          const ZenSectionTitle('Daily rhythm'),
          const SizedBox(height: 16),
          Text(
            'Sleep target range (optional)',
            style: textTheme.labelLarge?.copyWith(color: ZenColors.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'Leave both blank if you do not have a target.',
            style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('profile-sleep-min'),
                  controller: _sleepMinController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'From',
                    suffixText: 'hours',
                  ),
                  validator: _validateSleepMin,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  key: const Key('profile-sleep-max'),
                  controller: _sleepMaxController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'To',
                    suffixText: 'hours',
                  ),
                  validator: _validateSleepMax,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('profile-water-target'),
            controller: _waterTargetController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Daily water target (optional)',
              suffixText: 'cups',
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return null;
              final cups = int.tryParse(text);
              if (cups == null) return 'Enter whole cups.';
              if (cups < 0) return 'Enter 0 or more cups.';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('profile-cup-ml'),
            controller: _cupMlController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Cup volume',
              suffixText: 'ml',
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return 'Enter the volume of one cup.';
              final ml = int.tryParse(text);
              if (ml == null) return 'Enter a whole number in ml.';
              if (ml <= 0) return 'Cup volume must be above 0 ml.';
              return null;
            },
          ),
          const Divider(height: 40, color: ZenColors.line),
          const ZenSectionTitle('Local context'),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: const Key('profile-timezone'),
            initialValue: _timeZone,
            decoration: const InputDecoration(
              labelText: 'Time zone',
              helperText:
                  'Local dates follow this setting. UTC stays fixed; the '
                  'device time zone follows this device.',
              helperMaxLines: 3,
            ),
            items: [
              for (final timeZone in _timeZoneOptions())
                DropdownMenuItem(
                  value: timeZone,
                  child: Text(_timeZoneLabel(timeZone)),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _timeZone = value);
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('profile-usage-opt-in'),
            value: _usageEventsOptIn,
            onChanged: (value) => setState(() => _usageEventsOptIn = value),
            contentPadding: EdgeInsets.zero,
            title: const Text('Save local screen-view context'),
            subtitle: const Text(
              'Optional. Stores which screens you open and when, only on this '
              'device. Off by default; turning it off deletes these records. '
              'No notes or health entries are included.',
            ),
          ),
        ],
      ),
    );
  }

  List<String> _timeZoneOptions() {
    final options = <String>['local', 'UTC'];
    if (!options.contains(_timeZone)) options.add(_timeZone);
    return options;
  }

  String _timeZoneLabel(String timeZone) {
    switch (timeZone) {
      case 'local':
        return 'Device time zone';
      case 'UTC':
        return 'UTC (fixed)';
      default:
        return timeZone;
    }
  }

  String? _validateSleepMin(String? value) {
    final text = (value ?? '').trim();
    final other = _sleepMaxController.text.trim();
    if (text.isEmpty) {
      if (other.isNotEmpty) return 'Add a minimum, or clear the maximum.';
      return null;
    }
    if (other.isEmpty) return 'Add a maximum, or clear the minimum.';
    final hours = double.tryParse(text);
    if (hours == null) return 'Enter hours, like 7 or 7.5.';
    if (hours < 0 || hours > 24) return 'Enter hours between 0 and 24.';
    return null;
  }

  String? _validateSleepMax(String? value) {
    final text = (value ?? '').trim();
    final other = _sleepMinController.text.trim();
    if (text.isEmpty) {
      if (other.isNotEmpty) return 'Add a maximum, or clear the minimum.';
      return null;
    }
    if (other.isEmpty) return 'Add a minimum, or clear the maximum.';
    final hours = double.tryParse(text);
    if (hours == null) return 'Enter hours, like 7 or 7.5.';
    if (hours < 0 || hours > 24) return 'Enter hours between 0 and 24.';
    final minimum = double.tryParse(other);
    if (minimum != null && hours < minimum) {
      return 'Maximum must be at least the minimum.';
    }
    return null;
  }

  String _hoursText(int? minutes) {
    if (minutes == null) return '';
    final hours = minutes / 60;
    if (hours == hours.roundToDouble()) return hours.round().toString();
    return hours
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  int? _optionalInt(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    return int.parse(text);
  }

  int? _optionalMinutes(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    return (double.parse(text) * 60).round();
  }
}
