import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../theme/zen_tokens.dart';
import '../visuals/visual_pass_assets.dart';
import '../../theme/zen_widgets.dart';

/// Content notices bundled with the app and shown through the license page.
const contentNoticeAssets = <String, String>{
  'docs/licenses/REPDB.md': 'Zen Monkey — RepDB notice and free-tier license',
  'docs/licenses/FREE_EXERCISE_DB.md':
      'Zen Monkey — free-exercise-db Unlicense notice',
  'docs/licenses/MUSCLE_MAP.md': 'Zen Monkey — muscle-map MIT notice',
  'docs/licenses/FLUTTER_BODY_ATLAS.md':
      'Zen Monkey — flutter_body_atlas attribution and changes',
  'docs/licenses/MUSCLE_WIKI_CITATIONS.md':
      'Zen Monkey — muscle-wiki citation attribution',
  'docs/licenses/QUOTE_SOURCES.md':
      'Zen Monkey — quote-library source attribution',
  'docs/ATTRIBUTIONS.md': 'Zen Monkey — consolidated attribution ledger',
};

Future<void>? _contentNoticesRegistration;

Future<void> registerContentNotices() {
  return _contentNoticesRegistration ??= _register();
}

Future<void> _register() async {
  LicenseRegistry.addLicense(() async* {
    for (final entry in contentNoticeAssets.entries) {
      final text = await rootBundle.loadString(entry.key);
      yield LicenseEntryWithLineBreaks([entry.value], text);
    }
  });
}

/// Visible third-party credits and the route to full license notices.
class CreditsPage extends StatefulWidget {
  /// Creates the credits page.
  const CreditsPage({super.key});

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  String _locale = 'en';

