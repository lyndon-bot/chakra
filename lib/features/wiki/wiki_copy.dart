/// Localized UI copy for the P2.12 exercise/muscle wiki surfaces.
///
/// Copy is authored project text with English and Spanish entries. Missing
/// locale entries fall back to English and mark the fallback; no medical
/// advice, diagnosis, treatment, prescription, or outcome promise is included.
library;

import '../../data/repositories/exercise_wiki_repository.dart';
import '../../data/repositories/localization_repository.dart';
import '../../data/repositories/localized_labels.dart';

/// Localized copy resolver for wiki sheets, badges, and hotlink surfaces.
final class WikiCopy {
  /// Creates copy for [locale].
  const WikiCopy(this.locale);

  /// Requested UI locale.
  final String locale;

  /// Resolves [key] with requested locale → English fallback.
  LocalizedValue resolve(String key) {
    final labels = _copy[key];
    if (labels == null) {
      return LocalizedValue(
        key: key,
        text: key,
        locale: locale,
        usedFallback: false,
      );
    }
    return LocalizedLabels.resolve(key: key, labels: labels, locale: locale) ??
        LocalizedValue(
          key: key,
          text: key,
          locale: locale,
          usedFallback: false,
        );
  }

  /// Resolved text for [key].
  String text(String key) => resolve(key).text;

  /// Localized exercise-class label (Design/P1.13 vocabulary).
  String bodyAreaLabel(String id) => text('wiki.body_area.$id');

  /// Localized grade code + label, for example `E4 · Insufficient`.
  String evidenceLabel(EvidenceGrade grade) =>
      text('wiki.evidence.${grade.name}');

  /// Localized claim-type label.
  String claimTypeLabel(WikiClaimType type) {
    final token = switch (type) {
      WikiClaimType.anatomyFunction => 'anatomy_function',
      WikiClaimType.muscleTarget => 'muscle_target',
      WikiClaimType.trainingEffect => 'training_effect',
      WikiClaimType.safetyConsideration => 'safety_consideration',
      _ => type.name,
    };
    return text('wiki.claim_type.$token');
  }

  /// Localized citation source-kind label.
  String sourceKindLabel(CitationSourceKind kind) {
    final token = switch (kind) {
      CitationSourceKind.institutionalEducation => 'institutional_education',
      CitationSourceKind.referenceWork => 'reference_work',
      CitationSourceKind.journal => 'journal',
    };
    return text('wiki.source_kind.$token');
  }

  /// Localized review-state label.
  String reviewStateLabel(String? state) {
    return switch (state) {
      'reviewed' => text('wiki.review_state.reviewed'),
      'approved' => text('wiki.review_state.approved'),
      null => text('wiki.review_state.unknown'),
      _ => state,
    };
  }

  /// Localized search result type label.
  String resultTypeLabel(WikiSearchResultType type) {
    final token = switch (type) {
      WikiSearchResultType.muscleGroup => 'muscle_group',
      WikiSearchResultType.muscleRegion => 'muscle_region',
      WikiSearchResultType.equipmentFamily => 'equipment_family',
      WikiSearchResultType.equipmentSubtype => 'equipment_subtype',
      WikiSearchResultType.exercise => 'exercise',
      WikiSearchResultType.term => 'term',
    };
    return text('wiki.result_type.$token');
  }

  /// Localized term-type label.
  String termTypeLabel(String termType) {
    final key = 'wiki.term_type.$termType';
    if (!_copy.containsKey(key)) return termType;
    return text(key);
  }

  /// Localized indirect-citation note.
  String indirectNote(String? localizedNote) =>
      (localizedNote != null && localizedNote.trim().isNotEmpty)
      ? localizedNote
      : text('wiki.claims.indirect_default');

  /// Localized citation count.
  String citationCount(int count) {
    if (count == 1) return text('wiki.citation_count.one');
    return text('wiki.citation_count.other').replaceAll('{count}', '$count');
  }

  /// Localized label for a contribution level (1.0/0.6/0.3).
  String contributionLabel(double value) {
    if (value >= 1.0) return text('wiki.contribution.target');
    if (value >= 0.6) return text('wiki.contribution.supporting');
    return text('wiki.contribution.light');
  }

