// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedCardsTable extends CachedCards
    with TableInfo<$CachedCardsTable, CachedCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archetypeMeta = const VerificationMeta(
    'archetype',
  );
  @override
  late final GeneratedColumn<String> archetype = GeneratedColumn<String>(
    'archetype',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectAreaMeta = const VerificationMeta(
    'subjectArea',
  );
  @override
  late final GeneratedColumn<String> subjectArea = GeneratedColumn<String>(
    'subject_area',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notebookTitleMeta = const VerificationMeta(
    'notebookTitle',
  );
  @override
  late final GeneratedColumn<String> notebookTitle = GeneratedColumn<String>(
    'notebook_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promptLatexMeta = const VerificationMeta(
    'promptLatex',
  );
  @override
  late final GeneratedColumn<String> promptLatex = GeneratedColumn<String>(
    'prompt_latex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formalSynthesisLatexMeta =
      const VerificationMeta('formalSynthesisLatex');
  @override
  late final GeneratedColumn<String> formalSynthesisLatex =
      GeneratedColumn<String>(
        'formal_synthesis_latex',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _atomicRubricJsonMeta = const VerificationMeta(
    'atomicRubricJson',
  );
  @override
  late final GeneratedColumn<String> atomicRubricJson = GeneratedColumn<String>(
    'atomic_rubric_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _glossaryTermsJsonMeta = const VerificationMeta(
    'glossaryTermsJson',
  );
  @override
  late final GeneratedColumn<String> glossaryTermsJson =
      GeneratedColumn<String>(
        'glossary_terms_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _frontSvgUrlMeta = const VerificationMeta(
    'frontSvgUrl',
  );
  @override
  late final GeneratedColumn<String> frontSvgUrl = GeneratedColumn<String>(
    'front_svg_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backSvgUrlMeta = const VerificationMeta(
    'backSvgUrl',
  );
  @override
  late final GeneratedColumn<String> backSvgUrl = GeneratedColumn<String>(
    'back_svg_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _frontPngUrlMeta = const VerificationMeta(
    'frontPngUrl',
  );
  @override
  late final GeneratedColumn<String> frontPngUrl = GeneratedColumn<String>(
    'front_png_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backPngUrlMeta = const VerificationMeta(
    'backPngUrl',
  );
  @override
  late final GeneratedColumn<String> backPngUrl = GeneratedColumn<String>(
    'back_png_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _graphicEngineMeta = const VerificationMeta(
    'graphicEngine',
  );
  @override
  late final GeneratedColumn<String> graphicEngine = GeneratedColumn<String>(
    'graphic_engine',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _dueMeta = const VerificationMeta('due');
  @override
  late final GeneratedColumn<String> due = GeneratedColumn<String>(
    'due',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta(
    'stability',
  );
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<double> difficulty = GeneratedColumn<double>(
    'difficulty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
    'lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _notebookIdMeta = const VerificationMeta(
    'notebookId',
  );
  @override
  late final GeneratedColumn<String> notebookId = GeneratedColumn<String>(
    'notebook_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pageIndexMeta = const VerificationMeta(
    'pageIndex',
  );
  @override
  late final GeneratedColumn<int> pageIndex = GeneratedColumn<int>(
    'page_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorBboxJsonMeta = const VerificationMeta(
    'anchorBboxJson',
  );
  @override
  late final GeneratedColumn<String> anchorBboxJson = GeneratedColumn<String>(
    'anchor_bbox_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    archetype,
    language,
    subjectArea,
    notebookTitle,
    promptLatex,
    formalSynthesisLatex,
    atomicRubricJson,
    glossaryTermsJson,
    frontSvgUrl,
    backSvgUrl,
    frontPngUrl,
    backPngUrl,
    graphicEngine,
    status,
    due,
    stability,
    difficulty,
    reps,
    lapses,
    notebookId,
    pageId,
    pageIndex,
    anchorBboxJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedCard> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('archetype')) {
      context.handle(
        _archetypeMeta,
        archetype.isAcceptableOrUnknown(data['archetype']!, _archetypeMeta),
      );
    } else if (isInserting) {
      context.missing(_archetypeMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('subject_area')) {
      context.handle(
        _subjectAreaMeta,
        subjectArea.isAcceptableOrUnknown(
          data['subject_area']!,
          _subjectAreaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectAreaMeta);
    }
    if (data.containsKey('notebook_title')) {
      context.handle(
        _notebookTitleMeta,
        notebookTitle.isAcceptableOrUnknown(
          data['notebook_title']!,
          _notebookTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notebookTitleMeta);
    }
    if (data.containsKey('prompt_latex')) {
      context.handle(
        _promptLatexMeta,
        promptLatex.isAcceptableOrUnknown(
          data['prompt_latex']!,
          _promptLatexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_promptLatexMeta);
    }
    if (data.containsKey('formal_synthesis_latex')) {
      context.handle(
        _formalSynthesisLatexMeta,
        formalSynthesisLatex.isAcceptableOrUnknown(
          data['formal_synthesis_latex']!,
          _formalSynthesisLatexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_formalSynthesisLatexMeta);
    }
    if (data.containsKey('atomic_rubric_json')) {
      context.handle(
        _atomicRubricJsonMeta,
        atomicRubricJson.isAcceptableOrUnknown(
          data['atomic_rubric_json']!,
          _atomicRubricJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_atomicRubricJsonMeta);
    }
    if (data.containsKey('glossary_terms_json')) {
      context.handle(
        _glossaryTermsJsonMeta,
        glossaryTermsJson.isAcceptableOrUnknown(
          data['glossary_terms_json']!,
          _glossaryTermsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_glossaryTermsJsonMeta);
    }
    if (data.containsKey('front_svg_url')) {
      context.handle(
        _frontSvgUrlMeta,
        frontSvgUrl.isAcceptableOrUnknown(
          data['front_svg_url']!,
          _frontSvgUrlMeta,
        ),
      );
    }
    if (data.containsKey('back_svg_url')) {
      context.handle(
        _backSvgUrlMeta,
        backSvgUrl.isAcceptableOrUnknown(
          data['back_svg_url']!,
          _backSvgUrlMeta,
        ),
      );
    }
    if (data.containsKey('front_png_url')) {
      context.handle(
        _frontPngUrlMeta,
        frontPngUrl.isAcceptableOrUnknown(
          data['front_png_url']!,
          _frontPngUrlMeta,
        ),
      );
    }
    if (data.containsKey('back_png_url')) {
      context.handle(
        _backPngUrlMeta,
        backPngUrl.isAcceptableOrUnknown(
          data['back_png_url']!,
          _backPngUrlMeta,
        ),
      );
    }
    if (data.containsKey('graphic_engine')) {
      context.handle(
        _graphicEngineMeta,
        graphicEngine.isAcceptableOrUnknown(
          data['graphic_engine']!,
          _graphicEngineMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('due')) {
      context.handle(
        _dueMeta,
        due.isAcceptableOrUnknown(data['due']!, _dueMeta),
      );
    }
    if (data.containsKey('stability')) {
      context.handle(
        _stabilityMeta,
        stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta),
      );
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    }
    if (data.containsKey('lapses')) {
      context.handle(
        _lapsesMeta,
        lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta),
      );
    }
    if (data.containsKey('notebook_id')) {
      context.handle(
        _notebookIdMeta,
        notebookId.isAcceptableOrUnknown(data['notebook_id']!, _notebookIdMeta),
      );
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('page_index')) {
      context.handle(
        _pageIndexMeta,
        pageIndex.isAcceptableOrUnknown(data['page_index']!, _pageIndexMeta),
      );
    }
    if (data.containsKey('anchor_bbox_json')) {
      context.handle(
        _anchorBboxJsonMeta,
        anchorBboxJson.isAcceptableOrUnknown(
          data['anchor_bbox_json']!,
          _anchorBboxJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedCard(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      archetype: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}archetype'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      subjectArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_area'],
      )!,
      notebookTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notebook_title'],
      )!,
      promptLatex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_latex'],
      )!,
      formalSynthesisLatex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}formal_synthesis_latex'],
      )!,
      atomicRubricJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}atomic_rubric_json'],
      )!,
      glossaryTermsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}glossary_terms_json'],
      )!,
      frontSvgUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}front_svg_url'],
      ),
      backSvgUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}back_svg_url'],
      ),
      frontPngUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}front_png_url'],
      ),
      backPngUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}back_png_url'],
      ),
      graphicEngine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}graphic_engine'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      due: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due'],
      ),
      stability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stability'],
      ),
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}difficulty'],
      ),
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      lapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapses'],
      )!,
      notebookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notebook_id'],
      ),
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      ),
      pageIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_index'],
      ),
      anchorBboxJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_bbox_json'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedCardsTable createAlias(String alias) {
    return $CachedCardsTable(attachedDatabase, alias);
  }
}