  Future<void> _openLicenses() async {
    await registerContentNotices();
    if (!mounted) return;
    showLicensePage(
      context: context,
      applicationName: 'Zen Monkey',
      applicationLegalese:
          'Local-first wellness journaling. Not medical advice. '
          'Third-party attributions and licenses are listed here.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _creditsCopy[_locale]!;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      key: const Key('credits-page'),
      appBar: AppBar(title: Text(data.appBarTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 32 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ZenPageHeading(title: data.heading, subtitle: data.intro),
              const SizedBox(height: 16),
              Center(
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<String>(
                      value: 'en',
                      label: Text('English', key: Key('credits-locale-en')),
                    ),
                    ButtonSegment<String>(
                      value: 'es',
                      label: Text('Español', key: Key('credits-locale-es')),
                    ),
                  ],
                  selected: {_locale},
                  onSelectionChanged: (selection) {
                    setState(() => _locale = selection.first);
                  },
                ),
              ),
              const SizedBox(height: 24),
              for (final section in data.sections) ...[
                ZenSectionTitle(section.title),
                const SizedBox(height: 10),
                for (final entry in section.entries) ...[
                  _CreditCard(entry: entry, licenseLabel: data.licenseLabel),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 14),
              ],
              if (kUse3dVisualPasses) ...[
                ZenSectionTitle(
                  _locale == 'es'
                      ? 'Propuesta de revisión 3D (F-036)'
                      : 'Staged 3D review proposal (F-036)',
                ),
                const SizedBox(height: 10),
                _CreditCard(
                  entry: _locale == 'es'
                      ? const _CreditEntry(
                          title: 'Pases visuales 3D preparados',
                          holder: 'Arte del proyecto Zen Monkey',
                          license:
                              'Propuesta de revisión generada por el proyecto',
                          detail:
                              'Los pases 3D del avatar, el atlas corporal y las ilustraciones de técnica son renders sintéticos generados por el proyecto. No sustituyen todavía los activos aceptados: los SVG/fotos originales siguen incluidos y sus entradas de atribución se conservan arriba. Requiere aprobación del Approver y Diseño antes de reemplazar los activos aceptados.',
                        )
                      : const _CreditEntry(
                          title: 'Staged 3D visual passes',
                          holder: 'Zen Monkey project artwork',
                          license: 'Project-generated review proposal',
                          detail:
                              'The avatar, body-atlas, and exercise technique passes are synthetic renders generated by the project. They do not yet replace the accepted assets: the original SVG/photo files remain packaged and their attribution entries remain above. Approver and Design sign-off is required before replacing accepted assets.',
                        ),
                  licenseLabel: data.licenseLabel,
                ),
                const SizedBox(height: 14),
              ],
              const SizedBox(height: 4),
              FilledButton.icon(
                key: const Key('credits-open-licenses'),
                onPressed: _openLicenses,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: const Icon(Icons.library_books_outlined),
                label: Text(data.licensesButton),
              ),
              const SizedBox(height: 10),
              Text(
                data.licensesNote,
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ZenCard(
                color: ZenColors.surfaceWarm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.legalTitle,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.legalNote,
                      style: textTheme.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                data.pendingTranslationNote,
                key: const Key('credits-translation-note'),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreditCard extends StatelessWidget {
  const _CreditCard({required this.entry, required this.licenseLabel});

  final _CreditEntry entry;
  final String licenseLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ZenCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.title,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (entry.holder.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              entry.holder,
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '$licenseLabel: ${entry.license}',
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.brandDeep,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entry.detail,
            style: textTheme.bodySmall?.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _CreditEntry {
  const _CreditEntry({
    required this.title,
    required this.holder,
    required this.license,
    required this.detail,
  });

  final String title;
  final String holder;
  final String license;
  final String detail;
}

class _CreditSection {
  const _CreditSection({required this.title, required this.entries});

  final String title;
  final List<_CreditEntry> entries;
}

class _CreditsCopy {
  const _CreditsCopy({
    required this.appBarTitle,
    required this.heading,
    required this.intro,
    required this.licenseLabel,
    required this.sections,
    required this.licensesButton,
    required this.licensesNote,
    required this.legalTitle,
    required this.legalNote,
    required this.pendingTranslationNote,
  });

  final String appBarTitle;
  final String heading;
  final String intro;
  final String licenseLabel;
  final List<_CreditSection> sections;
  final String licensesButton;
  final String licensesNote;
  final String legalTitle;
  final String legalNote;
  final String pendingTranslationNote;
}

const _creditsCopy = <String, _CreditsCopy>{
  'en': _CreditsCopy(
    appBarTitle: 'Sources & licenses',
    heading: 'Built on others’ work',
    intro:
        'Zen Monkey is a local-first wellness journal built on the work of many '
        'people. These are the sources and terms that shape the app. Nothing on '
        'this page needs a network connection.',
    licenseLabel: 'License',
    sections: [
      _CreditSection(
        title: 'Movement & anatomy data',
        entries: [
          _CreditEntry(
            title: 'Exercise illustrations and base movement names',
            holder: 'RepDB — repdb.co',
            license: 'RepDB Free Tier License v1.0',
            detail:
                'Exercise data by RepDB (repdb.co). Flat exercise illustrations '
                'and base-movement names from dataset commit f0347a2. Paid-tier '
                'preview animations, premium samples, and dataset redistribution '
                'are not used.',
          ),
          _CreditEntry(
            title: 'Muscle names, groups, aliases, and mappings',
            holder: 'Humanome / founden-bot muscle-map',
            license: 'MIT (code, names, and group data); artwork not used',
            detail:
                '63 region names, 24 group memberships, source aliases, and 897 '
                'exercise muscle mappings (tag 1.2.2). Humanome/Z-Anatomy/'
                'BodyParts3D body artwork and the CC BY-SA 4.0 artwork are not '
                'used.',
          ),
          _CreditEntry(
            title: 'Exercise names, categories, and technique steps',
            holder: 'yuhonas/free-exercise-db',
            license: 'The Unlicense (public domain)',
            detail:
                'Exercise IDs, names, categories, equipment labels, and English '
                'technique steps (commit a304abf). Exercise image files are not '
                'used.',
          ),
          _CreditEntry(
            title: 'Body map and muscle highlight artwork',
            holder: 'Ryan Graves — flutter_body_atlas 0.2.3',
            license: 'CC BY 4.0 artwork; package code BSD 3-Clause',
            detail:
                'Approved body-map bases, group thumbnails, and highlight layers '
                'were recolored from the package SVGs with no geometry edits. '
                'Three groups are marked Atlas pending. The proposed 63-region '
                'visual-ID map remains design-review pending.',
          ),
          _CreditEntry(
            title: 'Fivefold Garden monkey stages',
            holder: 'Zen Monkey project artwork',
            license: 'Original project artwork',
            detail:
                'The five local monkey stages are project-created illustrations; '
                'they are not derived from third-party anatomy artwork.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Knowledge & quotes',
        entries: [
          _CreditEntry(
            title: 'Muscle and exercise wiki',
            holder: 'Approved local dataset',
            license:
                'OpenStax CC BY 4.0; journal/StatPearls metadata keeps source terms',
            detail:
                '63 regions, 24 groups, 2,985 approved claims, 106 citations, '
                '4,115 direct links, and 120 terms. Only bibliographic metadata '
                'and original paraphrased takeaways are included; no article or '
                'textbook text, figures, or tables are copied.',
          ),
          _CreditEntry(
            title: 'Quote library',
            holder:
                'SuttaCentral, Chinese Wikisource, Perseus Digital Library, The '
                'Latin Library',
            license:
                'Pali root/PD; bilara-data CC0 1.0; Wikisource CC BY-SA 4.0; '
                'Perseus CC BY-SA 3.0 US / 4.0; Latin PD',
            detail:
                '62 quotes with original English and Spanish renderings. No '
                'modern translations, CBETA content, or Perseus translations or '
                'annotations are included. Source pins and evidence links are in '
                'the quote cards and project documentation.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Videos & device features',
        entries: [
          _CreditEntry(
            title: 'Exercise tutorial links',
            holder: 'YouTube creators and channels',
            license: 'Link metadata only; YouTube/creator terms apply',
            detail:
                '14 verified direct tutorial links plus a YouTube search '
                'fallback. Only link metadata, titles, and channel names are '
                'shown; video files, thumbnails, transcripts, and in-app '
                'playback are not bundled.',
          ),
          _CreditEntry(
            title: 'Workout share images',
            holder: 'Android share sheet and WhatsApp (when installed)',
            license: 'System share sheet; no upload or link-preview service',
            detail:
                'Workout cards are rendered locally as PNG images with a '
                'caption and handed to the share chooser. Notes, profile name, '
                'and raw logs are excluded. The app itself uploads nothing; '
                'WhatsApp or another chosen app handles delivery.',
          ),
          _CreditEntry(
            title: 'Local-only profile, journal, and shared workout',
            holder: 'Zen Monkey',
            license: 'No account, cloud relay, or analytics network',
            detail:
                'Owner imports and personal logs stay on this device. The '
                'Bluetooth shared-workout room exchanges only monkey stage, '
                'workout kind, completed/total sets, duration, and short cheers '
                'over local RFCOMM; raw logs and notes are never sent.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Software & release terms',
        entries: [
          _CreditEntry(
            title: 'Open-source packages',
            holder: 'Flutter and package authors',
            license: 'Package licenses are listed in the license page',
            detail:
                'Flutter, Drift, Riverpod, url_launcher, share_plus, shared_preferences, '
                'flutter_classic_bluetooth, and other packages retain their '
                'respective licenses. Their notices are provided through the '
                'license page and require no network connection.',
          ),
          _CreditEntry(
            title: 'Project code and original content',
            holder: 'Zen Monkey project',
            license: 'Repository code/original-content license',
            detail:
                'The repository license covers Zen Monkey code and original '
                'content; it does not replace third-party attribution or license '
                'terms. Third-party notices remain in effect.',
          ),
        ],
      ),
    ],
    licensesButton: 'Open notices & software licenses',
    licensesNote:
        'The license page shows package licenses plus the bundled source notices '
        'for RepDB, muscle-map, free-exercise-db, flutter_body_atlas, the wiki '
        'citations, and the quote library.',
    legalTitle: 'Not medical advice',
    legalNote:
        'Zen Monkey is a wellness journal, not medical advice. Stop and seek '
        'qualified help if you feel unwell or are unsure about an exercise.',
    pendingTranslationNote:
        'Spanish chrome on this screen is project translation pending native-'
        'Spanish review. Legal review of the release notices remains open.',
  ),
  'es': _CreditsCopy(
    appBarTitle: 'Fuentes y licencias',
    heading: 'Construido sobre el trabajo de otras personas',
    intro:
        'Zen Monkey es un diario de bienestar local, construido con el trabajo de '
        'muchas personas. Estas son las fuentes y los términos que dan forma a la '
        'aplicación. Nada en esta página necesita conexión de red.',
    licenseLabel: 'Licencia',
    sections: [
      _CreditSection(
        title: 'Datos de movimiento y anatomía',
        entries: [
          _CreditEntry(
            title: 'Ilustraciones de ejercicios y nombres de movimientos base',
            holder: 'RepDB — repdb.co',
            license: 'RepDB Free Tier License v1.0',
            detail:
                'Exercise data by RepDB (repdb.co). Ilustraciones planas de '
                'ejercicios y nombres de movimientos base del dataset commit '
                'f0347a2. No se usan animaciones de vista previa de pago, '
                'muestras premium ni redistribución del dataset.',
          ),
          _CreditEntry(
            title: 'Nombres, grupos, alias y mapas musculares',
            holder: 'Humanome / founden-bot muscle-map',
            license:
                'MIT (código, nombres y datos de grupos); ilustraciones no usadas',
            detail:
                '63 nombres de regiones, 24 grupos, alias de origen y 897 mapas '
                'de músculos de ejercicios (tag 1.2.2). No se usan ilustraciones '
                'corporales de Humanome/Z-Anatomy/BodyParts3D ni el arte con '
                'licencia CC BY-SA 4.0.',
          ),
          _CreditEntry(
            title: 'Nombres, categorías y pasos técnicos de ejercicios',
            holder: 'yuhonas/free-exercise-db',
            license: 'The Unlicense (dominio público)',
            detail:
                'IDs, nombres, categorías, etiquetas de equipamiento y pasos '
                'técnicos en inglés (commit a304abf). No se usan archivos de '
                'imagen de ejercicios.',
          ),
          _CreditEntry(
            title: 'Mapa corporal e iluminación de músculos',
            holder: 'Ryan Graves — flutter_body_atlas 0.2.3',
            license: 'Arte CC BY 4.0; código del paquete BSD 3-Clause',
            detail:
                'Bases del mapa corporal, miniaturas de grupos y capas de '
                'resaltado recoloreadas desde los SVG del paquete sin editar la '
                'geometría. Tres grupos están marcados como Atlas pendiente. El '
                'mapa propuesto de 63 regiones sigue pendiente de revisión de '
                'diseño.',
          ),
          _CreditEntry(
            title: 'Etapas del mono del Jardín de las Cinco Partes',
            holder: 'Arte del proyecto Zen Monkey',
            license: 'Arte original del proyecto',
            detail:
                'Las cinco etapas locales del mono son ilustraciones propias del '
                'proyecto; no derivan de arte anatómico de terceros.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Conocimiento y citas',
        entries: [
          _CreditEntry(
            title: 'Wiki de músculos y ejercicios',
            holder: 'Dataset local aprobado',
            license:
                'OpenStax CC BY 4.0; metadatos de revistas/StatPearls con sus términos',
            detail:
                '63 regiones, 24 grupos, 2 985 afirmaciones aprobadas, 106 citas, '
                '4 115 enlaces directos y 120 términos. Solo se incluyen '
                'metadatos bibliográficos y resúmenes parafraseados originales; '
                'no se copian textos, figuras ni tablas de artículos o libros.',
          ),
          _CreditEntry(
            title: 'Biblioteca de citas',
            holder:
                'SuttaCentral, Wikisource en chino, Biblioteca Digital Perseus, '
                'The Latin Library',
            license:
                'Texto pali/dominio público; bilara-data CC0 1.0; Wikisource CC BY-SA 4.0; Perseus CC BY-SA 3.0 US / 4.0; latín dominio público',
            detail:
                '62 citas con versiones originales en inglés y español. No se '
                'incluyen traducciones modernas, contenido de CBETA ni '
                'traducciones o anotaciones de Perseus. Los pines y enlaces de '
                'evidencia están en las tarjetas y en la documentación del '
                'proyecto.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Videos y funciones del dispositivo',
        entries: [
          _CreditEntry(
            title: 'Enlaces a tutoriales de ejercicios',
            holder: 'Creadores y canales de YouTube',
            license:
                'Solo metadatos de enlace; aplican términos de YouTube/creadores',
            detail:
                '14 enlaces directos verificados y una búsqueda alternativa en '
                'YouTube. Solo se muestran metadatos, títulos y nombres de '
                'canales; no se incluyen videos, miniaturas, transcripciones ni '
                'reproducción dentro de la app.',
          ),
          _CreditEntry(
            title: 'Imágenes para compartir entrenamientos',
            holder:
                'Menú de compartir de Android y WhatsApp (si está instalado)',
            license: 'Menú del sistema; sin subida ni vista previa de enlace',
            detail:
                'Las tarjetas de entrenamiento se generan localmente como PNG '
                'con una leyenda y se entregan al selector de apps. Se excluyen '
                'notas, nombre del perfil y registros internos. La app no sube '
                'nada; WhatsApp u otra app elegida se encarga del envío.',
          ),
          _CreditEntry(
            title: 'Perfil, diario y entrenamiento compartido locales',
            holder: 'Zen Monkey',
            license: 'Sin cuentas, nube, relé ni analítica de red',
            detail:
                'Las importaciones del propietario y los registros personales se '
                'quedan en este dispositivo. La sala Bluetooth intercambia solo '
                'etapa del mono, tipo de entrenamiento, series completadas/totales, '
                'duración y ánimos breves por RFCOMM local; nunca envía registros '
                'ni notas.',
          ),
        ],
      ),
      _CreditSection(
        title: 'Software y términos de publicación',
        entries: [
          _CreditEntry(
            title: 'Paquetes de código abierto',
            holder: 'Flutter y autores de paquetes',
            license:
                'Las licencias de paquetes están en la página de licencias',
            detail:
                'Flutter, Drift, Riverpod, url_launcher, share_plus, shared_preferences, '
                'flutter_classic_bluetooth y otros paquetes conservan sus '
                'licencias. Sus avisos se muestran en la página de licencias y no '
                'requieren conexión de red.',
          ),
          _CreditEntry(
            title: 'Código y contenido original del proyecto',
            holder: 'Proyecto Zen Monkey',
            license: 'Licencia del código/contenido original del repositorio',
            detail:
                'La licencia del repositorio cubre el código y el contenido '
                'original de Zen Monkey; no sustituye atribuciones ni términos de '
                'terceros. Los avisos de terceros siguen vigentes.',
          ),
        ],
      ),
    ],
    licensesButton: 'Abrir avisos y licencias de software',
    licensesNote:
        'La página de licencias muestra las licencias de paquetes y los avisos '
        'incluidos de RepDB, muscle-map, free-exercise-db, flutter_body_atlas, '
        'las citas de la wiki y la biblioteca de citas.',
    legalTitle: 'No es consejo médico',
    legalNote:
        'Zen Monkey es un diario de bienestar, no un consejo médico. Detente y '
        'busca ayuda cualificada si te sientes mal o no estás seguro de un '
        'ejercicio.',
    pendingTranslationNote:
        'El texto en español de esta pantalla está pendiente de revisión nativa. '
        'La revisión legal de los avisos de publicación sigue abierta.',
  ),
};