  /// Localized "Matched alias" line.
  String matchedAlias(String alias) =>
      text('wiki.search.matched').replaceAll('{alias}', alias);
}

const _copy = <String, Map<String, String>>{
  'wiki.sheet.generic_title': {'en': 'Wiki', 'es': 'Wiki'},
  'wiki.sheet.exercise_title': {
    'en': 'Exercise wiki',
    'es': 'Wiki de ejercicio',
  },
  'wiki.sheet.muscle_group_title': {
    'en': 'Muscle group',
    'es': 'Grupo muscular',
  },
  'wiki.sheet.muscle_region_title': {
    'en': 'Muscle region',
    'es': 'Región muscular',
  },
  'wiki.sheet.term_title': {
    'en': 'Glossary term',
    'es': 'Término del glosario',
  },
  'wiki.sheet.glossary_title': {
    'en': 'Glossary & terms',
    'es': 'Glosario y términos',
  },
  'wiki.back': {'en': 'Back', 'es': 'Atrás'},
  'wiki.close': {'en': 'Close', 'es': 'Cerrar'},
  'wiki.loading': {
    'en': 'Loading local wiki content…',
    'es': 'Cargando contenido local de la wiki…',
  },
  'wiki.error': {
    'en': 'The local wiki content could not be read.',
    'es': 'No se pudo leer el contenido local de la wiki.',
  },
  'wiki.retry': {'en': 'Retry', 'es': 'Reintentar'},
  'wiki.not_found': {
    'en': 'This wiki entry is not available in the approved local content.',
    'es':
        'Esta entrada de la wiki no está disponible en el contenido local aprobado.',
  },
  'wiki.fallback_english': {
    'en': 'English fallback',
    'es': 'Inglés (respaldo)',
  },
  'wiki.no_summary': {
    'en': 'No approved summary is available.',
    'es': 'No hay un resumen aprobado disponible.',
  },
  'wiki.no_technique': {
    'en': 'No approved technique summary is available.',
    'es': 'No hay un resumen técnico aprobado disponible.',
  },
  'wiki.no_claims': {
    'en': 'No approved evidence claims are available.',
    'es': 'No hay afirmaciones de evidencia aprobadas disponibles.',
  },
  'wiki.no_citations': {
    'en': 'No direct citations are attached to this claim.',
    'es': 'No hay citas directas adjuntas a esta afirmación.',
  },
  'wiki.no_aliases': {
    'en': 'No approved aliases are listed for this locale.',
    'es': 'No hay alias aprobados para este idioma.',
  },
  'wiki.section.summary': {'en': 'Summary', 'es': 'Resumen'},
  'wiki.section.technique': {'en': 'Technique', 'es': 'Técnica'},
  'wiki.section.classification': {
    'en': 'Classification',
    'es': 'Clasificación',
  },
  'wiki.section.equipment': {
    'en': 'Equipment variants',
    'es': 'Variantes de equipo',
  },
  'wiki.section.body_areas': {'en': 'Body areas', 'es': 'Áreas corporales'},
  'wiki.section.muscle_mapping': {
    'en': 'Canonical muscle mapping',
    'es': 'Mapeo muscular canónico',
  },
  'wiki.section.target_groups': {
    'en': 'Targeted muscle groups',
    'es': 'Grupos musculares objetivo',
  },
  'wiki.section.supporting_groups': {
    'en': 'Supporting muscle groups',
    'es': 'Grupos musculares de apoyo',
  },
  'wiki.section.region_contributions': {
    'en': 'Region contributions',
    'es': 'Contribuciones por región',
  },
  'wiki.section.claims': {
    'en': 'Evidence claims',
    'es': 'Afirmaciones de evidencia',
  },
  'wiki.section.citations': {'en': 'Citations', 'es': 'Citas'},
  'wiki.section.indirect_citations': {
    'en': 'Indirect context citations',
    'es': 'Citas de contexto indirecto',
  },
  'wiki.section.attribution': {
    'en': 'Attribution & review',
    'es': 'Atribución y revisión',
  },
  'wiki.section.members': {'en': 'Member regions', 'es': 'Regiones miembros'},
  'wiki.section.groups': {'en': 'Groups', 'es': 'Grupos'},
  'wiki.section.aliases': {
    'en': 'Also known as',
    'es': 'También conocido como',
  },
  'wiki.section.related_terms': {
    'en': 'Related terms',
    'es': 'Términos relacionados',
  },
  'wiki.section.anatomy_claims': {
    'en': 'Anatomy & classification claims',
    'es': 'Afirmaciones de anatomía y clasificación',
  },
  'wiki.section.about': {'en': 'About the wiki', 'es': 'Acerca de la wiki'},
  'wiki.section.search': {
    'en': 'Search glossary & terms',
    'es': 'Buscar en el glosario y términos',
  },
  'wiki.section.results': {
    'en': 'Search results',
    'es': 'Resultados de búsqueda',
  },
  'wiki.label.training_category': {
    'en': 'Training category',
    'es': 'Categoría de entrenamiento',
  },
  'wiki.label.movement_pattern': {
    'en': 'Movement pattern',
    'es': 'Patrón de movimiento',
  },
  'wiki.label.joint_action': {'en': 'Joint action', 'es': 'Acción articular'},
  'wiki.label.primary_equipment': {
    'en': 'Primary equipment',
    'es': 'Equipo principal',
  },
  'wiki.label.equipment_primary': {'en': 'Primary', 'es': 'Principal'},
  'wiki.label.canonical_id': {'en': 'Canonical ID', 'es': 'ID canónico'},
  'wiki.label.source_name': {'en': 'Source name', 'es': 'Nombre de origen'},
  'wiki.label.source_record': {
    'en': 'Source record',
    'es': 'Registro de origen',
  },
  'wiki.label.review_state': {'en': 'Review state', 'es': 'Estado de revisión'},
  'wiki.label.last_reviewed': {'en': 'Last reviewed', 'es': 'Última revisión'},
  'wiki.label.locale': {'en': 'Locale', 'es': 'Idioma'},
  'wiki.label.claim_type': {'en': 'Claim type', 'es': 'Tipo de afirmación'},
  'wiki.label.last_verified': {
    'en': 'Last verified',
    'es': 'Última verificación',
  },
  'wiki.label.evidence_grade': {
    'en': 'Evidence grade',
    'es': 'Grado de evidencia',
  },
  'wiki.label.copy_citation_url': {
    'en': 'Copy citation URL',
    'es': 'Copiar URL de la cita',
  },
  'wiki.label.citation_url_copied': {
    'en': 'Citation URL copied.',
    'es': 'URL de la cita copiada.',
  },
  'wiki.label.url': {'en': 'URL', 'es': 'URL'},
  'wiki.label.doi_pmid': {'en': 'DOI/PMID', 'es': 'DOI/PMID'},
  'wiki.label.authors': {'en': 'Authors', 'es': 'Autores'},
  'wiki.label.year': {'en': 'Year', 'es': 'Año'},
  'wiki.label.venue': {'en': 'Venue', 'es': 'Publicación'},
  'wiki.label.takeaway': {'en': 'Takeaway', 'es': 'Idea clave'},
  'wiki.label.source_kind': {'en': 'Source kind', 'es': 'Tipo de fuente'},
  'wiki.label.reference_work_note': {
    'en': 'Reference work; not peer-reviewed evidence.',
    'es': 'Obra de referencia; no es evidencia revisada por pares.',
  },
  'wiki.label.region_target': {'en': 'Target (1.0)', 'es': 'Objetivo (1.0)'},
  'wiki.label.region_supporting': {
    'en': 'Supporting (0.6)',
    'es': 'Apoyo (0.6)',
  },
  'wiki.label.region_light': {
    'en': 'Light supporting (0.3)',
    'es': 'Apoyo ligero (0.3)',
  },
  'wiki.label.tissue_muscle': {'en': 'Muscle', 'es': 'Músculo'},
  'wiki.label.tissue_tendon': {'en': 'Tendon', 'es': 'Tendón'},
  'wiki.label.review_unknown': {'en': 'Unknown', 'es': 'Desconocido'},
  'wiki.label.caveat': {'en': 'Caveat', 'es': 'Salvedad'},
  'wiki.label.anatomical_name': {
    'en': 'Anatomical name',
    'es': 'Nombre anatómico',
  },
  'wiki.label.common_names': {'en': 'Common names', 'es': 'Nombres comunes'},
  'wiki.no_members': {
    'en': 'No member regions are listed.',
    'es': 'No hay regiones miembros listadas.',
  },
  'wiki.review_state.reviewed': {'en': 'Reviewed', 'es': 'Revisado'},
  'wiki.review_state.approved': {'en': 'Approved', 'es': 'Aprobado'},
  'wiki.review_state.unknown': {'en': 'Unknown', 'es': 'Desconocido'},
  'wiki.claim_type.definition': {'en': 'Definition', 'es': 'Definición'},
  'wiki.claim_type.anatomy_function': {
    'en': 'Anatomy & function',
    'es': 'Anatomía y función',
  },
  'wiki.claim_type.classification': {
    'en': 'Classification',
    'es': 'Clasificación',
  },
  'wiki.claim_type.muscle_target': {
    'en': 'Muscle target',
    'es': 'Objetivo muscular',
  },
  'wiki.claim_type.technique': {'en': 'Technique', 'es': 'Técnica'},
  'wiki.claim_type.equipment': {'en': 'Equipment', 'es': 'Equipo'},
  'wiki.claim_type.training_effect': {
    'en': 'Training effect',
    'es': 'Efecto del entrenamiento',
  },
  'wiki.claim_type.safety_consideration': {
    'en': 'Safety consideration',
    'es': 'Consideración de seguridad',
  },
  'wiki.evidence.e1': {'en': 'E1 · Strong', 'es': 'E1 · Fuerte'},
  'wiki.evidence.e2': {'en': 'E2 · Moderate', 'es': 'E2 · Moderada'},
  'wiki.evidence.e3': {'en': 'E3 · Limited', 'es': 'E3 · Limitada'},
  'wiki.evidence.e4': {'en': 'E4 · Insufficient', 'es': 'E4 · Insuficiente'},
  'wiki.source_kind.journal': {
    'en': 'Journal article',
    'es': 'Artículo de revista',
  },
  'wiki.source_kind.institutional_education': {
    'en': 'Institutional education',
    'es': 'Educación institucional',
  },
  'wiki.source_kind.reference_work': {
    'en': 'Reference work',
    'es': 'Obra de referencia',
  },
  'wiki.result_type.exercise': {'en': 'Exercise', 'es': 'Ejercicio'},
  'wiki.result_type.muscle_group': {
    'en': 'Muscle group',
    'es': 'Grupo muscular',
  },
  'wiki.result_type.muscle_region': {
    'en': 'Muscle region',
    'es': 'Región muscular',
  },
  'wiki.result_type.equipment_family': {
    'en': 'Equipment family',
    'es': 'Familia de equipo',
  },
  'wiki.result_type.equipment_subtype': {
    'en': 'Equipment subtype',
    'es': 'Subtipo de equipo',
  },
  'wiki.result_type.term': {
    'en': 'Glossary term',
    'es': 'Término del glosario',
  },
  'wiki.term_type.workout_structure': {
    'en': 'Workout structure',
    'es': 'Estructura de entrenamiento',
  },
  'wiki.term_type.workout_variable': {
    'en': 'Workout variable',
    'es': 'Variable de entrenamiento',
  },
  'wiki.term_type.classification_concept': {
    'en': 'Classification concept',
    'es': 'Concepto de clasificación',
  },
  'wiki.term_type.exercise_class': {
    'en': 'Exercise class',
    'es': 'Clase de ejercicio',
  },
  'wiki.term_type.training_category': {
    'en': 'Training category',
    'es': 'Categoría de entrenamiento',
  },
  'wiki.term_type.movement_pattern': {
    'en': 'Movement pattern',
    'es': 'Patrón de movimiento',
  },
  'wiki.term_type.equipment_family': {
    'en': 'Equipment family',
    'es': 'Familia de equipo',
  },
  'wiki.term_type.equipment_subtype': {
    'en': 'Equipment subtype',
    'es': 'Subtipo de equipo',
  },
  'wiki.search.hint': {
    'en': 'Search terms, equipment, and muscles',
    'es': 'Buscar términos, equipo y músculos',
  },
  'wiki.search.empty': {
    'en': 'No approved wiki entries match this search.',
    'es': 'Ninguna entrada aprobada de la wiki coincide con esta búsqueda.',
  },
  'wiki.search.error': {
    'en': 'Search could not be completed locally.',
    'es': 'No se pudo completar la búsqueda local.',
  },
  'wiki.search.matched': {
    'en': 'Matched: {alias}',
    'es': 'Coincidencia: {alias}',
  },
  'wiki.glossary.open': {'en': 'Glossary', 'es': 'Glosario'},
  'wiki.library.intro': {
    'en':
        'Approved exercise entries show claim-level evidence. Tap a curated '
        'term such as superset, circuit, RPE, or range of motion to open its '
        'local definition.',
    'es':
        'Las entradas aprobadas de ejercicios muestran evidencia por '
        'afirmación. Toca un término seleccionado como superserie, circuito, '
        'RPE o rango de movimiento para abrir su definición local.',
  },
  'wiki.library.open_entry': {
    'en': 'Open wiki entry',
    'es': 'Abrir entrada de la wiki',
  },
  'wiki.library.open_entry_tooltip': {
    'en': 'Open wiki entry',
    'es': 'Abrir entrada de la wiki',
  },
  'wiki.auth.open_entry': {
    'en': 'Open complete wiki entry',
    'es': 'Abrir entrada completa de la wiki',
  },
  'wiki.claims.indirect_default': {
    'en':
        'General anatomy context only; these indirect citations do not test '
        'this exercise or its specific recruitment.',
    'es':
        'Contexto anatómico general; estas citas indirectas no evalúan este '
        'ejercicio ni su reclutamiento específico.',
  },
  'wiki.citation_count.one': {'en': '1 citation', 'es': '1 cita'},
  'wiki.citation_count.other': {
    'en': '{count} citations',
    'es': '{count} citas',
  },
  'wiki.contribution.target': {'en': 'Target', 'es': 'Objetivo'},
  'wiki.contribution.supporting': {'en': 'Supporting', 'es': 'Apoyo'},
  'wiki.contribution.light': {'en': 'Light supporting', 'es': 'Apoyo ligero'},
  'wiki.attribution.body': {
    'en':
        'Reference data: founden-bot/muscle-map 1.2.2 (MIT code/name/group '
        'data; artwork excluded) and yuhonas/free-exercise-db a304abf2 '
        '(Unlicense exercise data; images excluded). Citations are listed with '
        'each claim and remain in their source language. Educational reference '
        'only; not medical advice, diagnosis, treatment, or exercise '
        'prescription.',
    'es':
        'Datos de referencia: founden-bot/muscle-map 1.2.2 (datos de '
        'código/nombres/grupos MIT; obra gráfica excluida) y '
        'yuhonas/free-exercise-db a304abf2 (datos de ejercicios Unlicense; '
        'imágenes excluidas). Las citas se listan con cada afirmación y '
        'permanecen en su idioma original. Referencia educativa; no es consejo '
        'médico, diagnóstico, tratamiento ni prescripción de ejercicio.',
  },
  'wiki.review_disclosure': {
    'en':
        'P1.12 content is accepted, but line-by-line content, Design '
        'readability, and native-Spanish review remain open quality caveats; '
        'Spanish prose is machine-assisted. No production tables are seeded.',
    'es':
        'El contenido de P1.12 está aceptado, pero la revisión línea por línea '
        'del contenido, la legibilidad de diseño y el español nativo siguen '
        'abiertas como salvedades de calidad; la prosa en español es asistida '
        'por máquina. No se siembran tablas de producción.',
  },
  'wiki.body_area.upper_body': {'en': 'Upper body', 'es': 'Tren superior'},
  'wiki.body_area.lower_body': {'en': 'Lower body', 'es': 'Tren inferior'},
  'wiki.body_area.core': {'en': 'Core', 'es': 'Core'},
  'wiki.body_area.full_body': {'en': 'Full body', 'es': 'Cuerpo completo'},
};
