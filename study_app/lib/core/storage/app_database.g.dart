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
}