class CachedCard extends DataClass implements Insertable<CachedCard> {
  final String id;
  final String title;
  final String archetype;
  final String language;
  final String subjectArea;
  final String notebookTitle;
  final String promptLatex;
  final String formalSynthesisLatex;
  final String atomicRubricJson;
  final String glossaryTermsJson;
  final String? frontSvgUrl;
  final String? backSvgUrl;
  final String? frontPngUrl;
  final String? backPngUrl;
  final String? graphicEngine;
  final String status;
  final String? due;
  final double? stability;
  final double? difficulty;
  final int reps;
  final int lapses;
  final String? notebookId;
  final String? pageId;
  final int? pageIndex;
  final String? anchorBboxJson;
  final DateTime updatedAt;
  const CachedCard({
    required this.id,
    required this.title,
    required this.archetype,
    required this.language,
    required this.subjectArea,
    required this.notebookTitle,
    required this.promptLatex,
    required this.formalSynthesisLatex,
    required this.atomicRubricJson,
    required this.glossaryTermsJson,
    this.frontSvgUrl,
    this.backSvgUrl,
    this.frontPngUrl,
    this.backPngUrl,
    this.graphicEngine,
    required this.status,
    this.due,
    this.stability,
    this.difficulty,
    required this.reps,
    required this.lapses,
    this.notebookId,
    this.pageId,
    this.pageIndex,
    this.anchorBboxJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['archetype'] = Variable<String>(archetype);
    map['language'] = Variable<String>(language);
    map['subject_area'] = Variable<String>(subjectArea);
    map['notebook_title'] = Variable<String>(notebookTitle);
    map['prompt_latex'] = Variable<String>(promptLatex);
    map['formal_synthesis_latex'] = Variable<String>(formalSynthesisLatex);
    map['atomic_rubric_json'] = Variable<String>(atomicRubricJson);
    map['glossary_terms_json'] = Variable<String>(glossaryTermsJson);
    if (!nullToAbsent || frontSvgUrl != null) {
      map['front_svg_url'] = Variable<String>(frontSvgUrl);
    }
    if (!nullToAbsent || backSvgUrl != null) {
      map['back_svg_url'] = Variable<String>(backSvgUrl);
    }
    if (!nullToAbsent || frontPngUrl != null) {
      map['front_png_url'] = Variable<String>(frontPngUrl);
    }
    if (!nullToAbsent || backPngUrl != null) {
      map['back_png_url'] = Variable<String>(backPngUrl);
    }
    if (!nullToAbsent || graphicEngine != null) {
      map['graphic_engine'] = Variable<String>(graphicEngine);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || due != null) {
      map['due'] = Variable<String>(due);
    }
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    if (!nullToAbsent || difficulty != null) {
      map['difficulty'] = Variable<double>(difficulty);
    }
    map['reps'] = Variable<int>(reps);
    map['lapses'] = Variable<int>(lapses);
    if (!nullToAbsent || notebookId != null) {
      map['notebook_id'] = Variable<String>(notebookId);
    }
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<String>(pageId);
    }
    if (!nullToAbsent || pageIndex != null) {
      map['page_index'] = Variable<int>(pageIndex);
    }
    if (!nullToAbsent || anchorBboxJson != null) {
      map['anchor_bbox_json'] = Variable<String>(anchorBboxJson);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedCardsCompanion toCompanion(bool nullToAbsent) {
    return CachedCardsCompanion(
      id: Value(id),
      title: Value(title),
      archetype: Value(archetype),
      language: Value(language),
      subjectArea: Value(subjectArea),
      notebookTitle: Value(notebookTitle),
      promptLatex: Value(promptLatex),
      formalSynthesisLatex: Value(formalSynthesisLatex),
      atomicRubricJson: Value(atomicRubricJson),
      glossaryTermsJson: Value(glossaryTermsJson),
      frontSvgUrl: frontSvgUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(frontSvgUrl),
      backSvgUrl: backSvgUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(backSvgUrl),
      frontPngUrl: frontPngUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(frontPngUrl),
      backPngUrl: backPngUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(backPngUrl),
      graphicEngine: graphicEngine == null && nullToAbsent
          ? const Value.absent()
          : Value(graphicEngine),
      status: Value(status),
      due: due == null && nullToAbsent ? const Value.absent() : Value(due),
      stability: stability == null && nullToAbsent
          ? const Value.absent()
          : Value(stability),
      difficulty: difficulty == null && nullToAbsent
          ? const Value.absent()
          : Value(difficulty),
      reps: Value(reps),
      lapses: Value(lapses),
      notebookId: notebookId == null && nullToAbsent
          ? const Value.absent()
          : Value(notebookId),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      pageIndex: pageIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(pageIndex),
      anchorBboxJson: anchorBboxJson == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorBboxJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedCard.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedCard(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      archetype: serializer.fromJson<String>(json['archetype']),
      language: serializer.fromJson<String>(json['language']),
      subjectArea: serializer.fromJson<String>(json['subjectArea']),
      notebookTitle: serializer.fromJson<String>(json['notebookTitle']),
      promptLatex: serializer.fromJson<String>(json['promptLatex']),
      formalSynthesisLatex: serializer.fromJson<String>(
        json['formalSynthesisLatex'],
      ),
      atomicRubricJson: serializer.fromJson<String>(json['atomicRubricJson']),
      glossaryTermsJson: serializer.fromJson<String>(json['glossaryTermsJson']),
      frontSvgUrl: serializer.fromJson<String?>(json['frontSvgUrl']),
      backSvgUrl: serializer.fromJson<String?>(json['backSvgUrl']),
      frontPngUrl: serializer.fromJson<String?>(json['frontPngUrl']),
      backPngUrl: serializer.fromJson<String?>(json['backPngUrl']),
      graphicEngine: serializer.fromJson<String?>(json['graphicEngine']),
      status: serializer.fromJson<String>(json['status']),
      due: serializer.fromJson<String?>(json['due']),
      stability: serializer.fromJson<double?>(json['stability']),
      difficulty: serializer.fromJson<double?>(json['difficulty']),
      reps: serializer.fromJson<int>(json['reps']),
      lapses: serializer.fromJson<int>(json['lapses']),
      notebookId: serializer.fromJson<String?>(json['notebookId']),
      pageId: serializer.fromJson<String?>(json['pageId']),
      pageIndex: serializer.fromJson<int?>(json['pageIndex']),
      anchorBboxJson: serializer.fromJson<String?>(json['anchorBboxJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'archetype': serializer.toJson<String>(archetype),
      'language': serializer.toJson<String>(language),
      'subjectArea': serializer.toJson<String>(subjectArea),
      'notebookTitle': serializer.toJson<String>(notebookTitle),
      'promptLatex': serializer.toJson<String>(promptLatex),
      'formalSynthesisLatex': serializer.toJson<String>(formalSynthesisLatex),
      'atomicRubricJson': serializer.toJson<String>(atomicRubricJson),
      'glossaryTermsJson': serializer.toJson<String>(glossaryTermsJson),
      'frontSvgUrl': serializer.toJson<String?>(frontSvgUrl),
      'backSvgUrl': serializer.toJson<String?>(backSvgUrl),
      'frontPngUrl': serializer.toJson<String?>(frontPngUrl),
      'backPngUrl': serializer.toJson<String?>(backPngUrl),
      'graphicEngine': serializer.toJson<String?>(graphicEngine),
      'status': serializer.toJson<String>(status),
      'due': serializer.toJson<String?>(due),
      'stability': serializer.toJson<double?>(stability),
      'difficulty': serializer.toJson<double?>(difficulty),
      'reps': serializer.toJson<int>(reps),
      'lapses': serializer.toJson<int>(lapses),
      'notebookId': serializer.toJson<String?>(notebookId),
      'pageId': serializer.toJson<String?>(pageId),
      'pageIndex': serializer.toJson<int?>(pageIndex),
      'anchorBboxJson': serializer.toJson<String?>(anchorBboxJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedCard copyWith({
    String? id,
    String? title,
    String? archetype,
    String? language,
    String? subjectArea,
    String? notebookTitle,
    String? promptLatex,
    String? formalSynthesisLatex,
    String? atomicRubricJson,
    String? glossaryTermsJson,
    Value<String?> frontSvgUrl = const Value.absent(),
    Value<String?> backSvgUrl = const Value.absent(),
    Value<String?> frontPngUrl = const Value.absent(),
    Value<String?> backPngUrl = const Value.absent(),
    Value<String?> graphicEngine = const Value.absent(),
    String? status,
    Value<String?> due = const Value.absent(),
    Value<double?> stability = const Value.absent(),
    Value<double?> difficulty = const Value.absent(),
    int? reps,
    int? lapses,
    Value<String?> notebookId = const Value.absent(),
    Value<String?> pageId = const Value.absent(),
    Value<int?> pageIndex = const Value.absent(),
    Value<String?> anchorBboxJson = const Value.absent(),
    DateTime? updatedAt,
  }) => CachedCard(
    id: id ?? this.id,
    title: title ?? this.title,
    archetype: archetype ?? this.archetype,
    language: language ?? this.language,
    subjectArea: subjectArea ?? this.subjectArea,
    notebookTitle: notebookTitle ?? this.notebookTitle,
    promptLatex: promptLatex ?? this.promptLatex,
    formalSynthesisLatex: formalSynthesisLatex ?? this.formalSynthesisLatex,
    atomicRubricJson: atomicRubricJson ?? this.atomicRubricJson,
    glossaryTermsJson: glossaryTermsJson ?? this.glossaryTermsJson,
    frontSvgUrl: frontSvgUrl.present ? frontSvgUrl.value : this.frontSvgUrl,
    backSvgUrl: backSvgUrl.present ? backSvgUrl.value : this.backSvgUrl,
    frontPngUrl: frontPngUrl.present ? frontPngUrl.value : this.frontPngUrl,
    backPngUrl: backPngUrl.present ? backPngUrl.value : this.backPngUrl,
    graphicEngine: graphicEngine.present
        ? graphicEngine.value
        : this.graphicEngine,
    status: status ?? this.status,
    due: due.present ? due.value : this.due,
    stability: stability.present ? stability.value : this.stability,
    difficulty: difficulty.present ? difficulty.value : this.difficulty,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    notebookId: notebookId.present ? notebookId.value : this.notebookId,
    pageId: pageId.present ? pageId.value : this.pageId,
    pageIndex: pageIndex.present ? pageIndex.value : this.pageIndex,
    anchorBboxJson: anchorBboxJson.present
        ? anchorBboxJson.value
        : this.anchorBboxJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedCard copyWithCompanion(CachedCardsCompanion data) {
    return CachedCard(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      archetype: data.archetype.present ? data.archetype.value : this.archetype,
      language: data.language.present ? data.language.value : this.language,
      subjectArea: data.subjectArea.present
          ? data.subjectArea.value
          : this.subjectArea,
      notebookTitle: data.notebookTitle.present
          ? data.notebookTitle.value
          : this.notebookTitle,
      promptLatex: data.promptLatex.present
          ? data.promptLatex.value
          : this.promptLatex,
      formalSynthesisLatex: data.formalSynthesisLatex.present
          ? data.formalSynthesisLatex.value
          : this.formalSynthesisLatex,
      atomicRubricJson: data.atomicRubricJson.present
          ? data.atomicRubricJson.value
          : this.atomicRubricJson,
      glossaryTermsJson: data.glossaryTermsJson.present
          ? data.glossaryTermsJson.value
          : this.glossaryTermsJson,
      frontSvgUrl: data.frontSvgUrl.present
          ? data.frontSvgUrl.value
          : this.frontSvgUrl,
      backSvgUrl: data.backSvgUrl.present
          ? data.backSvgUrl.value
          : this.backSvgUrl,
      frontPngUrl: data.frontPngUrl.present
          ? data.frontPngUrl.value
          : this.frontPngUrl,
      backPngUrl: data.backPngUrl.present
          ? data.backPngUrl.value
          : this.backPngUrl,
      graphicEngine: data.graphicEngine.present
          ? data.graphicEngine.value
          : this.graphicEngine,
      status: data.status.present ? data.status.value : this.status,
      due: data.due.present ? data.due.value : this.due,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      reps: data.reps.present ? data.reps.value : this.reps,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      notebookId: data.notebookId.present
          ? data.notebookId.value
          : this.notebookId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      pageIndex: data.pageIndex.present ? data.pageIndex.value : this.pageIndex,
      anchorBboxJson: data.anchorBboxJson.present
          ? data.anchorBboxJson.value
          : this.anchorBboxJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedCard(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('archetype: $archetype, ')
          ..write('language: $language, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('notebookTitle: $notebookTitle, ')
          ..write('promptLatex: $promptLatex, ')
          ..write('formalSynthesisLatex: $formalSynthesisLatex, ')
          ..write('atomicRubricJson: $atomicRubricJson, ')
          ..write('glossaryTermsJson: $glossaryTermsJson, ')
          ..write('frontSvgUrl: $frontSvgUrl, ')
          ..write('backSvgUrl: $backSvgUrl, ')
          ..write('frontPngUrl: $frontPngUrl, ')
          ..write('backPngUrl: $backPngUrl, ')
          ..write('graphicEngine: $graphicEngine, ')
          ..write('status: $status, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageId: $pageId, ')
          ..write('pageIndex: $pageIndex, ')
          ..write('anchorBboxJson: $anchorBboxJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    title,
    archetype,
    language,
    subjectArea,
    notebookTitle,
    promptLatex,
    formalSynthesisLatex,
    atomicRubricJson,
    glossaryTermsJson,
    frontSvgUrl,
    backSvgUrl,
    frontPngUrl,
    backPngUrl,
    graphicEngine,
    status,
    due,
    stability,
    difficulty,
    reps,
    lapses,
    notebookId,
    pageId,
    pageIndex,
    anchorBboxJson,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedCard &&
          other.id == this.id &&
          other.title == this.title &&
          other.archetype == this.archetype &&
          other.language == this.language &&
          other.subjectArea == this.subjectArea &&
          other.notebookTitle == this.notebookTitle &&
          other.promptLatex == this.promptLatex &&
          other.formalSynthesisLatex == this.formalSynthesisLatex &&
          other.atomicRubricJson == this.atomicRubricJson &&
          other.glossaryTermsJson == this.glossaryTermsJson &&
          other.frontSvgUrl == this.frontSvgUrl &&
          other.backSvgUrl == this.backSvgUrl &&
          other.frontPngUrl == this.frontPngUrl &&
          other.backPngUrl == this.backPngUrl &&
          other.graphicEngine == this.graphicEngine &&
          other.status == this.status &&
          other.due == this.due &&
          other.stability == this.stability &&
          other.difficulty == this.difficulty &&
          other.reps == this.reps &&
          other.lapses == this.lapses &&
          other.notebookId == this.notebookId &&
          other.pageId == this.pageId &&
          other.pageIndex == this.pageIndex &&
          other.anchorBboxJson == this.anchorBboxJson &&
          other.updatedAt == this.updatedAt);
}

class CachedCardsCompanion extends UpdateCompanion<CachedCard> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> archetype;
  final Value<String> language;
  final Value<String> subjectArea;
  final Value<String> notebookTitle;
  final Value<String> promptLatex;
  final Value<String> formalSynthesisLatex;
  final Value<String> atomicRubricJson;
  final Value<String> glossaryTermsJson;
  final Value<String?> frontSvgUrl;
  final Value<String?> backSvgUrl;
  final Value<String?> frontPngUrl;
  final Value<String?> backPngUrl;
  final Value<String?> graphicEngine;
  final Value<String> status;
  final Value<String?> due;
  final Value<double?> stability;
  final Value<double?> difficulty;
  final Value<int> reps;
  final Value<int> lapses;
  final Value<String?> notebookId;
  final Value<String?> pageId;
  final Value<int?> pageIndex;
  final Value<String?> anchorBboxJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedCardsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.archetype = const Value.absent(),
    this.language = const Value.absent(),
    this.subjectArea = const Value.absent(),
    this.notebookTitle = const Value.absent(),
    this.promptLatex = const Value.absent(),
    this.formalSynthesisLatex = const Value.absent(),
    this.atomicRubricJson = const Value.absent(),
    this.glossaryTermsJson = const Value.absent(),
    this.frontSvgUrl = const Value.absent(),
    this.backSvgUrl = const Value.absent(),
    this.frontPngUrl = const Value.absent(),
    this.backPngUrl = const Value.absent(),
    this.graphicEngine = const Value.absent(),
    this.status = const Value.absent(),
    this.due = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.notebookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.pageIndex = const Value.absent(),
    this.anchorBboxJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedCardsCompanion.insert({
    required String id,
    required String title,
    required String archetype,
    required String language,
    required String subjectArea,
    required String notebookTitle,
    required String promptLatex,
    required String formalSynthesisLatex,
    required String atomicRubricJson,
    required String glossaryTermsJson,
    this.frontSvgUrl = const Value.absent(),
    this.backSvgUrl = const Value.absent(),
    this.frontPngUrl = const Value.absent(),
    this.backPngUrl = const Value.absent(),
    this.graphicEngine = const Value.absent(),
    this.status = const Value.absent(),
    this.due = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.notebookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.pageIndex = const Value.absent(),
    this.anchorBboxJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       archetype = Value(archetype),
       language = Value(language),
       subjectArea = Value(subjectArea),
       notebookTitle = Value(notebookTitle),
       promptLatex = Value(promptLatex),
       formalSynthesisLatex = Value(formalSynthesisLatex),
       atomicRubricJson = Value(atomicRubricJson),
       glossaryTermsJson = Value(glossaryTermsJson);
  static Insertable<CachedCard> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? archetype,
    Expression<String>? language,
    Expression<String>? subjectArea,
    Expression<String>? notebookTitle,
    Expression<String>? promptLatex,
    Expression<String>? formalSynthesisLatex,
    Expression<String>? atomicRubricJson,
    Expression<String>? glossaryTermsJson,
    Expression<String>? frontSvgUrl,
    Expression<String>? backSvgUrl,
    Expression<String>? frontPngUrl,
    Expression<String>? backPngUrl,
    Expression<String>? graphicEngine,
    Expression<String>? status,
    Expression<String>? due,
    Expression<double>? stability,
    Expression<double>? difficulty,
    Expression<int>? reps,
    Expression<int>? lapses,
    Expression<String>? notebookId,
    Expression<String>? pageId,
    Expression<int>? pageIndex,
    Expression<String>? anchorBboxJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (archetype != null) 'archetype': archetype,
      if (language != null) 'language': language,
      if (subjectArea != null) 'subject_area': subjectArea,
      if (notebookTitle != null) 'notebook_title': notebookTitle,
      if (promptLatex != null) 'prompt_latex': promptLatex,
      if (formalSynthesisLatex != null)
        'formal_synthesis_latex': formalSynthesisLatex,
      if (atomicRubricJson != null) 'atomic_rubric_json': atomicRubricJson,
      if (glossaryTermsJson != null) 'glossary_terms_json': glossaryTermsJson,
      if (frontSvgUrl != null) 'front_svg_url': frontSvgUrl,
      if (backSvgUrl != null) 'back_svg_url': backSvgUrl,
      if (frontPngUrl != null) 'front_png_url': frontPngUrl,
      if (backPngUrl != null) 'back_png_url': backPngUrl,
      if (graphicEngine != null) 'graphic_engine': graphicEngine,
      if (status != null) 'status': status,
      if (due != null) 'due': due,
      if (stability != null) 'stability': stability,
      if (difficulty != null) 'difficulty': difficulty,
      if (reps != null) 'reps': reps,
      if (lapses != null) 'lapses': lapses,
      if (notebookId != null) 'notebook_id': notebookId,
      if (pageId != null) 'page_id': pageId,
      if (pageIndex != null) 'page_index': pageIndex,
      if (anchorBboxJson != null) 'anchor_bbox_json': anchorBboxJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedCardsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? archetype,
    Value<String>? language,
    Value<String>? subjectArea,
    Value<String>? notebookTitle,
    Value<String>? promptLatex,
    Value<String>? formalSynthesisLatex,
    Value<String>? atomicRubricJson,
    Value<String>? glossaryTermsJson,
    Value<String?>? frontSvgUrl,
    Value<String?>? backSvgUrl,
    Value<String?>? frontPngUrl,
    Value<String?>? backPngUrl,
    Value<String?>? graphicEngine,
    Value<String>? status,
    Value<String?>? due,
    Value<double?>? stability,
    Value<double?>? difficulty,
    Value<int>? reps,
    Value<int>? lapses,
    Value<String?>? notebookId,
    Value<String?>? pageId,
    Value<int?>? pageIndex,
    Value<String?>? anchorBboxJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedCardsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      archetype: archetype ?? this.archetype,
      language: language ?? this.language,
      subjectArea: subjectArea ?? this.subjectArea,
      notebookTitle: notebookTitle ?? this.notebookTitle,
      promptLatex: promptLatex ?? this.promptLatex,
      formalSynthesisLatex: formalSynthesisLatex ?? this.formalSynthesisLatex,
      atomicRubricJson: atomicRubricJson ?? this.atomicRubricJson,
      glossaryTermsJson: glossaryTermsJson ?? this.glossaryTermsJson,
      frontSvgUrl: frontSvgUrl ?? this.frontSvgUrl,
      backSvgUrl: backSvgUrl ?? this.backSvgUrl,
      frontPngUrl: frontPngUrl ?? this.frontPngUrl,
      backPngUrl: backPngUrl ?? this.backPngUrl,
      graphicEngine: graphicEngine ?? this.graphicEngine,
      status: status ?? this.status,
      due: due ?? this.due,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      notebookId: notebookId ?? this.notebookId,
      pageId: pageId ?? this.pageId,
      pageIndex: pageIndex ?? this.pageIndex,
      anchorBboxJson: anchorBboxJson ?? this.anchorBboxJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (archetype.present) {
      map['archetype'] = Variable<String>(archetype.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (subjectArea.present) {
      map['subject_area'] = Variable<String>(subjectArea.value);
    }
    if (notebookTitle.present) {
      map['notebook_title'] = Variable<String>(notebookTitle.value);
    }
    if (promptLatex.present) {
      map['prompt_latex'] = Variable<String>(promptLatex.value);
    }
    if (formalSynthesisLatex.present) {
      map['formal_synthesis_latex'] = Variable<String>(
        formalSynthesisLatex.value,
      );
    }
    if (atomicRubricJson.present) {
      map['atomic_rubric_json'] = Variable<String>(atomicRubricJson.value);
    }
    if (glossaryTermsJson.present) {
      map['glossary_terms_json'] = Variable<String>(glossaryTermsJson.value);
    }
    if (frontSvgUrl.present) {
      map['front_svg_url'] = Variable<String>(frontSvgUrl.value);
    }
    if (backSvgUrl.present) {
      map['back_svg_url'] = Variable<String>(backSvgUrl.value);
    }
    if (frontPngUrl.present) {
      map['front_png_url'] = Variable<String>(frontPngUrl.value);
    }
    if (backPngUrl.present) {
      map['back_png_url'] = Variable<String>(backPngUrl.value);
    }
    if (graphicEngine.present) {
      map['graphic_engine'] = Variable<String>(graphicEngine.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (due.present) {
      map['due'] = Variable<String>(due.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<double>(difficulty.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (notebookId.present) {
      map['notebook_id'] = Variable<String>(notebookId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (pageIndex.present) {
      map['page_index'] = Variable<int>(pageIndex.value);
    }
    if (anchorBboxJson.present) {
      map['anchor_bbox_json'] = Variable<String>(anchorBboxJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedCardsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('archetype: $archetype, ')
          ..write('language: $language, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('notebookTitle: $notebookTitle, ')
          ..write('promptLatex: $promptLatex, ')
          ..write('formalSynthesisLatex: $formalSynthesisLatex, ')
          ..write('atomicRubricJson: $atomicRubricJson, ')
          ..write('glossaryTermsJson: $glossaryTermsJson, ')
          ..write('frontSvgUrl: $frontSvgUrl, ')
          ..write('backSvgUrl: $backSvgUrl, ')
          ..write('frontPngUrl: $frontPngUrl, ')
          ..write('backPngUrl: $backPngUrl, ')
          ..write('graphicEngine: $graphicEngine, ')
          ..write('status: $status, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageId: $pageId, ')
          ..write('pageIndex: $pageIndex, ')
          ..write('anchorBboxJson: $anchorBboxJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedConceptsTable extends CachedConcepts
    with TableInfo<$CachedConceptsTable, CachedConcept> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedConceptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectAreaMeta = const VerificationMeta(
    'subjectArea',
  );
  @override
  late final GeneratedColumn<String> subjectArea = GeneratedColumn<String>(
    'subject_area',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notebookTitleMeta = const VerificationMeta(
    'notebookTitle',
  );
  @override
  late final GeneratedColumn<String> notebookTitle = GeneratedColumn<String>(
    'notebook_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryLatexMeta = const VerificationMeta(
    'summaryLatex',
  );
  @override
  late final GeneratedColumn<String> summaryLatex = GeneratedColumn<String>(
    'summary_latex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    subjectArea,
    notebookTitle,
    summaryLatex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_concepts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedConcept> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subject_area')) {
      context.handle(
        _subjectAreaMeta,
        subjectArea.isAcceptableOrUnknown(
          data['subject_area']!,
          _subjectAreaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectAreaMeta);
    }
    if (data.containsKey('notebook_title')) {
      context.handle(
        _notebookTitleMeta,
        notebookTitle.isAcceptableOrUnknown(
          data['notebook_title']!,
          _notebookTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notebookTitleMeta);
    }
    if (data.containsKey('summary_latex')) {
      context.handle(
        _summaryLatexMeta,
        summaryLatex.isAcceptableOrUnknown(
          data['summary_latex']!,
          _summaryLatexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_summaryLatexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedConcept map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedConcept(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subjectArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_area'],
      )!,
      notebookTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notebook_title'],
      )!,
      summaryLatex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary_latex'],
      )!,
    );
  }

  @override
  $CachedConceptsTable createAlias(String alias) {
    return $CachedConceptsTable(attachedDatabase, alias);
  }
}

class CachedConcept extends DataClass implements Insertable<CachedConcept> {
  final String id;
  final String title;
  final String subjectArea;
  final String notebookTitle;
  final String summaryLatex;
  const CachedConcept({
    required this.id,
    required this.title,
    required this.subjectArea,
    required this.notebookTitle,
    required this.summaryLatex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['subject_area'] = Variable<String>(subjectArea);
    map['notebook_title'] = Variable<String>(notebookTitle);
    map['summary_latex'] = Variable<String>(summaryLatex);
    return map;
  }

  CachedConceptsCompanion toCompanion(bool nullToAbsent) {
    return CachedConceptsCompanion(
      id: Value(id),
      title: Value(title),
      subjectArea: Value(subjectArea),
      notebookTitle: Value(notebookTitle),
      summaryLatex: Value(summaryLatex),
    );
  }

  factory CachedConcept.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedConcept(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      subjectArea: serializer.fromJson<String>(json['subjectArea']),
      notebookTitle: serializer.fromJson<String>(json['notebookTitle']),
      summaryLatex: serializer.fromJson<String>(json['summaryLatex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'subjectArea': serializer.toJson<String>(subjectArea),
      'notebookTitle': serializer.toJson<String>(notebookTitle),
      'summaryLatex': serializer.toJson<String>(summaryLatex),
    };
  }

  CachedConcept copyWith({
    String? id,
    String? title,
    String? subjectArea,
    String? notebookTitle,
    String? summaryLatex,
  }) => CachedConcept(
    id: id ?? this.id,
    title: title ?? this.title,
    subjectArea: subjectArea ?? this.subjectArea,
    notebookTitle: notebookTitle ?? this.notebookTitle,
    summaryLatex: summaryLatex ?? this.summaryLatex,
  );
  CachedConcept copyWithCompanion(CachedConceptsCompanion data) {
    return CachedConcept(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      subjectArea: data.subjectArea.present
          ? data.subjectArea.value
          : this.subjectArea,
      notebookTitle: data.notebookTitle.present
          ? data.notebookTitle.value
          : this.notebookTitle,
      summaryLatex: data.summaryLatex.present
          ? data.summaryLatex.value
          : this.summaryLatex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedConcept(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('notebookTitle: $notebookTitle, ')
          ..write('summaryLatex: $summaryLatex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, title, subjectArea, notebookTitle, summaryLatex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedConcept &&
          other.id == this.id &&
          other.title == this.title &&
          other.subjectArea == this.subjectArea &&
          other.notebookTitle == this.notebookTitle &&
          other.summaryLatex == this.summaryLatex);
}

class CachedConceptsCompanion extends UpdateCompanion<CachedConcept> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> subjectArea;
  final Value<String> notebookTitle;
  final Value<String> summaryLatex;
  final Value<int> rowid;
  const CachedConceptsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.subjectArea = const Value.absent(),
    this.notebookTitle = const Value.absent(),
    this.summaryLatex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedConceptsCompanion.insert({
    required String id,
    required String title,
    required String subjectArea,
    required String notebookTitle,
    required String summaryLatex,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       subjectArea = Value(subjectArea),
       notebookTitle = Value(notebookTitle),
       summaryLatex = Value(summaryLatex);
  static Insertable<CachedConcept> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? subjectArea,
    Expression<String>? notebookTitle,
    Expression<String>? summaryLatex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (subjectArea != null) 'subject_area': subjectArea,
      if (notebookTitle != null) 'notebook_title': notebookTitle,
      if (summaryLatex != null) 'summary_latex': summaryLatex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedConceptsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? subjectArea,
    Value<String>? notebookTitle,
    Value<String>? summaryLatex,
    Value<int>? rowid,
  }) {
    return CachedConceptsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      subjectArea: subjectArea ?? this.subjectArea,
      notebookTitle: notebookTitle ?? this.notebookTitle,
      summaryLatex: summaryLatex ?? this.summaryLatex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subjectArea.present) {
      map['subject_area'] = Variable<String>(subjectArea.value);
    }
    if (notebookTitle.present) {
      map['notebook_title'] = Variable<String>(notebookTitle.value);
    }
    if (summaryLatex.present) {
      map['summary_latex'] = Variable<String>(summaryLatex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedConceptsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('notebookTitle: $notebookTitle, ')
          ..write('summaryLatex: $summaryLatex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFsrsStatesTable extends CachedFsrsStates
    with TableInfo<$CachedFsrsStatesTable, CachedFsrsState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFsrsStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueMeta = const VerificationMeta('due');
  @override
  late final GeneratedColumn<String> due = GeneratedColumn<String>(
    'due',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta(
    'stability',
  );
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<double> difficulty = GeneratedColumn<double>(
    'difficulty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
    'lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastReviewMeta = const VerificationMeta(
    'lastReview',
  );
  @override
  late final GeneratedColumn<String> lastReview = GeneratedColumn<String>(
    'last_review',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    cardId,
    due,
    stability,
    difficulty,
    reps,
    lapses,
    lastReview,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_fsrs_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFsrsState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('due')) {
      context.handle(
        _dueMeta,
        due.isAcceptableOrUnknown(data['due']!, _dueMeta),
      );
    } else if (isInserting) {
      context.missing(_dueMeta);
    }
    if (data.containsKey('stability')) {
      context.handle(
        _stabilityMeta,
        stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta),
      );
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    }
    if (data.containsKey('lapses')) {
      context.handle(
        _lapsesMeta,
        lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta),
      );
    }
    if (data.containsKey('last_review')) {
      context.handle(
        _lastReviewMeta,
        lastReview.isAcceptableOrUnknown(data['last_review']!, _lastReviewMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId};
  @override
  CachedFsrsState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFsrsState(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      due: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due'],
      )!,
      stability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stability'],
      ),
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}difficulty'],
      ),
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      lapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapses'],
      )!,
      lastReview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_review'],
      ),
    );
  }

  @override
  $CachedFsrsStatesTable createAlias(String alias) {
    return $CachedFsrsStatesTable(attachedDatabase, alias);
  }
}

class CachedFsrsState extends DataClass implements Insertable<CachedFsrsState> {
  final String cardId;
  final String due;
  final double? stability;
  final double? difficulty;
  final int reps;
  final int lapses;
  final String? lastReview;
  const CachedFsrsState({
    required this.cardId,
    required this.due,
    this.stability,
    this.difficulty,
    required this.reps,
    required this.lapses,
    this.lastReview,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['due'] = Variable<String>(due);
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    if (!nullToAbsent || difficulty != null) {
      map['difficulty'] = Variable<double>(difficulty);
    }
    map['reps'] = Variable<int>(reps);
    map['lapses'] = Variable<int>(lapses);
    if (!nullToAbsent || lastReview != null) {
      map['last_review'] = Variable<String>(lastReview);
    }
    return map;
  }

  CachedFsrsStatesCompanion toCompanion(bool nullToAbsent) {
    return CachedFsrsStatesCompanion(
      cardId: Value(cardId),
      due: Value(due),
      stability: stability == null && nullToAbsent
          ? const Value.absent()
          : Value(stability),
      difficulty: difficulty == null && nullToAbsent
          ? const Value.absent()
          : Value(difficulty),
      reps: Value(reps),
      lapses: Value(lapses),
      lastReview: lastReview == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReview),
    );
  }

  factory CachedFsrsState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFsrsState(
      cardId: serializer.fromJson<String>(json['cardId']),
      due: serializer.fromJson<String>(json['due']),
      stability: serializer.fromJson<double?>(json['stability']),
      difficulty: serializer.fromJson<double?>(json['difficulty']),
      reps: serializer.fromJson<int>(json['reps']),
      lapses: serializer.fromJson<int>(json['lapses']),
      lastReview: serializer.fromJson<String?>(json['lastReview']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'due': serializer.toJson<String>(due),
      'stability': serializer.toJson<double?>(stability),
      'difficulty': serializer.toJson<double?>(difficulty),
      'reps': serializer.toJson<int>(reps),
      'lapses': serializer.toJson<int>(lapses),
      'lastReview': serializer.toJson<String?>(lastReview),
    };
  }

  CachedFsrsState copyWith({
    String? cardId,
    String? due,
    Value<double?> stability = const Value.absent(),
    Value<double?> difficulty = const Value.absent(),
    int? reps,
    int? lapses,
    Value<String?> lastReview = const Value.absent(),
  }) => CachedFsrsState(
    cardId: cardId ?? this.cardId,
    due: due ?? this.due,
    stability: stability.present ? stability.value : this.stability,
    difficulty: difficulty.present ? difficulty.value : this.difficulty,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    lastReview: lastReview.present ? lastReview.value : this.lastReview,
  );
  CachedFsrsState copyWithCompanion(CachedFsrsStatesCompanion data) {
    return CachedFsrsState(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      due: data.due.present ? data.due.value : this.due,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      reps: data.reps.present ? data.reps.value : this.reps,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      lastReview: data.lastReview.present
          ? data.lastReview.value
          : this.lastReview,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFsrsState(')
          ..write('cardId: $cardId, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('lastReview: $lastReview')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(cardId, due, stability, difficulty, reps, lapses, lastReview);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFsrsState &&
          other.cardId == this.cardId &&
          other.due == this.due &&
          other.stability == this.stability &&
          other.difficulty == this.difficulty &&
          other.reps == this.reps &&
          other.lapses == this.lapses &&
          other.lastReview == this.lastReview);
}

class CachedFsrsStatesCompanion extends UpdateCompanion<CachedFsrsState> {
  final Value<String> cardId;
  final Value<String> due;
  final Value<double?> stability;
  final Value<double?> difficulty;
  final Value<int> reps;
  final Value<int> lapses;
  final Value<String?> lastReview;
  final Value<int> rowid;
  const CachedFsrsStatesCompanion({
    this.cardId = const Value.absent(),
    this.due = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.lastReview = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFsrsStatesCompanion.insert({
    required String cardId,
    required String due,
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.lastReview = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       due = Value(due);
  static Insertable<CachedFsrsState> custom({
    Expression<String>? cardId,
    Expression<String>? due,
    Expression<double>? stability,
    Expression<double>? difficulty,
    Expression<int>? reps,
    Expression<int>? lapses,
    Expression<String>? lastReview,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (due != null) 'due': due,
      if (stability != null) 'stability': stability,
      if (difficulty != null) 'difficulty': difficulty,
      if (reps != null) 'reps': reps,
      if (lapses != null) 'lapses': lapses,
      if (lastReview != null) 'last_review': lastReview,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFsrsStatesCompanion copyWith({
    Value<String>? cardId,
    Value<String>? due,
    Value<double?>? stability,
    Value<double?>? difficulty,
    Value<int>? reps,
    Value<int>? lapses,
    Value<String?>? lastReview,
    Value<int>? rowid,
  }) {
    return CachedFsrsStatesCompanion(
      cardId: cardId ?? this.cardId,
      due: due ?? this.due,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      lastReview: lastReview ?? this.lastReview,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (due.present) {
      map['due'] = Variable<String>(due.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<double>(difficulty.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (lastReview.present) {
      map['last_review'] = Variable<String>(lastReview.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFsrsStatesCompanion(')
          ..write('cardId: $cardId, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('lastReview: $lastReview, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedReviewLogsTable extends CachedReviewLogs
    with TableInfo<$CachedReviewLogsTable, CachedReviewLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedReviewLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceLevelMeta = const VerificationMeta(
    'confidenceLevel',
  );
  @override
  late final GeneratedColumn<int> confidenceLevel = GeneratedColumn<int>(
    'confidence_level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hypercorrectionTriggeredMeta =
      const VerificationMeta('hypercorrectionTriggered');
  @override
  late final GeneratedColumn<bool> hypercorrectionTriggered =
      GeneratedColumn<bool>(
        'hypercorrection_triggered',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("hypercorrection_triggered" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  static const VerificationMeta _feedbackMeta = const VerificationMeta(
    'feedback',
  );
  @override
  late final GeneratedColumn<String> feedback = GeneratedColumn<String>(
    'feedback',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    confidenceLevel,
    rating,
    hypercorrectionTriggered,
    feedback,
    reviewedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_review_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReviewLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('confidence_level')) {
      context.handle(
        _confidenceLevelMeta,
        confidenceLevel.isAcceptableOrUnknown(
          data['confidence_level']!,
          _confidenceLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_confidenceLevelMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('hypercorrection_triggered')) {
      context.handle(
        _hypercorrectionTriggeredMeta,
        hypercorrectionTriggered.isAcceptableOrUnknown(
          data['hypercorrection_triggered']!,
          _hypercorrectionTriggeredMeta,
        ),
      );
    }
    if (data.containsKey('feedback')) {
      context.handle(
        _feedbackMeta,
        feedback.isAcceptableOrUnknown(data['feedback']!, _feedbackMeta),
      );
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReviewLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReviewLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      confidenceLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confidence_level'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      )!,
      hypercorrectionTriggered: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hypercorrection_triggered'],
      )!,
      feedback: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feedback'],
      )!,
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      )!,
    );
  }

  @override
  $CachedReviewLogsTable createAlias(String alias) {
    return $CachedReviewLogsTable(attachedDatabase, alias);
  }
}

class CachedReviewLog extends DataClass implements Insertable<CachedReviewLog> {
  final String id;
  final String cardId;
  final int confidenceLevel;
  final int rating;
  final bool hypercorrectionTriggered;
  final String feedback;
  final DateTime reviewedAt;
  const CachedReviewLog({
    required this.id,
    required this.cardId,
    required this.confidenceLevel,
    required this.rating,
    required this.hypercorrectionTriggered,
    required this.feedback,
    required this.reviewedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['card_id'] = Variable<String>(cardId);
    map['confidence_level'] = Variable<int>(confidenceLevel);
    map['rating'] = Variable<int>(rating);
    map['hypercorrection_triggered'] = Variable<bool>(hypercorrectionTriggered);
    map['feedback'] = Variable<String>(feedback);
    map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    return map;
  }

  CachedReviewLogsCompanion toCompanion(bool nullToAbsent) {
    return CachedReviewLogsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      confidenceLevel: Value(confidenceLevel),
      rating: Value(rating),
      hypercorrectionTriggered: Value(hypercorrectionTriggered),
      feedback: Value(feedback),
      reviewedAt: Value(reviewedAt),
    );
  }

  factory CachedReviewLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReviewLog(
      id: serializer.fromJson<String>(json['id']),
      cardId: serializer.fromJson<String>(json['cardId']),
      confidenceLevel: serializer.fromJson<int>(json['confidenceLevel']),
      rating: serializer.fromJson<int>(json['rating']),
      hypercorrectionTriggered: serializer.fromJson<bool>(
        json['hypercorrectionTriggered'],
      ),
      feedback: serializer.fromJson<String>(json['feedback']),
      reviewedAt: serializer.fromJson<DateTime>(json['reviewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cardId': serializer.toJson<String>(cardId),
      'confidenceLevel': serializer.toJson<int>(confidenceLevel),
      'rating': serializer.toJson<int>(rating),
      'hypercorrectionTriggered': serializer.toJson<bool>(
        hypercorrectionTriggered,
      ),
      'feedback': serializer.toJson<String>(feedback),
      'reviewedAt': serializer.toJson<DateTime>(reviewedAt),
    };
  }

  CachedReviewLog copyWith({
    String? id,
    String? cardId,
    int? confidenceLevel,
    int? rating,
    bool? hypercorrectionTriggered,
    String? feedback,
    DateTime? reviewedAt,
  }) => CachedReviewLog(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    confidenceLevel: confidenceLevel ?? this.confidenceLevel,
    rating: rating ?? this.rating,
    hypercorrectionTriggered:
        hypercorrectionTriggered ?? this.hypercorrectionTriggered,
    feedback: feedback ?? this.feedback,
    reviewedAt: reviewedAt ?? this.reviewedAt,
  );
  CachedReviewLog copyWithCompanion(CachedReviewLogsCompanion data) {
    return CachedReviewLog(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      confidenceLevel: data.confidenceLevel.present
          ? data.confidenceLevel.value
          : this.confidenceLevel,
      rating: data.rating.present ? data.rating.value : this.rating,
      hypercorrectionTriggered: data.hypercorrectionTriggered.present
          ? data.hypercorrectionTriggered.value
          : this.hypercorrectionTriggered,
      feedback: data.feedback.present ? data.feedback.value : this.feedback,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReviewLog(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('confidenceLevel: $confidenceLevel, ')
          ..write('rating: $rating, ')
          ..write('hypercorrectionTriggered: $hypercorrectionTriggered, ')
          ..write('feedback: $feedback, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cardId,
    confidenceLevel,
    rating,
    hypercorrectionTriggered,
    feedback,
    reviewedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReviewLog &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.confidenceLevel == this.confidenceLevel &&
          other.rating == this.rating &&
          other.hypercorrectionTriggered == this.hypercorrectionTriggered &&
          other.feedback == this.feedback &&
          other.reviewedAt == this.reviewedAt);
}

class CachedReviewLogsCompanion extends UpdateCompanion<CachedReviewLog> {
  final Value<String> id;
  final Value<String> cardId;
  final Value<int> confidenceLevel;
  final Value<int> rating;
  final Value<bool> hypercorrectionTriggered;
  final Value<String> feedback;
  final Value<DateTime> reviewedAt;
  final Value<int> rowid;
  const CachedReviewLogsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.confidenceLevel = const Value.absent(),
    this.rating = const Value.absent(),
    this.hypercorrectionTriggered = const Value.absent(),
    this.feedback = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReviewLogsCompanion.insert({
    required String id,
    required String cardId,
    required int confidenceLevel,
    required int rating,
    this.hypercorrectionTriggered = const Value.absent(),
    this.feedback = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cardId = Value(cardId),
       confidenceLevel = Value(confidenceLevel),
       rating = Value(rating);
  static Insertable<CachedReviewLog> custom({
    Expression<String>? id,
    Expression<String>? cardId,
    Expression<int>? confidenceLevel,
    Expression<int>? rating,
    Expression<bool>? hypercorrectionTriggered,
    Expression<String>? feedback,
    Expression<DateTime>? reviewedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (confidenceLevel != null) 'confidence_level': confidenceLevel,
      if (rating != null) 'rating': rating,
      if (hypercorrectionTriggered != null)
        'hypercorrection_triggered': hypercorrectionTriggered,
      if (feedback != null) 'feedback': feedback,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReviewLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? cardId,
    Value<int>? confidenceLevel,
    Value<int>? rating,
    Value<bool>? hypercorrectionTriggered,
    Value<String>? feedback,
    Value<DateTime>? reviewedAt,
    Value<int>? rowid,
  }) {
    return CachedReviewLogsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      confidenceLevel: confidenceLevel ?? this.confidenceLevel,
      rating: rating ?? this.rating,
      hypercorrectionTriggered:
          hypercorrectionTriggered ?? this.hypercorrectionTriggered,
      feedback: feedback ?? this.feedback,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (confidenceLevel.present) {
      map['confidence_level'] = Variable<int>(confidenceLevel.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (hypercorrectionTriggered.present) {
      map['hypercorrection_triggered'] = Variable<bool>(
        hypercorrectionTriggered.value,
      );
    }
    if (feedback.present) {
      map['feedback'] = Variable<String>(feedback.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReviewLogsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('confidenceLevel: $confidenceLevel, ')
          ..write('rating: $rating, ')
          ..write('hypercorrectionTriggered: $hypercorrectionTriggered, ')
          ..write('feedback: $feedback, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingSyncQueueTable extends PendingSyncQueue
    with TableInfo<$PendingSyncQueueTable, PendingSyncQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingSyncQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    operation,
    cardId,
    payloadJson,
    retryCount,
    lastError,
    nextRetryAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_sync_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingSyncQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingSyncQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingSyncQueueData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingSyncQueueTable createAlias(String alias) {
    return $PendingSyncQueueTable(attachedDatabase, alias);
  }
}

class PendingSyncQueueData extends DataClass
    implements Insertable<PendingSyncQueueData> {
  final int id;
  final String operation;
  final String cardId;
  final String payloadJson;
  final int retryCount;
  final String? lastError;
  final DateTime nextRetryAt;
  final DateTime createdAt;
  const PendingSyncQueueData({
    required this.id,
    required this.operation,
    required this.cardId,
    required this.payloadJson,
    required this.retryCount,
    this.lastError,
    required this.nextRetryAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['operation'] = Variable<String>(operation);
    map['card_id'] = Variable<String>(cardId);
    map['payload_json'] = Variable<String>(payloadJson);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingSyncQueueCompanion toCompanion(bool nullToAbsent) {
    return PendingSyncQueueCompanion(
      id: Value(id),
      operation: Value(operation),
      cardId: Value(cardId),
      payloadJson: Value(payloadJson),
      retryCount: Value(retryCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      nextRetryAt: Value(nextRetryAt),
      createdAt: Value(createdAt),
    );
  }

  factory PendingSyncQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingSyncQueueData(
      id: serializer.fromJson<int>(json['id']),
      operation: serializer.fromJson<String>(json['operation']),
      cardId: serializer.fromJson<String>(json['cardId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      nextRetryAt: serializer.fromJson<DateTime>(json['nextRetryAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'operation': serializer.toJson<String>(operation),
      'cardId': serializer.toJson<String>(cardId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'retryCount': serializer.toJson<int>(retryCount),
      'lastError': serializer.toJson<String?>(lastError),
      'nextRetryAt': serializer.toJson<DateTime>(nextRetryAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingSyncQueueData copyWith({
    int? id,
    String? operation,
    String? cardId,
    String? payloadJson,
    int? retryCount,
    Value<String?> lastError = const Value.absent(),
    DateTime? nextRetryAt,
    DateTime? createdAt,
  }) => PendingSyncQueueData(
    id: id ?? this.id,
    operation: operation ?? this.operation,
    cardId: cardId ?? this.cardId,
    payloadJson: payloadJson ?? this.payloadJson,
    retryCount: retryCount ?? this.retryCount,
    lastError: lastError.present ? lastError.value : this.lastError,
    nextRetryAt: nextRetryAt ?? this.nextRetryAt,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingSyncQueueData copyWithCompanion(PendingSyncQueueCompanion data) {
    return PendingSyncQueueData(
      id: data.id.present ? data.id.value : this.id,
      operation: data.operation.present ? data.operation.value : this.operation,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingSyncQueueData(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('cardId: $cardId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    operation,
    cardId,
    payloadJson,
    retryCount,
    lastError,
    nextRetryAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingSyncQueueData &&
          other.id == this.id &&
          other.operation == this.operation &&
          other.cardId == this.cardId &&
          other.payloadJson == this.payloadJson &&
          other.retryCount == this.retryCount &&
          other.lastError == this.lastError &&
          other.nextRetryAt == this.nextRetryAt &&
          other.createdAt == this.createdAt);
}

class PendingSyncQueueCompanion extends UpdateCompanion<PendingSyncQueueData> {
  final Value<int> id;
  final Value<String> operation;
  final Value<String> cardId;
  final Value<String> payloadJson;
  final Value<int> retryCount;
  final Value<String?> lastError;
  final Value<DateTime> nextRetryAt;
  final Value<DateTime> createdAt;
  const PendingSyncQueueCompanion({
    this.id = const Value.absent(),
    this.operation = const Value.absent(),
    this.cardId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PendingSyncQueueCompanion.insert({
    this.id = const Value.absent(),
    required String operation,
    required String cardId,
    required String payloadJson,
    this.retryCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : operation = Value(operation),
       cardId = Value(cardId),
       payloadJson = Value(payloadJson);
  static Insertable<PendingSyncQueueData> custom({
    Expression<int>? id,
    Expression<String>? operation,
    Expression<String>? cardId,
    Expression<String>? payloadJson,
    Expression<int>? retryCount,
    Expression<String>? lastError,
    Expression<DateTime>? nextRetryAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operation != null) 'operation': operation,
      if (cardId != null) 'card_id': cardId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (retryCount != null) 'retry_count': retryCount,
      if (lastError != null) 'last_error': lastError,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PendingSyncQueueCompanion copyWith({
    Value<int>? id,
    Value<String>? operation,
    Value<String>? cardId,
    Value<String>? payloadJson,
    Value<int>? retryCount,
    Value<String?>? lastError,
    Value<DateTime>? nextRetryAt,
    Value<DateTime>? createdAt,
  }) {
    return PendingSyncQueueCompanion(
      id: id ?? this.id,
      operation: operation ?? this.operation,
      cardId: cardId ?? this.cardId,
      payloadJson: payloadJson ?? this.payloadJson,
      retryCount: retryCount ?? this.retryCount,
      lastError: lastError ?? this.lastError,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingSyncQueueCompanion(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('cardId: $cardId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('lastError: $lastError, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $LocalNotebookFoldersTable extends LocalNotebookFolders
    with TableInfo<$LocalNotebookFoldersTable, LocalNotebookFolder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNotebookFoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectAreaMeta = const VerificationMeta(
    'subjectArea',
  );
  @override
  late final GeneratedColumn<String> subjectArea = GeneratedColumn<String>(
    'subject_area',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('interdisciplinary'),
  );
  static const VerificationMeta _coverColorMeta = const VerificationMeta(
    'coverColor',
  );
  @override
  late final GeneratedColumn<String> coverColor = GeneratedColumn<String>(
    'cover_color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#3B82C4'),
  );
  static const VerificationMeta _includeInFlashcardsMeta =
      const VerificationMeta('includeInFlashcards');
  @override
  late final GeneratedColumn<bool> includeInFlashcards = GeneratedColumn<bool>(
    'include_in_flashcards',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_in_flashcards" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    subjectArea,
    coverColor,
    includeInFlashcards,
    sortOrder,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_notebook_folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNotebookFolder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('subject_area')) {
      context.handle(
        _subjectAreaMeta,
        subjectArea.isAcceptableOrUnknown(
          data['subject_area']!,
          _subjectAreaMeta,
        ),
      );
    }
    if (data.containsKey('cover_color')) {
      context.handle(
        _coverColorMeta,
        coverColor.isAcceptableOrUnknown(data['cover_color']!, _coverColorMeta),
      );
    }
    if (data.containsKey('include_in_flashcards')) {
      context.handle(
        _includeInFlashcardsMeta,
        includeInFlashcards.isAcceptableOrUnknown(
          data['include_in_flashcards']!,
          _includeInFlashcardsMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNotebookFolder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNotebookFolder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      subjectArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_area'],
      )!,
      coverColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_color'],
      )!,
      includeInFlashcards: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_in_flashcards'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalNotebookFoldersTable createAlias(String alias) {
    return $LocalNotebookFoldersTable(attachedDatabase, alias);
  }
}

class LocalNotebookFolder extends DataClass
    implements Insertable<LocalNotebookFolder> {
  final String id;
  final String name;
  final String subjectArea;
  final String coverColor;
  final bool includeInFlashcards;
  final int sortOrder;
  final String createdAt;
  final String updatedAt;
  const LocalNotebookFolder({
    required this.id,
    required this.name,
    required this.subjectArea,
    required this.coverColor,
    required this.includeInFlashcards,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['subject_area'] = Variable<String>(subjectArea);
    map['cover_color'] = Variable<String>(coverColor);
    map['include_in_flashcards'] = Variable<bool>(includeInFlashcards);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  LocalNotebookFoldersCompanion toCompanion(bool nullToAbsent) {
    return LocalNotebookFoldersCompanion(
      id: Value(id),
      name: Value(name),
      subjectArea: Value(subjectArea),
      coverColor: Value(coverColor),
      includeInFlashcards: Value(includeInFlashcards),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalNotebookFolder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNotebookFolder(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      subjectArea: serializer.fromJson<String>(json['subjectArea']),
      coverColor: serializer.fromJson<String>(json['coverColor']),
      includeInFlashcards: serializer.fromJson<bool>(
        json['includeInFlashcards'],
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'subjectArea': serializer.toJson<String>(subjectArea),
      'coverColor': serializer.toJson<String>(coverColor),
      'includeInFlashcards': serializer.toJson<bool>(includeInFlashcards),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  LocalNotebookFolder copyWith({
    String? id,
    String? name,
    String? subjectArea,
    String? coverColor,
    bool? includeInFlashcards,
    int? sortOrder,
    String? createdAt,
    String? updatedAt,
  }) => LocalNotebookFolder(
    id: id ?? this.id,
    name: name ?? this.name,
    subjectArea: subjectArea ?? this.subjectArea,
    coverColor: coverColor ?? this.coverColor,
    includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalNotebookFolder copyWithCompanion(LocalNotebookFoldersCompanion data) {
    return LocalNotebookFolder(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      subjectArea: data.subjectArea.present
          ? data.subjectArea.value
          : this.subjectArea,
      coverColor: data.coverColor.present
          ? data.coverColor.value
          : this.coverColor,
      includeInFlashcards: data.includeInFlashcards.present
          ? data.includeInFlashcards.value
          : this.includeInFlashcards,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebookFolder(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('coverColor: $coverColor, ')
          ..write('includeInFlashcards: $includeInFlashcards, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    subjectArea,
    coverColor,
    includeInFlashcards,
    sortOrder,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNotebookFolder &&
          other.id == this.id &&
          other.name == this.name &&
          other.subjectArea == this.subjectArea &&
          other.coverColor == this.coverColor &&
          other.includeInFlashcards == this.includeInFlashcards &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LocalNotebookFoldersCompanion
    extends UpdateCompanion<LocalNotebookFolder> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> subjectArea;
  final Value<String> coverColor;
  final Value<bool> includeInFlashcards;
  final Value<int> sortOrder;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const LocalNotebookFoldersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.subjectArea = const Value.absent(),
    this.coverColor = const Value.absent(),
    this.includeInFlashcards = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalNotebookFoldersCompanion.insert({
    required String id,
    required String name,
    this.subjectArea = const Value.absent(),
    this.coverColor = const Value.absent(),
    this.includeInFlashcards = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<LocalNotebookFolder> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? subjectArea,
    Expression<String>? coverColor,
    Expression<bool>? includeInFlashcards,
    Expression<int>? sortOrder,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (subjectArea != null) 'subject_area': subjectArea,
      if (coverColor != null) 'cover_color': coverColor,
      if (includeInFlashcards != null)
        'include_in_flashcards': includeInFlashcards,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalNotebookFoldersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? subjectArea,
    Value<String>? coverColor,
    Value<bool>? includeInFlashcards,
    Value<int>? sortOrder,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalNotebookFoldersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      subjectArea: subjectArea ?? this.subjectArea,
      coverColor: coverColor ?? this.coverColor,
      includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (subjectArea.present) {
      map['subject_area'] = Variable<String>(subjectArea.value);
    }
    if (coverColor.present) {
      map['cover_color'] = Variable<String>(coverColor.value);
    }
    if (includeInFlashcards.present) {
      map['include_in_flashcards'] = Variable<bool>(includeInFlashcards.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebookFoldersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('coverColor: $coverColor, ')
          ..write('includeInFlashcards: $includeInFlashcards, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalNotebooksTable extends LocalNotebooks
    with TableInfo<$LocalNotebooksTable, LocalNotebook> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNotebooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectAreaMeta = const VerificationMeta(
    'subjectArea',
  );
  @override
  late final GeneratedColumn<String> subjectArea = GeneratedColumn<String>(
    'subject_area',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('es'),
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('kandly_native'),
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folderNameMeta = const VerificationMeta(
    'folderName',
  );
  @override
  late final GeneratedColumn<String> folderName = GeneratedColumn<String>(
    'folder_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _coverColorMeta = const VerificationMeta(
    'coverColor',
  );
  @override
  late final GeneratedColumn<String> coverColor = GeneratedColumn<String>(
    'cover_color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('#E65C00'),
  );
  static const VerificationMeta _coverStyleMeta = const VerificationMeta(
    'coverStyle',
  );
  @override
  late final GeneratedColumn<String> coverStyle = GeneratedColumn<String>(
    'cover_style',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('classic'),
  );
  static const VerificationMeta _includeInFlashcardsMeta =
      const VerificationMeta('includeInFlashcards');
  @override
  late final GeneratedColumn<bool> includeInFlashcards = GeneratedColumn<bool>(
    'include_in_flashcards',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_in_flashcards" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _structuredDocMarkdownMeta =
      const VerificationMeta('structuredDocMarkdown');
  @override
  late final GeneratedColumn<String> structuredDocMarkdown =
      GeneratedColumn<String>(
        'structured_doc_markdown',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _defaultTemplateMeta = const VerificationMeta(
    'defaultTemplate',
  );
  @override
  late final GeneratedColumn<String> defaultTemplate = GeneratedColumn<String>(
    'default_template',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dot_grid'),
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _latestOpSeqMeta = const VerificationMeta(
    'latestOpSeq',
  );
  @override
  late final GeneratedColumn<int> latestOpSeq = GeneratedColumn<int>(
    'latest_op_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    subjectArea,
    language,
    sourceType,
    folderId,
    folderName,
    coverColor,
    coverStyle,
    includeInFlashcards,
    structuredDocMarkdown,
    defaultTemplate,
    pageCount,
    latestOpSeq,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_notebooks';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNotebook> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subject_area')) {
      context.handle(
        _subjectAreaMeta,
        subjectArea.isAcceptableOrUnknown(
          data['subject_area']!,
          _subjectAreaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subjectAreaMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('folder_name')) {
      context.handle(
        _folderNameMeta,
        folderName.isAcceptableOrUnknown(data['folder_name']!, _folderNameMeta),
      );
    }
    if (data.containsKey('cover_color')) {
      context.handle(
        _coverColorMeta,
        coverColor.isAcceptableOrUnknown(data['cover_color']!, _coverColorMeta),
      );
    }
    if (data.containsKey('cover_style')) {
      context.handle(
        _coverStyleMeta,
        coverStyle.isAcceptableOrUnknown(data['cover_style']!, _coverStyleMeta),
      );
    }
    if (data.containsKey('include_in_flashcards')) {
      context.handle(
        _includeInFlashcardsMeta,
        includeInFlashcards.isAcceptableOrUnknown(
          data['include_in_flashcards']!,
          _includeInFlashcardsMeta,
        ),
      );
    }
    if (data.containsKey('structured_doc_markdown')) {
      context.handle(
        _structuredDocMarkdownMeta,
        structuredDocMarkdown.isAcceptableOrUnknown(
          data['structured_doc_markdown']!,
          _structuredDocMarkdownMeta,
        ),
      );
    }
    if (data.containsKey('default_template')) {
      context.handle(
        _defaultTemplateMeta,
        defaultTemplate.isAcceptableOrUnknown(
          data['default_template']!,
          _defaultTemplateMeta,
        ),
      );
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('latest_op_seq')) {
      context.handle(
        _latestOpSeqMeta,
        latestOpSeq.isAcceptableOrUnknown(
          data['latest_op_seq']!,
          _latestOpSeqMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNotebook map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNotebook(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subjectArea: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject_area'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      ),
      folderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_name'],
      )!,
      coverColor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_color'],
      )!,
      coverStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_style'],
      )!,
      includeInFlashcards: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_in_flashcards'],
      )!,
      structuredDocMarkdown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}structured_doc_markdown'],
      )!,
      defaultTemplate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_template'],
      )!,
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      )!,
      latestOpSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latest_op_seq'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalNotebooksTable createAlias(String alias) {
    return $LocalNotebooksTable(attachedDatabase, alias);
  }
}

class LocalNotebook extends DataClass implements Insertable<LocalNotebook> {
  final String id;
  final String title;
  final String subjectArea;
  final String language;
  final String sourceType;
  final String? folderId;
  final String folderName;
  final String coverColor;
  final String coverStyle;
  final bool includeInFlashcards;
  final String structuredDocMarkdown;
  final String defaultTemplate;
  final int pageCount;
  final int latestOpSeq;
  final String updatedAt;
  const LocalNotebook({
    required this.id,
    required this.title,
    required this.subjectArea,
    required this.language,
    required this.sourceType,
    this.folderId,
    required this.folderName,
    required this.coverColor,
    required this.coverStyle,
    required this.includeInFlashcards,
    required this.structuredDocMarkdown,
    required this.defaultTemplate,
    required this.pageCount,
    required this.latestOpSeq,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['subject_area'] = Variable<String>(subjectArea);
    map['language'] = Variable<String>(language);
    map['source_type'] = Variable<String>(sourceType);
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<String>(folderId);
    }
    map['folder_name'] = Variable<String>(folderName);
    map['cover_color'] = Variable<String>(coverColor);
    map['cover_style'] = Variable<String>(coverStyle);
    map['include_in_flashcards'] = Variable<bool>(includeInFlashcards);
    map['structured_doc_markdown'] = Variable<String>(structuredDocMarkdown);
    map['default_template'] = Variable<String>(defaultTemplate);
    map['page_count'] = Variable<int>(pageCount);
    map['latest_op_seq'] = Variable<int>(latestOpSeq);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  LocalNotebooksCompanion toCompanion(bool nullToAbsent) {
    return LocalNotebooksCompanion(
      id: Value(id),
      title: Value(title),
      subjectArea: Value(subjectArea),
      language: Value(language),
      sourceType: Value(sourceType),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
      folderName: Value(folderName),
      coverColor: Value(coverColor),
      coverStyle: Value(coverStyle),
      includeInFlashcards: Value(includeInFlashcards),
      structuredDocMarkdown: Value(structuredDocMarkdown),
      defaultTemplate: Value(defaultTemplate),
      pageCount: Value(pageCount),
      latestOpSeq: Value(latestOpSeq),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalNotebook.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNotebook(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      subjectArea: serializer.fromJson<String>(json['subjectArea']),
      language: serializer.fromJson<String>(json['language']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      folderId: serializer.fromJson<String?>(json['folderId']),
      folderName: serializer.fromJson<String>(json['folderName']),
      coverColor: serializer.fromJson<String>(json['coverColor']),
      coverStyle: serializer.fromJson<String>(json['coverStyle']),
      includeInFlashcards: serializer.fromJson<bool>(
        json['includeInFlashcards'],
      ),
      structuredDocMarkdown: serializer.fromJson<String>(
        json['structuredDocMarkdown'],
      ),
      defaultTemplate: serializer.fromJson<String>(json['defaultTemplate']),
      pageCount: serializer.fromJson<int>(json['pageCount']),
      latestOpSeq: serializer.fromJson<int>(json['latestOpSeq']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'subjectArea': serializer.toJson<String>(subjectArea),
      'language': serializer.toJson<String>(language),
      'sourceType': serializer.toJson<String>(sourceType),
      'folderId': serializer.toJson<String?>(folderId),
      'folderName': serializer.toJson<String>(folderName),
      'coverColor': serializer.toJson<String>(coverColor),
      'coverStyle': serializer.toJson<String>(coverStyle),
      'includeInFlashcards': serializer.toJson<bool>(includeInFlashcards),
      'structuredDocMarkdown': serializer.toJson<String>(structuredDocMarkdown),
      'defaultTemplate': serializer.toJson<String>(defaultTemplate),
      'pageCount': serializer.toJson<int>(pageCount),
      'latestOpSeq': serializer.toJson<int>(latestOpSeq),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  LocalNotebook copyWith({
    String? id,
    String? title,
    String? subjectArea,
    String? language,
    String? sourceType,
    Value<String?> folderId = const Value.absent(),
    String? folderName,
    String? coverColor,
    String? coverStyle,
    bool? includeInFlashcards,
    String? structuredDocMarkdown,
    String? defaultTemplate,
    int? pageCount,
    int? latestOpSeq,
    String? updatedAt,
  }) => LocalNotebook(
    id: id ?? this.id,
    title: title ?? this.title,
    subjectArea: subjectArea ?? this.subjectArea,
    language: language ?? this.language,
    sourceType: sourceType ?? this.sourceType,
    folderId: folderId.present ? folderId.value : this.folderId,
    folderName: folderName ?? this.folderName,
    coverColor: coverColor ?? this.coverColor,
    coverStyle: coverStyle ?? this.coverStyle,
    includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
    structuredDocMarkdown: structuredDocMarkdown ?? this.structuredDocMarkdown,
    defaultTemplate: defaultTemplate ?? this.defaultTemplate,
    pageCount: pageCount ?? this.pageCount,
    latestOpSeq: latestOpSeq ?? this.latestOpSeq,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalNotebook copyWithCompanion(LocalNotebooksCompanion data) {
    return LocalNotebook(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      subjectArea: data.subjectArea.present
          ? data.subjectArea.value
          : this.subjectArea,
      language: data.language.present ? data.language.value : this.language,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      folderName: data.folderName.present
          ? data.folderName.value
          : this.folderName,
      coverColor: data.coverColor.present
          ? data.coverColor.value
          : this.coverColor,
      coverStyle: data.coverStyle.present
          ? data.coverStyle.value
          : this.coverStyle,
      includeInFlashcards: data.includeInFlashcards.present
          ? data.includeInFlashcards.value
          : this.includeInFlashcards,
      structuredDocMarkdown: data.structuredDocMarkdown.present
          ? data.structuredDocMarkdown.value
          : this.structuredDocMarkdown,
      defaultTemplate: data.defaultTemplate.present
          ? data.defaultTemplate.value
          : this.defaultTemplate,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      latestOpSeq: data.latestOpSeq.present
          ? data.latestOpSeq.value
          : this.latestOpSeq,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebook(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('language: $language, ')
          ..write('sourceType: $sourceType, ')
          ..write('folderId: $folderId, ')
          ..write('folderName: $folderName, ')
          ..write('coverColor: $coverColor, ')
          ..write('coverStyle: $coverStyle, ')
          ..write('includeInFlashcards: $includeInFlashcards, ')
          ..write('structuredDocMarkdown: $structuredDocMarkdown, ')
          ..write('defaultTemplate: $defaultTemplate, ')
          ..write('pageCount: $pageCount, ')
          ..write('latestOpSeq: $latestOpSeq, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subjectArea,
    language,
    sourceType,
    folderId,
    folderName,
    coverColor,
    coverStyle,
    includeInFlashcards,
    structuredDocMarkdown,
    defaultTemplate,
    pageCount,
    latestOpSeq,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNotebook &&
          other.id == this.id &&
          other.title == this.title &&
          other.subjectArea == this.subjectArea &&
          other.language == this.language &&
          other.sourceType == this.sourceType &&
          other.folderId == this.folderId &&
          other.folderName == this.folderName &&
          other.coverColor == this.coverColor &&
          other.coverStyle == this.coverStyle &&
          other.includeInFlashcards == this.includeInFlashcards &&
          other.structuredDocMarkdown == this.structuredDocMarkdown &&
          other.defaultTemplate == this.defaultTemplate &&
          other.pageCount == this.pageCount &&
          other.latestOpSeq == this.latestOpSeq &&
          other.updatedAt == this.updatedAt);
}

class LocalNotebooksCompanion extends UpdateCompanion<LocalNotebook> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> subjectArea;
  final Value<String> language;
  final Value<String> sourceType;
  final Value<String?> folderId;
  final Value<String> folderName;
  final Value<String> coverColor;
  final Value<String> coverStyle;
  final Value<bool> includeInFlashcards;
  final Value<String> structuredDocMarkdown;
  final Value<String> defaultTemplate;
  final Value<int> pageCount;
  final Value<int> latestOpSeq;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const LocalNotebooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.subjectArea = const Value.absent(),
    this.language = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.folderId = const Value.absent(),
    this.folderName = const Value.absent(),
    this.coverColor = const Value.absent(),
    this.coverStyle = const Value.absent(),
    this.includeInFlashcards = const Value.absent(),
    this.structuredDocMarkdown = const Value.absent(),
    this.defaultTemplate = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.latestOpSeq = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalNotebooksCompanion.insert({
    required String id,
    required String title,
    required String subjectArea,
    this.language = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.folderId = const Value.absent(),
    this.folderName = const Value.absent(),
    this.coverColor = const Value.absent(),
    this.coverStyle = const Value.absent(),
    this.includeInFlashcards = const Value.absent(),
    this.structuredDocMarkdown = const Value.absent(),
    this.defaultTemplate = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.latestOpSeq = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       subjectArea = Value(subjectArea);
  static Insertable<LocalNotebook> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? subjectArea,
    Expression<String>? language,
    Expression<String>? sourceType,
    Expression<String>? folderId,
    Expression<String>? folderName,
    Expression<String>? coverColor,
    Expression<String>? coverStyle,
    Expression<bool>? includeInFlashcards,
    Expression<String>? structuredDocMarkdown,
    Expression<String>? defaultTemplate,
    Expression<int>? pageCount,
    Expression<int>? latestOpSeq,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (subjectArea != null) 'subject_area': subjectArea,
      if (language != null) 'language': language,
      if (sourceType != null) 'source_type': sourceType,
      if (folderId != null) 'folder_id': folderId,
      if (folderName != null) 'folder_name': folderName,
      if (coverColor != null) 'cover_color': coverColor,
      if (coverStyle != null) 'cover_style': coverStyle,
      if (includeInFlashcards != null)
        'include_in_flashcards': includeInFlashcards,
      if (structuredDocMarkdown != null)
        'structured_doc_markdown': structuredDocMarkdown,
      if (defaultTemplate != null) 'default_template': defaultTemplate,
      if (pageCount != null) 'page_count': pageCount,
      if (latestOpSeq != null) 'latest_op_seq': latestOpSeq,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalNotebooksCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? subjectArea,
    Value<String>? language,
    Value<String>? sourceType,
    Value<String?>? folderId,
    Value<String>? folderName,
    Value<String>? coverColor,
    Value<String>? coverStyle,
    Value<bool>? includeInFlashcards,
    Value<String>? structuredDocMarkdown,
    Value<String>? defaultTemplate,
    Value<int>? pageCount,
    Value<int>? latestOpSeq,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalNotebooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      subjectArea: subjectArea ?? this.subjectArea,
      language: language ?? this.language,
      sourceType: sourceType ?? this.sourceType,
      folderId: folderId ?? this.folderId,
      folderName: folderName ?? this.folderName,
      coverColor: coverColor ?? this.coverColor,
      coverStyle: coverStyle ?? this.coverStyle,
      includeInFlashcards: includeInFlashcards ?? this.includeInFlashcards,
      structuredDocMarkdown:
          structuredDocMarkdown ?? this.structuredDocMarkdown,
      defaultTemplate: defaultTemplate ?? this.defaultTemplate,
      pageCount: pageCount ?? this.pageCount,
      latestOpSeq: latestOpSeq ?? this.latestOpSeq,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subjectArea.present) {
      map['subject_area'] = Variable<String>(subjectArea.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (folderName.present) {
      map['folder_name'] = Variable<String>(folderName.value);
    }
    if (coverColor.present) {
      map['cover_color'] = Variable<String>(coverColor.value);
    }
    if (coverStyle.present) {
      map['cover_style'] = Variable<String>(coverStyle.value);
    }
    if (includeInFlashcards.present) {
      map['include_in_flashcards'] = Variable<bool>(includeInFlashcards.value);
    }
    if (structuredDocMarkdown.present) {
      map['structured_doc_markdown'] = Variable<String>(
        structuredDocMarkdown.value,
      );
    }
    if (defaultTemplate.present) {
      map['default_template'] = Variable<String>(defaultTemplate.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (latestOpSeq.present) {
      map['latest_op_seq'] = Variable<int>(latestOpSeq.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subjectArea: $subjectArea, ')
          ..write('language: $language, ')
          ..write('sourceType: $sourceType, ')
          ..write('folderId: $folderId, ')
          ..write('folderName: $folderName, ')
          ..write('coverColor: $coverColor, ')
          ..write('coverStyle: $coverStyle, ')
          ..write('includeInFlashcards: $includeInFlashcards, ')
          ..write('structuredDocMarkdown: $structuredDocMarkdown, ')
          ..write('defaultTemplate: $defaultTemplate, ')
          ..write('pageCount: $pageCount, ')
          ..write('latestOpSeq: $latestOpSeq, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalNotebookPagesTable extends LocalNotebookPages
    with TableInfo<$LocalNotebookPagesTable, LocalNotebookPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNotebookPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notebookIdMeta = const VerificationMeta(
    'notebookId',
  );
  @override
  late final GeneratedColumn<String> notebookId = GeneratedColumn<String>(
    'notebook_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIndexMeta = const VerificationMeta(
    'pageIndex',
  );
  @override
  late final GeneratedColumn<int> pageIndex = GeneratedColumn<int>(
    'page_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orientationMeta = const VerificationMeta(
    'orientation',
  );
  @override
  late final GeneratedColumn<String> orientation = GeneratedColumn<String>(
    'orientation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('portrait'),
  );
  static const VerificationMeta _templateMeta = const VerificationMeta(
    'template',
  );
  @override
  late final GeneratedColumn<String> template = GeneratedColumn<String>(
    'template',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('dot_grid'),
  );
  static const VerificationMeta _isBookmarkedMeta = const VerificationMeta(
    'isBookmarked',
  );
  @override
  late final GeneratedColumn<bool> isBookmarked = GeneratedColumn<bool>(
    'is_bookmarked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_bookmarked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pdfAssetPathMeta = const VerificationMeta(
    'pdfAssetPath',
  );
  @override
  late final GeneratedColumn<String> pdfAssetPath = GeneratedColumn<String>(
    'pdf_asset_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pdfPageIndexMeta = const VerificationMeta(
    'pdfPageIndex',
  );
  @override
  late final GeneratedColumn<int> pdfPageIndex = GeneratedColumn<int>(
    'pdf_page_index',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioAssetPathMeta = const VerificationMeta(
    'audioAssetPath',
  );
  @override
  late final GeneratedColumn<String> audioAssetPath = GeneratedColumn<String>(
    'audio_asset_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioDurationMsMeta = const VerificationMeta(
    'audioDurationMs',
  );
  @override
  late final GeneratedColumn<int> audioDurationMs = GeneratedColumn<int>(
    'audio_duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ocrMarkdownMeta = const VerificationMeta(
    'ocrMarkdown',
  );
  @override
  late final GeneratedColumn<String> ocrMarkdown = GeneratedColumn<String>(
    'ocr_markdown',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _structuredDocMarkdownMeta =
      const VerificationMeta('structuredDocMarkdown');
  @override
  late final GeneratedColumn<String> structuredDocMarkdown =
      GeneratedColumn<String>(
        'structured_doc_markdown',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _strokesJsonMeta = const VerificationMeta(
    'strokesJson',
  );
  @override
  late final GeneratedColumn<String> strokesJson = GeneratedColumn<String>(
    'strokes_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _objectsJsonMeta = const VerificationMeta(
    'objectsJson',
  );
  @override
  late final GeneratedColumn<String> objectsJson = GeneratedColumn<String>(
    'objects_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    notebookId,
    pageIndex,
    orientation,
    template,
    isBookmarked,
    pdfAssetPath,
    pdfPageIndex,
    audioAssetPath,
    audioDurationMs,
    ocrMarkdown,
    structuredDocMarkdown,
    strokesJson,
    objectsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_notebook_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalNotebookPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('notebook_id')) {
      context.handle(
        _notebookIdMeta,
        notebookId.isAcceptableOrUnknown(data['notebook_id']!, _notebookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_notebookIdMeta);
    }
    if (data.containsKey('page_index')) {
      context.handle(
        _pageIndexMeta,
        pageIndex.isAcceptableOrUnknown(data['page_index']!, _pageIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIndexMeta);
    }
    if (data.containsKey('orientation')) {
      context.handle(
        _orientationMeta,
        orientation.isAcceptableOrUnknown(
          data['orientation']!,
          _orientationMeta,
        ),
      );
    }
    if (data.containsKey('template')) {
      context.handle(
        _templateMeta,
        template.isAcceptableOrUnknown(data['template']!, _templateMeta),
      );
    }
    if (data.containsKey('is_bookmarked')) {
      context.handle(
        _isBookmarkedMeta,
        isBookmarked.isAcceptableOrUnknown(
          data['is_bookmarked']!,
          _isBookmarkedMeta,
        ),
      );
    }
    if (data.containsKey('pdf_asset_path')) {
      context.handle(
        _pdfAssetPathMeta,
        pdfAssetPath.isAcceptableOrUnknown(
          data['pdf_asset_path']!,
          _pdfAssetPathMeta,
        ),
      );
    }
    if (data.containsKey('pdf_page_index')) {
      context.handle(
        _pdfPageIndexMeta,
        pdfPageIndex.isAcceptableOrUnknown(
          data['pdf_page_index']!,
          _pdfPageIndexMeta,
        ),
      );
    }
    if (data.containsKey('audio_asset_path')) {
      context.handle(
        _audioAssetPathMeta,
        audioAssetPath.isAcceptableOrUnknown(
          data['audio_asset_path']!,
          _audioAssetPathMeta,
        ),
      );
    }
    if (data.containsKey('audio_duration_ms')) {
      context.handle(
        _audioDurationMsMeta,
        audioDurationMs.isAcceptableOrUnknown(
          data['audio_duration_ms']!,
          _audioDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('ocr_markdown')) {
      context.handle(
        _ocrMarkdownMeta,
        ocrMarkdown.isAcceptableOrUnknown(
          data['ocr_markdown']!,
          _ocrMarkdownMeta,
        ),
      );
    }
    if (data.containsKey('structured_doc_markdown')) {
      context.handle(
        _structuredDocMarkdownMeta,
        structuredDocMarkdown.isAcceptableOrUnknown(
          data['structured_doc_markdown']!,
          _structuredDocMarkdownMeta,
        ),
      );
    }
    if (data.containsKey('strokes_json')) {
      context.handle(
        _strokesJsonMeta,
        strokesJson.isAcceptableOrUnknown(
          data['strokes_json']!,
          _strokesJsonMeta,
        ),
      );
    }
    if (data.containsKey('objects_json')) {
      context.handle(
        _objectsJsonMeta,
        objectsJson.isAcceptableOrUnknown(
          data['objects_json']!,
          _objectsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNotebookPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNotebookPage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      notebookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notebook_id'],
      )!,
      pageIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_index'],
      )!,
      orientation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orientation'],
      )!,
      template: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template'],
      )!,
      isBookmarked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_bookmarked'],
      )!,
      pdfAssetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pdf_asset_path'],
      ),
      pdfPageIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pdf_page_index'],
      ),
      audioAssetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_asset_path'],
      ),
      audioDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}audio_duration_ms'],
      )!,
      ocrMarkdown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_markdown'],
      )!,
      structuredDocMarkdown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}structured_doc_markdown'],
      )!,
      strokesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strokes_json'],
      )!,
      objectsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}objects_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalNotebookPagesTable createAlias(String alias) {
    return $LocalNotebookPagesTable(attachedDatabase, alias);
  }
}

class LocalNotebookPage extends DataClass
    implements Insertable<LocalNotebookPage> {
  final String id;
  final String notebookId;
  final int pageIndex;
  final String orientation;
  final String template;
  final bool isBookmarked;
  final String? pdfAssetPath;
  final int? pdfPageIndex;
  final String? audioAssetPath;
  final int audioDurationMs;
  final String ocrMarkdown;
  final String structuredDocMarkdown;
  final String strokesJson;
  final String objectsJson;
  final String updatedAt;
  const LocalNotebookPage({
    required this.id,
    required this.notebookId,
    required this.pageIndex,
    required this.orientation,
    required this.template,
    required this.isBookmarked,
    this.pdfAssetPath,
    this.pdfPageIndex,
    this.audioAssetPath,
    required this.audioDurationMs,
    required this.ocrMarkdown,
    required this.structuredDocMarkdown,
    required this.strokesJson,
    required this.objectsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['notebook_id'] = Variable<String>(notebookId);
    map['page_index'] = Variable<int>(pageIndex);
    map['orientation'] = Variable<String>(orientation);
    map['template'] = Variable<String>(template);
    map['is_bookmarked'] = Variable<bool>(isBookmarked);
    if (!nullToAbsent || pdfAssetPath != null) {
      map['pdf_asset_path'] = Variable<String>(pdfAssetPath);
    }
    if (!nullToAbsent || pdfPageIndex != null) {
      map['pdf_page_index'] = Variable<int>(pdfPageIndex);
    }
    if (!nullToAbsent || audioAssetPath != null) {
      map['audio_asset_path'] = Variable<String>(audioAssetPath);
    }
    map['audio_duration_ms'] = Variable<int>(audioDurationMs);
    map['ocr_markdown'] = Variable<String>(ocrMarkdown);
    map['structured_doc_markdown'] = Variable<String>(structuredDocMarkdown);
    map['strokes_json'] = Variable<String>(strokesJson);
    map['objects_json'] = Variable<String>(objectsJson);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  LocalNotebookPagesCompanion toCompanion(bool nullToAbsent) {
    return LocalNotebookPagesCompanion(
      id: Value(id),
      notebookId: Value(notebookId),
      pageIndex: Value(pageIndex),
      orientation: Value(orientation),
      template: Value(template),
      isBookmarked: Value(isBookmarked),
      pdfAssetPath: pdfAssetPath == null && nullToAbsent
          ? const Value.absent()
          : Value(pdfAssetPath),
      pdfPageIndex: pdfPageIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(pdfPageIndex),
      audioAssetPath: audioAssetPath == null && nullToAbsent
          ? const Value.absent()
          : Value(audioAssetPath),
      audioDurationMs: Value(audioDurationMs),
      ocrMarkdown: Value(ocrMarkdown),
      structuredDocMarkdown: Value(structuredDocMarkdown),
      strokesJson: Value(strokesJson),
      objectsJson: Value(objectsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalNotebookPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNotebookPage(
      id: serializer.fromJson<String>(json['id']),
      notebookId: serializer.fromJson<String>(json['notebookId']),
      pageIndex: serializer.fromJson<int>(json['pageIndex']),
      orientation: serializer.fromJson<String>(json['orientation']),
      template: serializer.fromJson<String>(json['template']),
      isBookmarked: serializer.fromJson<bool>(json['isBookmarked']),
      pdfAssetPath: serializer.fromJson<String?>(json['pdfAssetPath']),
      pdfPageIndex: serializer.fromJson<int?>(json['pdfPageIndex']),
      audioAssetPath: serializer.fromJson<String?>(json['audioAssetPath']),
      audioDurationMs: serializer.fromJson<int>(json['audioDurationMs']),
      ocrMarkdown: serializer.fromJson<String>(json['ocrMarkdown']),
      structuredDocMarkdown: serializer.fromJson<String>(
        json['structuredDocMarkdown'],
      ),
      strokesJson: serializer.fromJson<String>(json['strokesJson']),
      objectsJson: serializer.fromJson<String>(json['objectsJson']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'notebookId': serializer.toJson<String>(notebookId),
      'pageIndex': serializer.toJson<int>(pageIndex),
      'orientation': serializer.toJson<String>(orientation),
      'template': serializer.toJson<String>(template),
      'isBookmarked': serializer.toJson<bool>(isBookmarked),
      'pdfAssetPath': serializer.toJson<String?>(pdfAssetPath),
      'pdfPageIndex': serializer.toJson<int?>(pdfPageIndex),
      'audioAssetPath': serializer.toJson<String?>(audioAssetPath),
      'audioDurationMs': serializer.toJson<int>(audioDurationMs),
      'ocrMarkdown': serializer.toJson<String>(ocrMarkdown),
      'structuredDocMarkdown': serializer.toJson<String>(structuredDocMarkdown),
      'strokesJson': serializer.toJson<String>(strokesJson),
      'objectsJson': serializer.toJson<String>(objectsJson),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  LocalNotebookPage copyWith({
    String? id,
    String? notebookId,
    int? pageIndex,
    String? orientation,
    String? template,
    bool? isBookmarked,
    Value<String?> pdfAssetPath = const Value.absent(),
    Value<int?> pdfPageIndex = const Value.absent(),
    Value<String?> audioAssetPath = const Value.absent(),
    int? audioDurationMs,
    String? ocrMarkdown,
    String? structuredDocMarkdown,
    String? strokesJson,
    String? objectsJson,
    String? updatedAt,
  }) => LocalNotebookPage(
    id: id ?? this.id,
    notebookId: notebookId ?? this.notebookId,
    pageIndex: pageIndex ?? this.pageIndex,
    orientation: orientation ?? this.orientation,
    template: template ?? this.template,
    isBookmarked: isBookmarked ?? this.isBookmarked,
    pdfAssetPath: pdfAssetPath.present ? pdfAssetPath.value : this.pdfAssetPath,
    pdfPageIndex: pdfPageIndex.present ? pdfPageIndex.value : this.pdfPageIndex,
    audioAssetPath: audioAssetPath.present
        ? audioAssetPath.value
        : this.audioAssetPath,
    audioDurationMs: audioDurationMs ?? this.audioDurationMs,
    ocrMarkdown: ocrMarkdown ?? this.ocrMarkdown,
    structuredDocMarkdown: structuredDocMarkdown ?? this.structuredDocMarkdown,
    strokesJson: strokesJson ?? this.strokesJson,
    objectsJson: objectsJson ?? this.objectsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalNotebookPage copyWithCompanion(LocalNotebookPagesCompanion data) {
    return LocalNotebookPage(
      id: data.id.present ? data.id.value : this.id,
      notebookId: data.notebookId.present
          ? data.notebookId.value
          : this.notebookId,
      pageIndex: data.pageIndex.present ? data.pageIndex.value : this.pageIndex,
      orientation: data.orientation.present
          ? data.orientation.value
          : this.orientation,
      template: data.template.present ? data.template.value : this.template,
      isBookmarked: data.isBookmarked.present
          ? data.isBookmarked.value
          : this.isBookmarked,
      pdfAssetPath: data.pdfAssetPath.present
          ? data.pdfAssetPath.value
          : this.pdfAssetPath,
      pdfPageIndex: data.pdfPageIndex.present
          ? data.pdfPageIndex.value
          : this.pdfPageIndex,
      audioAssetPath: data.audioAssetPath.present
          ? data.audioAssetPath.value
          : this.audioAssetPath,
      audioDurationMs: data.audioDurationMs.present
          ? data.audioDurationMs.value
          : this.audioDurationMs,
      ocrMarkdown: data.ocrMarkdown.present
          ? data.ocrMarkdown.value
          : this.ocrMarkdown,
      structuredDocMarkdown: data.structuredDocMarkdown.present
          ? data.structuredDocMarkdown.value
          : this.structuredDocMarkdown,
      strokesJson: data.strokesJson.present
          ? data.strokesJson.value
          : this.strokesJson,
      objectsJson: data.objectsJson.present
          ? data.objectsJson.value
          : this.objectsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebookPage(')
          ..write('id: $id, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageIndex: $pageIndex, ')
          ..write('orientation: $orientation, ')
          ..write('template: $template, ')
          ..write('isBookmarked: $isBookmarked, ')
          ..write('pdfAssetPath: $pdfAssetPath, ')
          ..write('pdfPageIndex: $pdfPageIndex, ')
          ..write('audioAssetPath: $audioAssetPath, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('ocrMarkdown: $ocrMarkdown, ')
          ..write('structuredDocMarkdown: $structuredDocMarkdown, ')
          ..write('strokesJson: $strokesJson, ')
          ..write('objectsJson: $objectsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    notebookId,
    pageIndex,
    orientation,
    template,
    isBookmarked,
    pdfAssetPath,
    pdfPageIndex,
    audioAssetPath,
    audioDurationMs,
    ocrMarkdown,
    structuredDocMarkdown,
    strokesJson,
    objectsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNotebookPage &&
          other.id == this.id &&
          other.notebookId == this.notebookId &&
          other.pageIndex == this.pageIndex &&
          other.orientation == this.orientation &&
          other.template == this.template &&
          other.isBookmarked == this.isBookmarked &&
          other.pdfAssetPath == this.pdfAssetPath &&
          other.pdfPageIndex == this.pdfPageIndex &&
          other.audioAssetPath == this.audioAssetPath &&
          other.audioDurationMs == this.audioDurationMs &&
          other.ocrMarkdown == this.ocrMarkdown &&
          other.structuredDocMarkdown == this.structuredDocMarkdown &&
          other.strokesJson == this.strokesJson &&
          other.objectsJson == this.objectsJson &&
          other.updatedAt == this.updatedAt);
}

class LocalNotebookPagesCompanion extends UpdateCompanion<LocalNotebookPage> {
  final Value<String> id;
  final Value<String> notebookId;
  final Value<int> pageIndex;
  final Value<String> orientation;
  final Value<String> template;
  final Value<bool> isBookmarked;
  final Value<String?> pdfAssetPath;
  final Value<int?> pdfPageIndex;
  final Value<String?> audioAssetPath;
  final Value<int> audioDurationMs;
  final Value<String> ocrMarkdown;
  final Value<String> structuredDocMarkdown;
  final Value<String> strokesJson;
  final Value<String> objectsJson;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const LocalNotebookPagesCompanion({
    this.id = const Value.absent(),
    this.notebookId = const Value.absent(),
    this.pageIndex = const Value.absent(),
    this.orientation = const Value.absent(),
    this.template = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.pdfAssetPath = const Value.absent(),
    this.pdfPageIndex = const Value.absent(),
    this.audioAssetPath = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    this.ocrMarkdown = const Value.absent(),
    this.structuredDocMarkdown = const Value.absent(),
    this.strokesJson = const Value.absent(),
    this.objectsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalNotebookPagesCompanion.insert({
    required String id,
    required String notebookId,
    required int pageIndex,
    this.orientation = const Value.absent(),
    this.template = const Value.absent(),
    this.isBookmarked = const Value.absent(),
    this.pdfAssetPath = const Value.absent(),
    this.pdfPageIndex = const Value.absent(),
    this.audioAssetPath = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    this.ocrMarkdown = const Value.absent(),
    this.structuredDocMarkdown = const Value.absent(),
    this.strokesJson = const Value.absent(),
    this.objectsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       notebookId = Value(notebookId),
       pageIndex = Value(pageIndex);
  static Insertable<LocalNotebookPage> custom({
    Expression<String>? id,
    Expression<String>? notebookId,
    Expression<int>? pageIndex,
    Expression<String>? orientation,
    Expression<String>? template,
    Expression<bool>? isBookmarked,
    Expression<String>? pdfAssetPath,
    Expression<int>? pdfPageIndex,
    Expression<String>? audioAssetPath,
    Expression<int>? audioDurationMs,
    Expression<String>? ocrMarkdown,
    Expression<String>? structuredDocMarkdown,
    Expression<String>? strokesJson,
    Expression<String>? objectsJson,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (notebookId != null) 'notebook_id': notebookId,
      if (pageIndex != null) 'page_index': pageIndex,
      if (orientation != null) 'orientation': orientation,
      if (template != null) 'template': template,
      if (isBookmarked != null) 'is_bookmarked': isBookmarked,
      if (pdfAssetPath != null) 'pdf_asset_path': pdfAssetPath,
      if (pdfPageIndex != null) 'pdf_page_index': pdfPageIndex,
      if (audioAssetPath != null) 'audio_asset_path': audioAssetPath,
      if (audioDurationMs != null) 'audio_duration_ms': audioDurationMs,
      if (ocrMarkdown != null) 'ocr_markdown': ocrMarkdown,
      if (structuredDocMarkdown != null)
        'structured_doc_markdown': structuredDocMarkdown,
      if (strokesJson != null) 'strokes_json': strokesJson,
      if (objectsJson != null) 'objects_json': objectsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalNotebookPagesCompanion copyWith({
    Value<String>? id,
    Value<String>? notebookId,
    Value<int>? pageIndex,
    Value<String>? orientation,
    Value<String>? template,
    Value<bool>? isBookmarked,
    Value<String?>? pdfAssetPath,
    Value<int?>? pdfPageIndex,
    Value<String?>? audioAssetPath,
    Value<int>? audioDurationMs,
    Value<String>? ocrMarkdown,
    Value<String>? structuredDocMarkdown,
    Value<String>? strokesJson,
    Value<String>? objectsJson,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalNotebookPagesCompanion(
      id: id ?? this.id,
      notebookId: notebookId ?? this.notebookId,
      pageIndex: pageIndex ?? this.pageIndex,
      orientation: orientation ?? this.orientation,
      template: template ?? this.template,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      pdfAssetPath: pdfAssetPath ?? this.pdfAssetPath,
      pdfPageIndex: pdfPageIndex ?? this.pdfPageIndex,
      audioAssetPath: audioAssetPath ?? this.audioAssetPath,
      audioDurationMs: audioDurationMs ?? this.audioDurationMs,
      ocrMarkdown: ocrMarkdown ?? this.ocrMarkdown,
      structuredDocMarkdown:
          structuredDocMarkdown ?? this.structuredDocMarkdown,
      strokesJson: strokesJson ?? this.strokesJson,
      objectsJson: objectsJson ?? this.objectsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (notebookId.present) {
      map['notebook_id'] = Variable<String>(notebookId.value);
    }
    if (pageIndex.present) {
      map['page_index'] = Variable<int>(pageIndex.value);
    }
    if (orientation.present) {
      map['orientation'] = Variable<String>(orientation.value);
    }
    if (template.present) {
      map['template'] = Variable<String>(template.value);
    }
    if (isBookmarked.present) {
      map['is_bookmarked'] = Variable<bool>(isBookmarked.value);
    }
    if (pdfAssetPath.present) {
      map['pdf_asset_path'] = Variable<String>(pdfAssetPath.value);
    }
    if (pdfPageIndex.present) {
      map['pdf_page_index'] = Variable<int>(pdfPageIndex.value);
    }
    if (audioAssetPath.present) {
      map['audio_asset_path'] = Variable<String>(audioAssetPath.value);
    }
    if (audioDurationMs.present) {
      map['audio_duration_ms'] = Variable<int>(audioDurationMs.value);
    }
    if (ocrMarkdown.present) {
      map['ocr_markdown'] = Variable<String>(ocrMarkdown.value);
    }
    if (structuredDocMarkdown.present) {
      map['structured_doc_markdown'] = Variable<String>(
        structuredDocMarkdown.value,
      );
    }
    if (strokesJson.present) {
      map['strokes_json'] = Variable<String>(strokesJson.value);
    }
    if (objectsJson.present) {
      map['objects_json'] = Variable<String>(objectsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotebookPagesCompanion(')
          ..write('id: $id, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageIndex: $pageIndex, ')
          ..write('orientation: $orientation, ')
          ..write('template: $template, ')
          ..write('isBookmarked: $isBookmarked, ')
          ..write('pdfAssetPath: $pdfAssetPath, ')
          ..write('pdfPageIndex: $pdfPageIndex, ')
          ..write('audioAssetPath: $audioAssetPath, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('ocrMarkdown: $ocrMarkdown, ')
          ..write('structuredDocMarkdown: $structuredDocMarkdown, ')
          ..write('strokesJson: $strokesJson, ')
          ..write('objectsJson: $objectsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingNotebookOpsTable extends PendingNotebookOps
    with TableInfo<$PendingNotebookOpsTable, PendingNotebookOp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingNotebookOpsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _clientOpIdMeta = const VerificationMeta(
    'clientOpId',
  );
  @override
  late final GeneratedColumn<String> clientOpId = GeneratedColumn<String>(
    'client_op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _notebookIdMeta = const VerificationMeta(
    'notebookId',
  );
  @override
  late final GeneratedColumn<String> notebookId = GeneratedColumn<String>(
    'notebook_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<String> pageId = GeneratedColumn<String>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _opTypeMeta = const VerificationMeta('opType');
  @override
  late final GeneratedColumn<String> opType = GeneratedColumn<String>(
    'op_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clientOpId,
    notebookId,
    pageId,
    opType,
    payloadJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_notebook_ops';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingNotebookOp> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('client_op_id')) {
      context.handle(
        _clientOpIdMeta,
        clientOpId.isAcceptableOrUnknown(
          data['client_op_id']!,
          _clientOpIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientOpIdMeta);
    }
    if (data.containsKey('notebook_id')) {
      context.handle(
        _notebookIdMeta,
        notebookId.isAcceptableOrUnknown(data['notebook_id']!, _notebookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_notebookIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('op_type')) {
      context.handle(
        _opTypeMeta,
        opType.isAcceptableOrUnknown(data['op_type']!, _opTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_opTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingNotebookOp map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingNotebookOp(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clientOpId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_op_id'],
      )!,
      notebookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notebook_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}page_id'],
      ),
      opType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PendingNotebookOpsTable createAlias(String alias) {
    return $PendingNotebookOpsTable(attachedDatabase, alias);
  }
}

class PendingNotebookOp extends DataClass
    implements Insertable<PendingNotebookOp> {
  final int id;
  final String clientOpId;
  final String notebookId;
  final String? pageId;
  final String opType;
  final String payloadJson;
  final DateTime createdAt;
  const PendingNotebookOp({
    required this.id,
    required this.clientOpId,
    required this.notebookId,
    this.pageId,
    required this.opType,
    required this.payloadJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['client_op_id'] = Variable<String>(clientOpId);
    map['notebook_id'] = Variable<String>(notebookId);
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<String>(pageId);
    }
    map['op_type'] = Variable<String>(opType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingNotebookOpsCompanion toCompanion(bool nullToAbsent) {
    return PendingNotebookOpsCompanion(
      id: Value(id),
      clientOpId: Value(clientOpId),
      notebookId: Value(notebookId),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      opType: Value(opType),
      payloadJson: Value(payloadJson),
      createdAt: Value(createdAt),
    );
  }

  factory PendingNotebookOp.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingNotebookOp(
      id: serializer.fromJson<int>(json['id']),
      clientOpId: serializer.fromJson<String>(json['clientOpId']),
      notebookId: serializer.fromJson<String>(json['notebookId']),
      pageId: serializer.fromJson<String?>(json['pageId']),
      opType: serializer.fromJson<String>(json['opType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clientOpId': serializer.toJson<String>(clientOpId),
      'notebookId': serializer.toJson<String>(notebookId),
      'pageId': serializer.toJson<String?>(pageId),
      'opType': serializer.toJson<String>(opType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingNotebookOp copyWith({
    int? id,
    String? clientOpId,
    String? notebookId,
    Value<String?> pageId = const Value.absent(),
    String? opType,
    String? payloadJson,
    DateTime? createdAt,
  }) => PendingNotebookOp(
    id: id ?? this.id,
    clientOpId: clientOpId ?? this.clientOpId,
    notebookId: notebookId ?? this.notebookId,
    pageId: pageId.present ? pageId.value : this.pageId,
    opType: opType ?? this.opType,
    payloadJson: payloadJson ?? this.payloadJson,
    createdAt: createdAt ?? this.createdAt,
  );
  PendingNotebookOp copyWithCompanion(PendingNotebookOpsCompanion data) {
    return PendingNotebookOp(
      id: data.id.present ? data.id.value : this.id,
      clientOpId: data.clientOpId.present
          ? data.clientOpId.value
          : this.clientOpId,
      notebookId: data.notebookId.present
          ? data.notebookId.value
          : this.notebookId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      opType: data.opType.present ? data.opType.value : this.opType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingNotebookOp(')
          ..write('id: $id, ')
          ..write('clientOpId: $clientOpId, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageId: $pageId, ')
          ..write('opType: $opType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clientOpId,
    notebookId,
    pageId,
    opType,
    payloadJson,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingNotebookOp &&
          other.id == this.id &&
          other.clientOpId == this.clientOpId &&
          other.notebookId == this.notebookId &&
          other.pageId == this.pageId &&
          other.opType == this.opType &&
          other.payloadJson == this.payloadJson &&
          other.createdAt == this.createdAt);
}

class PendingNotebookOpsCompanion extends UpdateCompanion<PendingNotebookOp> {
  final Value<int> id;
  final Value<String> clientOpId;
  final Value<String> notebookId;
  final Value<String?> pageId;
  final Value<String> opType;
  final Value<String> payloadJson;
  final Value<DateTime> createdAt;
  const PendingNotebookOpsCompanion({
    this.id = const Value.absent(),
    this.clientOpId = const Value.absent(),
    this.notebookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.opType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PendingNotebookOpsCompanion.insert({
    this.id = const Value.absent(),
    required String clientOpId,
    required String notebookId,
    this.pageId = const Value.absent(),
    required String opType,
    required String payloadJson,
    this.createdAt = const Value.absent(),
  }) : clientOpId = Value(clientOpId),
       notebookId = Value(notebookId),
       opType = Value(opType),
       payloadJson = Value(payloadJson);
  static Insertable<PendingNotebookOp> custom({
    Expression<int>? id,
    Expression<String>? clientOpId,
    Expression<String>? notebookId,
    Expression<String>? pageId,
    Expression<String>? opType,
    Expression<String>? payloadJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clientOpId != null) 'client_op_id': clientOpId,
      if (notebookId != null) 'notebook_id': notebookId,
      if (pageId != null) 'page_id': pageId,
      if (opType != null) 'op_type': opType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PendingNotebookOpsCompanion copyWith({
    Value<int>? id,
    Value<String>? clientOpId,
    Value<String>? notebookId,
    Value<String?>? pageId,
    Value<String>? opType,
    Value<String>? payloadJson,
    Value<DateTime>? createdAt,
  }) {
    return PendingNotebookOpsCompanion(
      id: id ?? this.id,
      clientOpId: clientOpId ?? this.clientOpId,
      notebookId: notebookId ?? this.notebookId,
      pageId: pageId ?? this.pageId,
      opType: opType ?? this.opType,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clientOpId.present) {
      map['client_op_id'] = Variable<String>(clientOpId.value);
    }
    if (notebookId.present) {
      map['notebook_id'] = Variable<String>(notebookId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<String>(pageId.value);
    }
    if (opType.present) {
      map['op_type'] = Variable<String>(opType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingNotebookOpsCompanion(')
          ..write('id: $id, ')
          ..write('clientOpId: $clientOpId, ')
          ..write('notebookId: $notebookId, ')
          ..write('pageId: $pageId, ')
          ..write('opType: $opType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedCardsTable cachedCards = $CachedCardsTable(this);
  late final $CachedConceptsTable cachedConcepts = $CachedConceptsTable(this);
  late final $CachedFsrsStatesTable cachedFsrsStates = $CachedFsrsStatesTable(
    this,
  );
  late final $CachedReviewLogsTable cachedReviewLogs = $CachedReviewLogsTable(
    this,
  );
  late final $PendingSyncQueueTable pendingSyncQueue = $PendingSyncQueueTable(
    this,
  );
  late final $LocalNotebookFoldersTable localNotebookFolders =
      $LocalNotebookFoldersTable(this);
  late final $LocalNotebooksTable localNotebooks = $LocalNotebooksTable(this);
  late final $LocalNotebookPagesTable localNotebookPages =
      $LocalNotebookPagesTable(this);
  late final $PendingNotebookOpsTable pendingNotebookOps =
      $PendingNotebookOpsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedCards,
    cachedConcepts,
    cachedFsrsStates,
    cachedReviewLogs,
    pendingSyncQueue,
    localNotebookFolders,
    localNotebooks,
    localNotebookPages,
    pendingNotebookOps,
  ];
}

typedef $$CachedCardsTableCreateCompanionBuilder =
    CachedCardsCompanion Function({
      required String id,
      required String title,
      required String archetype,
      required String language,
      required String subjectArea,
      required String notebookTitle,
      required String promptLatex,
      required String formalSynthesisLatex,
      required String atomicRubricJson,
      required String glossaryTermsJson,
      Value<String?> frontSvgUrl,
      Value<String?> backSvgUrl,
      Value<String?> frontPngUrl,
      Value<String?> backPngUrl,
      Value<String?> graphicEngine,
      Value<String> status,
      Value<String?> due,
      Value<double?> stability,
      Value<double?> difficulty,
      Value<int> reps,
      Value<int> lapses,
      Value<String?> notebookId,
      Value<String?> pageId,
      Value<int?> pageIndex,
      Value<String?> anchorBboxJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$CachedCardsTableUpdateCompanionBuilder =
    CachedCardsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> archetype,
      Value<String> language,
      Value<String> subjectArea,
      Value<String> notebookTitle,
      Value<String> promptLatex,
      Value<String> formalSynthesisLatex,
      Value<String> atomicRubricJson,
      Value<String> glossaryTermsJson,
      Value<String?> frontSvgUrl,
      Value<String?> backSvgUrl,
      Value<String?> frontPngUrl,
      Value<String?> backPngUrl,
      Value<String?> graphicEngine,
      Value<String> status,
      Value<String?> due,
      Value<double?> stability,
      Value<double?> difficulty,
      Value<int> reps,
      Value<int> lapses,
      Value<String?> notebookId,
      Value<String?> pageId,
      Value<int?> pageIndex,
      Value<String?> anchorBboxJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedCardsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedCardsTable> {
  $$CachedCardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get archetype => $composableBuilder(
    column: $table.archetype,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptLatex => $composableBuilder(
    column: $table.promptLatex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get formalSynthesisLatex => $composableBuilder(
    column: $table.formalSynthesisLatex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get atomicRubricJson => $composableBuilder(
    column: $table.atomicRubricJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get glossaryTermsJson => $composableBuilder(
    column: $table.glossaryTermsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frontSvgUrl => $composableBuilder(
    column: $table.frontSvgUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backSvgUrl => $composableBuilder(
    column: $table.backSvgUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frontPngUrl => $composableBuilder(
    column: $table.frontPngUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backPngUrl => $composableBuilder(
    column: $table.backPngUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get graphicEngine => $composableBuilder(
    column: $table.graphicEngine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorBboxJson => $composableBuilder(
    column: $table.anchorBboxJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedCardsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedCardsTable> {
  $$CachedCardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archetype => $composableBuilder(
    column: $table.archetype,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptLatex => $composableBuilder(
    column: $table.promptLatex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get formalSynthesisLatex => $composableBuilder(
    column: $table.formalSynthesisLatex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get atomicRubricJson => $composableBuilder(
    column: $table.atomicRubricJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get glossaryTermsJson => $composableBuilder(
    column: $table.glossaryTermsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frontSvgUrl => $composableBuilder(
    column: $table.frontSvgUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backSvgUrl => $composableBuilder(
    column: $table.backSvgUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frontPngUrl => $composableBuilder(
    column: $table.frontPngUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backPngUrl => $composableBuilder(
    column: $table.backPngUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get graphicEngine => $composableBuilder(
    column: $table.graphicEngine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorBboxJson => $composableBuilder(
    column: $table.anchorBboxJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedCardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedCardsTable> {
  $$CachedCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get archetype =>
      $composableBuilder(column: $table.archetype, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promptLatex => $composableBuilder(
    column: $table.promptLatex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get formalSynthesisLatex => $composableBuilder(
    column: $table.formalSynthesisLatex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get atomicRubricJson => $composableBuilder(
    column: $table.atomicRubricJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get glossaryTermsJson => $composableBuilder(
    column: $table.glossaryTermsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frontSvgUrl => $composableBuilder(
    column: $table.frontSvgUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backSvgUrl => $composableBuilder(
    column: $table.backSvgUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frontPngUrl => $composableBuilder(
    column: $table.frontPngUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backPngUrl => $composableBuilder(
    column: $table.backPngUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get graphicEngine => $composableBuilder(
    column: $table.graphicEngine,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get due =>
      $composableBuilder(column: $table.due, builder: (column) => column);

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<int> get pageIndex =>
      $composableBuilder(column: $table.pageIndex, builder: (column) => column);

  GeneratedColumn<String> get anchorBboxJson => $composableBuilder(
    column: $table.anchorBboxJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedCardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedCardsTable,
          CachedCard,
          $$CachedCardsTableFilterComposer,
          $$CachedCardsTableOrderingComposer,
          $$CachedCardsTableAnnotationComposer,
          $$CachedCardsTableCreateCompanionBuilder,
          $$CachedCardsTableUpdateCompanionBuilder,
          (
            CachedCard,
            BaseReferences<_$AppDatabase, $CachedCardsTable, CachedCard>,
          ),
          CachedCard,
          PrefetchHooks Function()
        > {
  $$CachedCardsTableTableManager(_$AppDatabase db, $CachedCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> archetype = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> subjectArea = const Value.absent(),
                Value<String> notebookTitle = const Value.absent(),
                Value<String> promptLatex = const Value.absent(),
                Value<String> formalSynthesisLatex = const Value.absent(),
                Value<String> atomicRubricJson = const Value.absent(),
                Value<String> glossaryTermsJson = const Value.absent(),
                Value<String?> frontSvgUrl = const Value.absent(),
                Value<String?> backSvgUrl = const Value.absent(),
                Value<String?> frontPngUrl = const Value.absent(),
                Value<String?> backPngUrl = const Value.absent(),
                Value<String?> graphicEngine = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> due = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String?> notebookId = const Value.absent(),
                Value<String?> pageId = const Value.absent(),
                Value<int?> pageIndex = const Value.absent(),
                Value<String?> anchorBboxJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedCardsCompanion(
                id: id,
                title: title,
                archetype: archetype,
                language: language,
                subjectArea: subjectArea,
                notebookTitle: notebookTitle,
                promptLatex: promptLatex,
                formalSynthesisLatex: formalSynthesisLatex,
                atomicRubricJson: atomicRubricJson,
                glossaryTermsJson: glossaryTermsJson,
                frontSvgUrl: frontSvgUrl,
                backSvgUrl: backSvgUrl,
                frontPngUrl: frontPngUrl,
                backPngUrl: backPngUrl,
                graphicEngine: graphicEngine,
                status: status,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                notebookId: notebookId,
                pageId: pageId,
                pageIndex: pageIndex,
                anchorBboxJson: anchorBboxJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String archetype,
                required String language,
                required String subjectArea,
                required String notebookTitle,
                required String promptLatex,
                required String formalSynthesisLatex,
                required String atomicRubricJson,
                required String glossaryTermsJson,
                Value<String?> frontSvgUrl = const Value.absent(),
                Value<String?> backSvgUrl = const Value.absent(),
                Value<String?> frontPngUrl = const Value.absent(),
                Value<String?> backPngUrl = const Value.absent(),
                Value<String?> graphicEngine = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> due = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String?> notebookId = const Value.absent(),
                Value<String?> pageId = const Value.absent(),
                Value<int?> pageIndex = const Value.absent(),
                Value<String?> anchorBboxJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedCardsCompanion.insert(
                id: id,
                title: title,
                archetype: archetype,
                language: language,
                subjectArea: subjectArea,
                notebookTitle: notebookTitle,
                promptLatex: promptLatex,
                formalSynthesisLatex: formalSynthesisLatex,
                atomicRubricJson: atomicRubricJson,
                glossaryTermsJson: glossaryTermsJson,
                frontSvgUrl: frontSvgUrl,
                backSvgUrl: backSvgUrl,
                frontPngUrl: frontPngUrl,
                backPngUrl: backPngUrl,
                graphicEngine: graphicEngine,
                status: status,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                notebookId: notebookId,
                pageId: pageId,
                pageIndex: pageIndex,
                anchorBboxJson: anchorBboxJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedCardsTable,
      CachedCard,
      $$CachedCardsTableFilterComposer,
      $$CachedCardsTableOrderingComposer,
      $$CachedCardsTableAnnotationComposer,
      $$CachedCardsTableCreateCompanionBuilder,
      $$CachedCardsTableUpdateCompanionBuilder,
      (
        CachedCard,
        BaseReferences<_$AppDatabase, $CachedCardsTable, CachedCard>,
      ),
      CachedCard,
      PrefetchHooks Function()
    >;
typedef $$CachedConceptsTableCreateCompanionBuilder =
    CachedConceptsCompanion Function({
      required String id,
      required String title,
      required String subjectArea,
      required String notebookTitle,
      required String summaryLatex,
      Value<int> rowid,
    });
typedef $$CachedConceptsTableUpdateCompanionBuilder =
    CachedConceptsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> subjectArea,
      Value<String> notebookTitle,
      Value<String> summaryLatex,
      Value<int> rowid,
    });

class $$CachedConceptsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedConceptsTable> {
  $$CachedConceptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summaryLatex => $composableBuilder(
    column: $table.summaryLatex,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedConceptsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedConceptsTable> {
  $$CachedConceptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summaryLatex => $composableBuilder(
    column: $table.summaryLatex,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedConceptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedConceptsTable> {
  $$CachedConceptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notebookTitle => $composableBuilder(
    column: $table.notebookTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summaryLatex => $composableBuilder(
    column: $table.summaryLatex,
    builder: (column) => column,
  );
}

class $$CachedConceptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedConceptsTable,
          CachedConcept,
          $$CachedConceptsTableFilterComposer,
          $$CachedConceptsTableOrderingComposer,
          $$CachedConceptsTableAnnotationComposer,
          $$CachedConceptsTableCreateCompanionBuilder,
          $$CachedConceptsTableUpdateCompanionBuilder,
          (
            CachedConcept,
            BaseReferences<_$AppDatabase, $CachedConceptsTable, CachedConcept>,
          ),
          CachedConcept,
          PrefetchHooks Function()
        > {
  $$CachedConceptsTableTableManager(
    _$AppDatabase db,
    $CachedConceptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedConceptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedConceptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedConceptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> subjectArea = const Value.absent(),
                Value<String> notebookTitle = const Value.absent(),
                Value<String> summaryLatex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedConceptsCompanion(
                id: id,
                title: title,
                subjectArea: subjectArea,
                notebookTitle: notebookTitle,
                summaryLatex: summaryLatex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String subjectArea,
                required String notebookTitle,
                required String summaryLatex,
                Value<int> rowid = const Value.absent(),
              }) => CachedConceptsCompanion.insert(
                id: id,
                title: title,
                subjectArea: subjectArea,
                notebookTitle: notebookTitle,
                summaryLatex: summaryLatex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedConceptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedConceptsTable,
      CachedConcept,
      $$CachedConceptsTableFilterComposer,
      $$CachedConceptsTableOrderingComposer,
      $$CachedConceptsTableAnnotationComposer,
      $$CachedConceptsTableCreateCompanionBuilder,
      $$CachedConceptsTableUpdateCompanionBuilder,
      (
        CachedConcept,
        BaseReferences<_$AppDatabase, $CachedConceptsTable, CachedConcept>,
      ),
      CachedConcept,
      PrefetchHooks Function()
    >;
typedef $$CachedFsrsStatesTableCreateCompanionBuilder =
    CachedFsrsStatesCompanion Function({
      required String cardId,
      required String due,
      Value<double?> stability,
      Value<double?> difficulty,
      Value<int> reps,
      Value<int> lapses,
      Value<String?> lastReview,
      Value<int> rowid,
    });
typedef $$CachedFsrsStatesTableUpdateCompanionBuilder =
    CachedFsrsStatesCompanion Function({
      Value<String> cardId,
      Value<String> due,
      Value<double?> stability,
      Value<double?> difficulty,
      Value<int> reps,
      Value<int> lapses,
      Value<String?> lastReview,
      Value<int> rowid,
    });

class $$CachedFsrsStatesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFsrsStatesTable> {
  $$CachedFsrsStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFsrsStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFsrsStatesTable> {
  $$CachedFsrsStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFsrsStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFsrsStatesTable> {
  $$CachedFsrsStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<String> get due =>
      $composableBuilder(column: $table.due, builder: (column) => column);

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<String> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => column,
  );
}

class $$CachedFsrsStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFsrsStatesTable,
          CachedFsrsState,
          $$CachedFsrsStatesTableFilterComposer,
          $$CachedFsrsStatesTableOrderingComposer,
          $$CachedFsrsStatesTableAnnotationComposer,
          $$CachedFsrsStatesTableCreateCompanionBuilder,
          $$CachedFsrsStatesTableUpdateCompanionBuilder,
          (
            CachedFsrsState,
            BaseReferences<
              _$AppDatabase,
              $CachedFsrsStatesTable,
              CachedFsrsState
            >,
          ),
          CachedFsrsState,
          PrefetchHooks Function()
        > {
  $$CachedFsrsStatesTableTableManager(
    _$AppDatabase db,
    $CachedFsrsStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFsrsStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFsrsStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFsrsStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<String> due = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String?> lastReview = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFsrsStatesCompanion(
                cardId: cardId,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                lastReview: lastReview,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required String due,
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String?> lastReview = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFsrsStatesCompanion.insert(
                cardId: cardId,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                lastReview: lastReview,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFsrsStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFsrsStatesTable,
      CachedFsrsState,
      $$CachedFsrsStatesTableFilterComposer,
      $$CachedFsrsStatesTableOrderingComposer,
      $$CachedFsrsStatesTableAnnotationComposer,
      $$CachedFsrsStatesTableCreateCompanionBuilder,
      $$CachedFsrsStatesTableUpdateCompanionBuilder,
      (
        CachedFsrsState,
        BaseReferences<_$AppDatabase, $CachedFsrsStatesTable, CachedFsrsState>,
      ),
      CachedFsrsState,
      PrefetchHooks Function()
    >;
typedef $$CachedReviewLogsTableCreateCompanionBuilder =
    CachedReviewLogsCompanion Function({
      required String id,
      required String cardId,
      required int confidenceLevel,
      required int rating,
      Value<bool> hypercorrectionTriggered,
      Value<String> feedback,
      Value<DateTime> reviewedAt,
      Value<int> rowid,
    });
typedef $$CachedReviewLogsTableUpdateCompanionBuilder =
    CachedReviewLogsCompanion Function({
      Value<String> id,
      Value<String> cardId,
      Value<int> confidenceLevel,
      Value<int> rating,
      Value<bool> hypercorrectionTriggered,
      Value<String> feedback,
      Value<DateTime> reviewedAt,
      Value<int> rowid,
    });

class $$CachedReviewLogsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedReviewLogsTable> {
  $$CachedReviewLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confidenceLevel => $composableBuilder(
    column: $table.confidenceLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hypercorrectionTriggered => $composableBuilder(
    column: $table.hypercorrectionTriggered,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedback => $composableBuilder(
    column: $table.feedback,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedReviewLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedReviewLogsTable> {
  $$CachedReviewLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confidenceLevel => $composableBuilder(
    column: $table.confidenceLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hypercorrectionTriggered => $composableBuilder(
    column: $table.hypercorrectionTriggered,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedback => $composableBuilder(
    column: $table.feedback,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedReviewLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedReviewLogsTable> {
  $$CachedReviewLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<int> get confidenceLevel => $composableBuilder(
    column: $table.confidenceLevel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<bool> get hypercorrectionTriggered => $composableBuilder(
    column: $table.hypercorrectionTriggered,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedback =>
      $composableBuilder(column: $table.feedback, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );
}

class $$CachedReviewLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedReviewLogsTable,
          CachedReviewLog,
          $$CachedReviewLogsTableFilterComposer,
          $$CachedReviewLogsTableOrderingComposer,
          $$CachedReviewLogsTableAnnotationComposer,
          $$CachedReviewLogsTableCreateCompanionBuilder,
          $$CachedReviewLogsTableUpdateCompanionBuilder,
          (
            CachedReviewLog,
            BaseReferences<
              _$AppDatabase,
              $CachedReviewLogsTable,
              CachedReviewLog
            >,
          ),
          CachedReviewLog,
          PrefetchHooks Function()
        > {
  $$CachedReviewLogsTableTableManager(
    _$AppDatabase db,
    $CachedReviewLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedReviewLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedReviewLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedReviewLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<int> confidenceLevel = const Value.absent(),
                Value<int> rating = const Value.absent(),
                Value<bool> hypercorrectionTriggered = const Value.absent(),
                Value<String> feedback = const Value.absent(),
                Value<DateTime> reviewedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReviewLogsCompanion(
                id: id,
                cardId: cardId,
                confidenceLevel: confidenceLevel,
                rating: rating,
                hypercorrectionTriggered: hypercorrectionTriggered,
                feedback: feedback,
                reviewedAt: reviewedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cardId,
                required int confidenceLevel,
                required int rating,
                Value<bool> hypercorrectionTriggered = const Value.absent(),
                Value<String> feedback = const Value.absent(),
                Value<DateTime> reviewedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReviewLogsCompanion.insert(
                id: id,
                cardId: cardId,
                confidenceLevel: confidenceLevel,
                rating: rating,
                hypercorrectionTriggered: hypercorrectionTriggered,
                feedback: feedback,
                reviewedAt: reviewedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedReviewLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedReviewLogsTable,
      CachedReviewLog,
      $$CachedReviewLogsTableFilterComposer,
      $$CachedReviewLogsTableOrderingComposer,
      $$CachedReviewLogsTableAnnotationComposer,
      $$CachedReviewLogsTableCreateCompanionBuilder,
      $$CachedReviewLogsTableUpdateCompanionBuilder,
      (
        CachedReviewLog,
        BaseReferences<_$AppDatabase, $CachedReviewLogsTable, CachedReviewLog>,
      ),
      CachedReviewLog,
      PrefetchHooks Function()
    >;
typedef $$PendingSyncQueueTableCreateCompanionBuilder =
    PendingSyncQueueCompanion Function({
      Value<int> id,
      required String operation,
      required String cardId,
      required String payloadJson,
      Value<int> retryCount,
      Value<String?> lastError,
      Value<DateTime> nextRetryAt,
      Value<DateTime> createdAt,
    });
typedef $$PendingSyncQueueTableUpdateCompanionBuilder =
    PendingSyncQueueCompanion Function({
      Value<int> id,
      Value<String> operation,
      Value<String> cardId,
      Value<String> payloadJson,
      Value<int> retryCount,
      Value<String?> lastError,
      Value<DateTime> nextRetryAt,
      Value<DateTime> createdAt,
    });

class $$PendingSyncQueueTableFilterComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingSyncQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingSyncQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingSyncQueueTable> {
  $$PendingSyncQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingSyncQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingSyncQueueTable,
          PendingSyncQueueData,
          $$PendingSyncQueueTableFilterComposer,
          $$PendingSyncQueueTableOrderingComposer,
          $$PendingSyncQueueTableAnnotationComposer,
          $$PendingSyncQueueTableCreateCompanionBuilder,
          $$PendingSyncQueueTableUpdateCompanionBuilder,
          (
            PendingSyncQueueData,
            BaseReferences<
              _$AppDatabase,
              $PendingSyncQueueTable,
              PendingSyncQueueData
            >,
          ),
          PendingSyncQueueData,
          PrefetchHooks Function()
        > {
  $$PendingSyncQueueTableTableManager(
    _$AppDatabase db,
    $PendingSyncQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingSyncQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingSyncQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingSyncQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PendingSyncQueueCompanion(
                id: id,
                operation: operation,
                cardId: cardId,
                payloadJson: payloadJson,
                retryCount: retryCount,
                lastError: lastError,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String operation,
                required String cardId,
                required String payloadJson,
                Value<int> retryCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PendingSyncQueueCompanion.insert(
                id: id,
                operation: operation,
                cardId: cardId,
                payloadJson: payloadJson,
                retryCount: retryCount,
                lastError: lastError,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingSyncQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingSyncQueueTable,
      PendingSyncQueueData,
      $$PendingSyncQueueTableFilterComposer,
      $$PendingSyncQueueTableOrderingComposer,
      $$PendingSyncQueueTableAnnotationComposer,
      $$PendingSyncQueueTableCreateCompanionBuilder,
      $$PendingSyncQueueTableUpdateCompanionBuilder,
      (
        PendingSyncQueueData,
        BaseReferences<
          _$AppDatabase,
          $PendingSyncQueueTable,
          PendingSyncQueueData
        >,
      ),
      PendingSyncQueueData,
      PrefetchHooks Function()
    >;
typedef $$LocalNotebookFoldersTableCreateCompanionBuilder =
    LocalNotebookFoldersCompanion Function({
      required String id,
      required String name,
      Value<String> subjectArea,
      Value<String> coverColor,
      Value<bool> includeInFlashcards,
      Value<int> sortOrder,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });
typedef $$LocalNotebookFoldersTableUpdateCompanionBuilder =
    LocalNotebookFoldersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> subjectArea,
      Value<String> coverColor,
      Value<bool> includeInFlashcards,
      Value<int> sortOrder,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$LocalNotebookFoldersTableFilterComposer
    extends Composer<_$AppDatabase, $LocalNotebookFoldersTable> {
  $$LocalNotebookFoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalNotebookFoldersTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalNotebookFoldersTable> {
  $$LocalNotebookFoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalNotebookFoldersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalNotebookFoldersTable> {
  $$LocalNotebookFoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalNotebookFoldersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalNotebookFoldersTable,
          LocalNotebookFolder,
          $$LocalNotebookFoldersTableFilterComposer,
          $$LocalNotebookFoldersTableOrderingComposer,
          $$LocalNotebookFoldersTableAnnotationComposer,
          $$LocalNotebookFoldersTableCreateCompanionBuilder,
          $$LocalNotebookFoldersTableUpdateCompanionBuilder,
          (
            LocalNotebookFolder,
            BaseReferences<
              _$AppDatabase,
              $LocalNotebookFoldersTable,
              LocalNotebookFolder
            >,
          ),
          LocalNotebookFolder,
          PrefetchHooks Function()
        > {
  $$LocalNotebookFoldersTableTableManager(
    _$AppDatabase db,
    $LocalNotebookFoldersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNotebookFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalNotebookFoldersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalNotebookFoldersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> subjectArea = const Value.absent(),
                Value<String> coverColor = const Value.absent(),
                Value<bool> includeInFlashcards = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebookFoldersCompanion(
                id: id,
                name: name,
                subjectArea: subjectArea,
                coverColor: coverColor,
                includeInFlashcards: includeInFlashcards,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> subjectArea = const Value.absent(),
                Value<String> coverColor = const Value.absent(),
                Value<bool> includeInFlashcards = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebookFoldersCompanion.insert(
                id: id,
                name: name,
                subjectArea: subjectArea,
                coverColor: coverColor,
                includeInFlashcards: includeInFlashcards,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalNotebookFoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalNotebookFoldersTable,
      LocalNotebookFolder,
      $$LocalNotebookFoldersTableFilterComposer,
      $$LocalNotebookFoldersTableOrderingComposer,
      $$LocalNotebookFoldersTableAnnotationComposer,
      $$LocalNotebookFoldersTableCreateCompanionBuilder,
      $$LocalNotebookFoldersTableUpdateCompanionBuilder,
      (
        LocalNotebookFolder,
        BaseReferences<
          _$AppDatabase,
          $LocalNotebookFoldersTable,
          LocalNotebookFolder
        >,
      ),
      LocalNotebookFolder,
      PrefetchHooks Function()
    >;
typedef $$LocalNotebooksTableCreateCompanionBuilder =
    LocalNotebooksCompanion Function({
      required String id,
      required String title,
      required String subjectArea,
      Value<String> language,
      Value<String> sourceType,
      Value<String?> folderId,
      Value<String> folderName,
      Value<String> coverColor,
      Value<String> coverStyle,
      Value<bool> includeInFlashcards,
      Value<String> structuredDocMarkdown,
      Value<String> defaultTemplate,
      Value<int> pageCount,
      Value<int> latestOpSeq,
      Value<String> updatedAt,
      Value<int> rowid,
    });
typedef $$LocalNotebooksTableUpdateCompanionBuilder =
    LocalNotebooksCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> subjectArea,
      Value<String> language,
      Value<String> sourceType,
      Value<String?> folderId,
      Value<String> folderName,
      Value<String> coverColor,
      Value<String> coverStyle,
      Value<bool> includeInFlashcards,
      Value<String> structuredDocMarkdown,
      Value<String> defaultTemplate,
      Value<int> pageCount,
      Value<int> latestOpSeq,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$LocalNotebooksTableFilterComposer
    extends Composer<_$AppDatabase, $LocalNotebooksTable> {
  $$LocalNotebooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latestOpSeq => $composableBuilder(
    column: $table.latestOpSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalNotebooksTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalNotebooksTable> {
  $$LocalNotebooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latestOpSeq => $composableBuilder(
    column: $table.latestOpSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalNotebooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalNotebooksTable> {
  $$LocalNotebooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subjectArea => $composableBuilder(
    column: $table.subjectArea,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);

  GeneratedColumn<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverColor => $composableBuilder(
    column: $table.coverColor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverStyle => $composableBuilder(
    column: $table.coverStyle,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get includeInFlashcards => $composableBuilder(
    column: $table.includeInFlashcards,
    builder: (column) => column,
  );

  GeneratedColumn<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultTemplate => $composableBuilder(
    column: $table.defaultTemplate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<int> get latestOpSeq => $composableBuilder(
    column: $table.latestOpSeq,
    builder: (column) => column,
  );

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalNotebooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalNotebooksTable,
          LocalNotebook,
          $$LocalNotebooksTableFilterComposer,
          $$LocalNotebooksTableOrderingComposer,
          $$LocalNotebooksTableAnnotationComposer,
          $$LocalNotebooksTableCreateCompanionBuilder,
          $$LocalNotebooksTableUpdateCompanionBuilder,
          (
            LocalNotebook,
            BaseReferences<_$AppDatabase, $LocalNotebooksTable, LocalNotebook>,
          ),
          LocalNotebook,
          PrefetchHooks Function()
        > {
  $$LocalNotebooksTableTableManager(
    _$AppDatabase db,
    $LocalNotebooksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNotebooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalNotebooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalNotebooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> subjectArea = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> folderName = const Value.absent(),
                Value<String> coverColor = const Value.absent(),
                Value<String> coverStyle = const Value.absent(),
                Value<bool> includeInFlashcards = const Value.absent(),
                Value<String> structuredDocMarkdown = const Value.absent(),
                Value<String> defaultTemplate = const Value.absent(),
                Value<int> pageCount = const Value.absent(),
                Value<int> latestOpSeq = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebooksCompanion(
                id: id,
                title: title,
                subjectArea: subjectArea,
                language: language,
                sourceType: sourceType,
                folderId: folderId,
                folderName: folderName,
                coverColor: coverColor,
                coverStyle: coverStyle,
                includeInFlashcards: includeInFlashcards,
                structuredDocMarkdown: structuredDocMarkdown,
                defaultTemplate: defaultTemplate,
                pageCount: pageCount,
                latestOpSeq: latestOpSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String subjectArea,
                Value<String> language = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<String> folderName = const Value.absent(),
                Value<String> coverColor = const Value.absent(),
                Value<String> coverStyle = const Value.absent(),
                Value<bool> includeInFlashcards = const Value.absent(),
                Value<String> structuredDocMarkdown = const Value.absent(),
                Value<String> defaultTemplate = const Value.absent(),
                Value<int> pageCount = const Value.absent(),
                Value<int> latestOpSeq = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebooksCompanion.insert(
                id: id,
                title: title,
                subjectArea: subjectArea,
                language: language,
                sourceType: sourceType,
                folderId: folderId,
                folderName: folderName,
                coverColor: coverColor,
                coverStyle: coverStyle,
                includeInFlashcards: includeInFlashcards,
                structuredDocMarkdown: structuredDocMarkdown,
                defaultTemplate: defaultTemplate,
                pageCount: pageCount,
                latestOpSeq: latestOpSeq,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalNotebooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalNotebooksTable,
      LocalNotebook,
      $$LocalNotebooksTableFilterComposer,
      $$LocalNotebooksTableOrderingComposer,
      $$LocalNotebooksTableAnnotationComposer,
      $$LocalNotebooksTableCreateCompanionBuilder,
      $$LocalNotebooksTableUpdateCompanionBuilder,
      (
        LocalNotebook,
        BaseReferences<_$AppDatabase, $LocalNotebooksTable, LocalNotebook>,
      ),
      LocalNotebook,
      PrefetchHooks Function()
    >;
typedef $$LocalNotebookPagesTableCreateCompanionBuilder =
    LocalNotebookPagesCompanion Function({
      required String id,
      required String notebookId,
      required int pageIndex,
      Value<String> orientation,
      Value<String> template,
      Value<bool> isBookmarked,
      Value<String?> pdfAssetPath,
      Value<int?> pdfPageIndex,
      Value<String?> audioAssetPath,
      Value<int> audioDurationMs,
      Value<String> ocrMarkdown,
      Value<String> structuredDocMarkdown,
      Value<String> strokesJson,
      Value<String> objectsJson,
      Value<String> updatedAt,
      Value<int> rowid,
    });
typedef $$LocalNotebookPagesTableUpdateCompanionBuilder =
    LocalNotebookPagesCompanion Function({
      Value<String> id,
      Value<String> notebookId,
      Value<int> pageIndex,
      Value<String> orientation,
      Value<String> template,
      Value<bool> isBookmarked,
      Value<String?> pdfAssetPath,
      Value<int?> pdfPageIndex,
      Value<String?> audioAssetPath,
      Value<int> audioDurationMs,
      Value<String> ocrMarkdown,
      Value<String> structuredDocMarkdown,
      Value<String> strokesJson,
      Value<String> objectsJson,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$LocalNotebookPagesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalNotebookPagesTable> {
  $$LocalNotebookPagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pdfAssetPath => $composableBuilder(
    column: $table.pdfAssetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioAssetPath => $composableBuilder(
    column: $table.audioAssetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrMarkdown => $composableBuilder(
    column: $table.ocrMarkdown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strokesJson => $composableBuilder(
    column: $table.strokesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get objectsJson => $composableBuilder(
    column: $table.objectsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalNotebookPagesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalNotebookPagesTable> {
  $$LocalNotebookPagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageIndex => $composableBuilder(
    column: $table.pageIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pdfAssetPath => $composableBuilder(
    column: $table.pdfAssetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioAssetPath => $composableBuilder(
    column: $table.audioAssetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrMarkdown => $composableBuilder(
    column: $table.ocrMarkdown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strokesJson => $composableBuilder(
    column: $table.strokesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get objectsJson => $composableBuilder(
    column: $table.objectsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalNotebookPagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalNotebookPagesTable> {
  $$LocalNotebookPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pageIndex =>
      $composableBuilder(column: $table.pageIndex, builder: (column) => column);

  GeneratedColumn<String> get orientation => $composableBuilder(
    column: $table.orientation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get template =>
      $composableBuilder(column: $table.template, builder: (column) => column);

  GeneratedColumn<bool> get isBookmarked => $composableBuilder(
    column: $table.isBookmarked,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pdfAssetPath => $composableBuilder(
    column: $table.pdfAssetPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pdfPageIndex => $composableBuilder(
    column: $table.pdfPageIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioAssetPath => $composableBuilder(
    column: $table.audioAssetPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ocrMarkdown => $composableBuilder(
    column: $table.ocrMarkdown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get structuredDocMarkdown => $composableBuilder(
    column: $table.structuredDocMarkdown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get strokesJson => $composableBuilder(
    column: $table.strokesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get objectsJson => $composableBuilder(
    column: $table.objectsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalNotebookPagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalNotebookPagesTable,
          LocalNotebookPage,
          $$LocalNotebookPagesTableFilterComposer,
          $$LocalNotebookPagesTableOrderingComposer,
          $$LocalNotebookPagesTableAnnotationComposer,
          $$LocalNotebookPagesTableCreateCompanionBuilder,
          $$LocalNotebookPagesTableUpdateCompanionBuilder,
          (
            LocalNotebookPage,
            BaseReferences<
              _$AppDatabase,
              $LocalNotebookPagesTable,
              LocalNotebookPage
            >,
          ),
          LocalNotebookPage,
          PrefetchHooks Function()
        > {
  $$LocalNotebookPagesTableTableManager(
    _$AppDatabase db,
    $LocalNotebookPagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNotebookPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalNotebookPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalNotebookPagesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> notebookId = const Value.absent(),
                Value<int> pageIndex = const Value.absent(),
                Value<String> orientation = const Value.absent(),
                Value<String> template = const Value.absent(),
                Value<bool> isBookmarked = const Value.absent(),
                Value<String?> pdfAssetPath = const Value.absent(),
                Value<int?> pdfPageIndex = const Value.absent(),
                Value<String?> audioAssetPath = const Value.absent(),
                Value<int> audioDurationMs = const Value.absent(),
                Value<String> ocrMarkdown = const Value.absent(),
                Value<String> structuredDocMarkdown = const Value.absent(),
                Value<String> strokesJson = const Value.absent(),
                Value<String> objectsJson = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebookPagesCompanion(
                id: id,
                notebookId: notebookId,
                pageIndex: pageIndex,
                orientation: orientation,
                template: template,
                isBookmarked: isBookmarked,
                pdfAssetPath: pdfAssetPath,
                pdfPageIndex: pdfPageIndex,
                audioAssetPath: audioAssetPath,
                audioDurationMs: audioDurationMs,
                ocrMarkdown: ocrMarkdown,
                structuredDocMarkdown: structuredDocMarkdown,
                strokesJson: strokesJson,
                objectsJson: objectsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String notebookId,
                required int pageIndex,
                Value<String> orientation = const Value.absent(),
                Value<String> template = const Value.absent(),
                Value<bool> isBookmarked = const Value.absent(),
                Value<String?> pdfAssetPath = const Value.absent(),
                Value<int?> pdfPageIndex = const Value.absent(),
                Value<String?> audioAssetPath = const Value.absent(),
                Value<int> audioDurationMs = const Value.absent(),
                Value<String> ocrMarkdown = const Value.absent(),
                Value<String> structuredDocMarkdown = const Value.absent(),
                Value<String> strokesJson = const Value.absent(),
                Value<String> objectsJson = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalNotebookPagesCompanion.insert(
                id: id,
                notebookId: notebookId,
                pageIndex: pageIndex,
                orientation: orientation,
                template: template,
                isBookmarked: isBookmarked,
                pdfAssetPath: pdfAssetPath,
                pdfPageIndex: pdfPageIndex,
                audioAssetPath: audioAssetPath,
                audioDurationMs: audioDurationMs,
                ocrMarkdown: ocrMarkdown,
                structuredDocMarkdown: structuredDocMarkdown,
                strokesJson: strokesJson,
                objectsJson: objectsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalNotebookPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalNotebookPagesTable,
      LocalNotebookPage,
      $$LocalNotebookPagesTableFilterComposer,
      $$LocalNotebookPagesTableOrderingComposer,
      $$LocalNotebookPagesTableAnnotationComposer,
      $$LocalNotebookPagesTableCreateCompanionBuilder,
      $$LocalNotebookPagesTableUpdateCompanionBuilder,
      (
        LocalNotebookPage,
        BaseReferences<
          _$AppDatabase,
          $LocalNotebookPagesTable,
          LocalNotebookPage
        >,
      ),
      LocalNotebookPage,
      PrefetchHooks Function()
    >;
typedef $$PendingNotebookOpsTableCreateCompanionBuilder =
    PendingNotebookOpsCompanion Function({
      Value<int> id,
      required String clientOpId,
      required String notebookId,
      Value<String?> pageId,
      required String opType,
      required String payloadJson,
      Value<DateTime> createdAt,
    });
typedef $$PendingNotebookOpsTableUpdateCompanionBuilder =
    PendingNotebookOpsCompanion Function({
      Value<int> id,
      Value<String> clientOpId,
      Value<String> notebookId,
      Value<String?> pageId,
      Value<String> opType,
      Value<String> payloadJson,
      Value<DateTime> createdAt,
    });

class $$PendingNotebookOpsTableFilterComposer
    extends Composer<_$AppDatabase, $PendingNotebookOpsTable> {
  $$PendingNotebookOpsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingNotebookOpsTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingNotebookOpsTable> {
  $$PendingNotebookOpsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageId => $composableBuilder(
    column: $table.pageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingNotebookOpsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingNotebookOpsTable> {
  $$PendingNotebookOpsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clientOpId => $composableBuilder(
    column: $table.clientOpId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notebookId => $composableBuilder(
    column: $table.notebookId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pageId =>
      $composableBuilder(column: $table.pageId, builder: (column) => column);

  GeneratedColumn<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PendingNotebookOpsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingNotebookOpsTable,
          PendingNotebookOp,
          $$PendingNotebookOpsTableFilterComposer,
          $$PendingNotebookOpsTableOrderingComposer,
          $$PendingNotebookOpsTableAnnotationComposer,
          $$PendingNotebookOpsTableCreateCompanionBuilder,
          $$PendingNotebookOpsTableUpdateCompanionBuilder,
          (
            PendingNotebookOp,
            BaseReferences<
              _$AppDatabase,
              $PendingNotebookOpsTable,
              PendingNotebookOp
            >,
          ),
          PendingNotebookOp,
          PrefetchHooks Function()
        > {
  $$PendingNotebookOpsTableTableManager(
    _$AppDatabase db,
    $PendingNotebookOpsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingNotebookOpsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingNotebookOpsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingNotebookOpsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> clientOpId = const Value.absent(),
                Value<String> notebookId = const Value.absent(),
                Value<String?> pageId = const Value.absent(),
                Value<String> opType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PendingNotebookOpsCompanion(
                id: id,
                clientOpId: clientOpId,
                notebookId: notebookId,
                pageId: pageId,
                opType: opType,
                payloadJson: payloadJson,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clientOpId,
                required String notebookId,
                Value<String?> pageId = const Value.absent(),
                required String opType,
                required String payloadJson,
                Value<DateTime> createdAt = const Value.absent(),
              }) => PendingNotebookOpsCompanion.insert(
                id: id,
                clientOpId: clientOpId,
                notebookId: notebookId,
                pageId: pageId,
                opType: opType,
                payloadJson: payloadJson,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingNotebookOpsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingNotebookOpsTable,
      PendingNotebookOp,
      $$PendingNotebookOpsTableFilterComposer,
      $$PendingNotebookOpsTableOrderingComposer,
      $$PendingNotebookOpsTableAnnotationComposer,
      $$PendingNotebookOpsTableCreateCompanionBuilder,
      $$PendingNotebookOpsTableUpdateCompanionBuilder,
      (
        PendingNotebookOp,
        BaseReferences<
          _$AppDatabase,
          $PendingNotebookOpsTable,
          PendingNotebookOp
        >,
      ),
      PendingNotebookOp,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedCardsTableTableManager get cachedCards =>
      $$CachedCardsTableTableManager(_db, _db.cachedCards);
  $$CachedConceptsTableTableManager get cachedConcepts =>
      $$CachedConceptsTableTableManager(_db, _db.cachedConcepts);
  $$CachedFsrsStatesTableTableManager get cachedFsrsStates =>
      $$CachedFsrsStatesTableTableManager(_db, _db.cachedFsrsStates);
  $$CachedReviewLogsTableTableManager get cachedReviewLogs =>
      $$CachedReviewLogsTableTableManager(_db, _db.cachedReviewLogs);
  $$PendingSyncQueueTableTableManager get pendingSyncQueue =>
      $$PendingSyncQueueTableTableManager(_db, _db.pendingSyncQueue);
  $$LocalNotebookFoldersTableTableManager get localNotebookFolders =>
      $$LocalNotebookFoldersTableTableManager(_db, _db.localNotebookFolders);
  $$LocalNotebooksTableTableManager get localNotebooks =>
      $$LocalNotebooksTableTableManager(_db, _db.localNotebooks);
  $$LocalNotebookPagesTableTableManager get localNotebookPages =>
      $$LocalNotebookPagesTableTableManager(_db, _db.localNotebookPages);
  $$PendingNotebookOpsTableTableManager get pendingNotebookOps =>
      $$PendingNotebookOpsTableTableManager(_db, _db.pendingNotebookOps);
}
