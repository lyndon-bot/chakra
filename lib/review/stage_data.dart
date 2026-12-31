import 'package:flutter/foundation.dart';

@immutable
class AvatarStage {
  const AvatarStage({
    required this.number,
    required this.name,
    required this.tagline,
    required this.description,
    required this.cues,
  });

  final int number;
  final String name;
  final String tagline;
  final String description;
  final List<String> cues;

  String get asset => 'assets/avatars/stage_$number.svg';
}

const avatarStages = <AvatarStage>[
  AvatarStage(
    number: 1,
    name: 'Still Seed',
    tagline: 'Rest before the first breath',
    description:
        'A season of rest. The seed knows what it will become, but nothing is asked of it yet.',
    cues: ['Eyes closed', 'No halo', 'A single seedling', 'Soft seat and curled tail'],
  ),
  AvatarStage(
    number: 2,
    name: 'First Breath',
    tagline: 'The first ring appears',
    description:
        'Something answers. A crescent finds the garden, one halo ring appears, and the first flower opens its eye.',
    cues: ['Half-open eyes', 'One halo ring', 'Crescent moon', 'First blossom'],
  ),
  AvatarStage(
    number: 3,
    name: 'Rooted Balance',
    tagline: 'Rooted and open-eyed',
    description:
        'The pose finds its root. A leafy arch fills the background, the mandala turns, and the gaze meets the morning.',
    cues: ['Open eyes', 'Leaf canopy', 'Turning mandala', 'Grounded lotus'],
  ),
  AvatarStage(
    number: 4,
    name: 'Clear Radiance',
    tagline: 'The garden flowers',
    description:
        'Care becomes visible. The sun warms the card, blossoms cluster along the branches, and the coat holds the light.',
    cues: ['Bright eyes', 'Sun disc', 'Flowering branches', 'Luminous coat'],
  ),
  AvatarStage(
    number: 5,
    name: 'Zen Bloom',
    tagline: 'A full-bloom mandala',
    description:
        'Balance becomes atmosphere. A full mandala blooms behind the seated figure while the garden holds its breath among the stars.',
    cues: ['Serene gold eyes', 'Full mandala', 'Starfield', 'Full-bloom lotus'],
  ),
];
