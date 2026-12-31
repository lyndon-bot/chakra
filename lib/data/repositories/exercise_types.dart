/// Canonical exercise classification vocabulary from P1.11 §6.
library;

/// Exercise class. A property of the exercise; unrelated to block structure.
enum ExerciseClass { compound, isolation, cardio, mobility, balance }

/// Source training category preserved alongside the exercise class.
enum TrainingCategory {
  strength,
  stretching,
  plyometrics,
  cardio,
  powerlifting,
  strongman,
  olympicWeightlifting,
}

/// Canonical movement-pattern vocabulary.
enum MovementPattern {
  squat,
  lunge,
  hinge,
  horizontalPush,
  verticalPush,
  horizontalPull,
  verticalPull,
  carry,
  rotation,
  antiRotation,
  antiExtension,
  antiLateralFlexion,
  locomotion,
  jump,
  throw_,
  stretch,
  balance,
  jointAction,
  other,
}

/// Canonical joint-action vocabulary; required when [MovementPattern.jointAction].
enum JointAction {
  shoulderFlexion,
  shoulderExtension,
  shoulderAbduction,
  shoulderAdduction,
  shoulderHorizontalAbduction,
  shoulderHorizontalAdduction,
  shoulderExternalRotation,
  shoulderInternalRotation,
  scapularElevation,
  scapularDepression,
  scapularProtraction,
  scapularRetraction,
  elbowFlexion,
  elbowExtension,
  forearmPronation,
  forearmSupination,
  wristFlexion,
  wristExtension,
  grip,
  neckFlexion,
  neckExtension,
  neckRotation,
  neckLateralFlexion,
  trunkFlexion,
  trunkExtension,
  trunkLateralFlexion,
  trunkRotation,
  hipFlexion,
  hipExtension,
  hipAbduction,
  hipAdduction,
  hipExternalRotation,
  hipInternalRotation,
  kneeFlexion,
  kneeExtension,
  ankleDorsiflexion,
  anklePlantarflexion,
  ankleInversion,
  ankleEversion,
  toeFlexion,
  toeExtension,
  other,
}

/// Muscle or tendon tissue type for the 63 canonical regions.
enum MuscleTissueType { muscle, tendon }
