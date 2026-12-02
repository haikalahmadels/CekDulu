// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ScanHistoryTable extends ScanHistory
    with TableInfo<$ScanHistoryTable, HistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScanHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputTypeMeta = const VerificationMeta(
    'inputType',
  );
  @override
  late final GeneratedColumn<String> inputType = GeneratedColumn<String>(
    'input_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scanTypesMeta = const VerificationMeta(
    'scanTypes',
  );
  @override
  late final GeneratedColumn<String> scanTypes = GeneratedColumn<String>(
    'scan_types',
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
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<String> confidence = GeneratedColumn<String>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modusCodesMeta = const VerificationMeta(
    'modusCodes',
  );
  @override
  late final GeneratedColumn<String> modusCodes = GeneratedColumn<String>(
    'modus_codes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityCountMeta = const VerificationMeta(
    'entityCount',
  );
  @override
  late final GeneratedColumn<int> entityCount = GeneratedColumn<int>(
    'entity_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verdictJsonMeta = const VerificationMeta(
    'verdictJson',
  );
  @override
  late final GeneratedColumn<String> verdictJson = GeneratedColumn<String>(
    'verdict_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rulesVersionMeta = const VerificationMeta(
    'rulesVersion',
  );
  @override
  late final GeneratedColumn<String> rulesVersion = GeneratedColumn<String>(
    'rules_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wasOfflineMeta = const VerificationMeta(
    'wasOffline',
  );
  @override
  late final GeneratedColumn<bool> wasOffline = GeneratedColumn<bool>(
    'was_offline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_offline" IN (0, 1))',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    inputType,
    scanTypes,
    title,
    level,
    score,
    confidence,
    modusCodes,
    entityCount,
    verdictJson,
    rulesVersion,
    wasOffline,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scan_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<HistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('input_type')) {
      context.handle(
        _inputTypeMeta,
        inputType.isAcceptableOrUnknown(data['input_type']!, _inputTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_inputTypeMeta);
    }
    if (data.containsKey('scan_types')) {
      context.handle(
        _scanTypesMeta,
        scanTypes.isAcceptableOrUnknown(data['scan_types']!, _scanTypesMeta),
      );
    } else if (isInserting) {
      context.missing(_scanTypesMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('modus_codes')) {
      context.handle(
        _modusCodesMeta,
        modusCodes.isAcceptableOrUnknown(data['modus_codes']!, _modusCodesMeta),
      );
    } else if (isInserting) {
      context.missing(_modusCodesMeta);
    }
    if (data.containsKey('entity_count')) {
      context.handle(
        _entityCountMeta,
        entityCount.isAcceptableOrUnknown(
          data['entity_count']!,
          _entityCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entityCountMeta);
    }
    if (data.containsKey('verdict_json')) {
      context.handle(
        _verdictJsonMeta,
        verdictJson.isAcceptableOrUnknown(
          data['verdict_json']!,
          _verdictJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_verdictJsonMeta);
    }
    if (data.containsKey('rules_version')) {
      context.handle(
        _rulesVersionMeta,
        rulesVersion.isAcceptableOrUnknown(
          data['rules_version']!,
          _rulesVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rulesVersionMeta);
    }
    if (data.containsKey('was_offline')) {
      context.handle(
        _wasOfflineMeta,
        wasOffline.isAcceptableOrUnknown(data['was_offline']!, _wasOfflineMeta),
      );
    } else if (isInserting) {
      context.missing(_wasOfflineMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      inputType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}input_type'],
      )!,
      scanTypes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scan_types'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}confidence'],
      )!,
      modusCodes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}modus_codes'],
      )!,
      entityCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entity_count'],
      )!,
      verdictJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verdict_json'],
      )!,
      rulesVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rules_version'],
      )!,
      wasOffline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_offline'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ScanHistoryTable createAlias(String alias) {
    return $ScanHistoryTable(attachedDatabase, alias);
  }
}

class HistoryRow extends DataClass implements Insertable<HistoryRow> {
  final String id;
  final String inputType;
  final String scanTypes;
  final String title;
  final String level;
  final int score;
  final String confidence;
  final String modusCodes;
  final int entityCount;
  final String verdictJson;
  final String rulesVersion;
  final bool wasOffline;
  final int createdAt;
  const HistoryRow({
    required this.id,
    required this.inputType,
    required this.scanTypes,
    required this.title,
    required this.level,
    required this.score,
    required this.confidence,
    required this.modusCodes,
    required this.entityCount,
    required this.verdictJson,
    required this.rulesVersion,
    required this.wasOffline,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['input_type'] = Variable<String>(inputType);
    map['scan_types'] = Variable<String>(scanTypes);
    map['title'] = Variable<String>(title);
    map['level'] = Variable<String>(level);
    map['score'] = Variable<int>(score);
    map['confidence'] = Variable<String>(confidence);
    map['modus_codes'] = Variable<String>(modusCodes);
    map['entity_count'] = Variable<int>(entityCount);
    map['verdict_json'] = Variable<String>(verdictJson);
    map['rules_version'] = Variable<String>(rulesVersion);
    map['was_offline'] = Variable<bool>(wasOffline);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  ScanHistoryCompanion toCompanion(bool nullToAbsent) {
    return ScanHistoryCompanion(
      id: Value(id),
      inputType: Value(inputType),
      scanTypes: Value(scanTypes),
      title: Value(title),
      level: Value(level),
      score: Value(score),
      confidence: Value(confidence),
      modusCodes: Value(modusCodes),
      entityCount: Value(entityCount),
      verdictJson: Value(verdictJson),
      rulesVersion: Value(rulesVersion),
      wasOffline: Value(wasOffline),
      createdAt: Value(createdAt),
    );
  }

  factory HistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoryRow(
      id: serializer.fromJson<String>(json['id']),
      inputType: serializer.fromJson<String>(json['inputType']),
      scanTypes: serializer.fromJson<String>(json['scanTypes']),
      title: serializer.fromJson<String>(json['title']),
      level: serializer.fromJson<String>(json['level']),
      score: serializer.fromJson<int>(json['score']),
      confidence: serializer.fromJson<String>(json['confidence']),
      modusCodes: serializer.fromJson<String>(json['modusCodes']),
      entityCount: serializer.fromJson<int>(json['entityCount']),
      verdictJson: serializer.fromJson<String>(json['verdictJson']),
      rulesVersion: serializer.fromJson<String>(json['rulesVersion']),
      wasOffline: serializer.fromJson<bool>(json['wasOffline']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'inputType': serializer.toJson<String>(inputType),
      'scanTypes': serializer.toJson<String>(scanTypes),
      'title': serializer.toJson<String>(title),
      'level': serializer.toJson<String>(level),
      'score': serializer.toJson<int>(score),
      'confidence': serializer.toJson<String>(confidence),
      'modusCodes': serializer.toJson<String>(modusCodes),
      'entityCount': serializer.toJson<int>(entityCount),
      'verdictJson': serializer.toJson<String>(verdictJson),
      'rulesVersion': serializer.toJson<String>(rulesVersion),
      'wasOffline': serializer.toJson<bool>(wasOffline),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  HistoryRow copyWith({
    String? id,
    String? inputType,
    String? scanTypes,
    String? title,
    String? level,
    int? score,
    String? confidence,
    String? modusCodes,
    int? entityCount,
    String? verdictJson,
    String? rulesVersion,
    bool? wasOffline,
    int? createdAt,
  }) => HistoryRow(
    id: id ?? this.id,
    inputType: inputType ?? this.inputType,
    scanTypes: scanTypes ?? this.scanTypes,
    title: title ?? this.title,
    level: level ?? this.level,
    score: score ?? this.score,
    confidence: confidence ?? this.confidence,
    modusCodes: modusCodes ?? this.modusCodes,
    entityCount: entityCount ?? this.entityCount,
    verdictJson: verdictJson ?? this.verdictJson,
    rulesVersion: rulesVersion ?? this.rulesVersion,
    wasOffline: wasOffline ?? this.wasOffline,
    createdAt: createdAt ?? this.createdAt,
  );
  HistoryRow copyWithCompanion(ScanHistoryCompanion data) {
    return HistoryRow(
      id: data.id.present ? data.id.value : this.id,
      inputType: data.inputType.present ? data.inputType.value : this.inputType,
      scanTypes: data.scanTypes.present ? data.scanTypes.value : this.scanTypes,
      title: data.title.present ? data.title.value : this.title,
      level: data.level.present ? data.level.value : this.level,
      score: data.score.present ? data.score.value : this.score,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      modusCodes: data.modusCodes.present
          ? data.modusCodes.value
          : this.modusCodes,
      entityCount: data.entityCount.present
          ? data.entityCount.value
          : this.entityCount,
      verdictJson: data.verdictJson.present
          ? data.verdictJson.value
          : this.verdictJson,
      rulesVersion: data.rulesVersion.present
          ? data.rulesVersion.value
          : this.rulesVersion,
      wasOffline: data.wasOffline.present
          ? data.wasOffline.value
          : this.wasOffline,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoryRow(')
          ..write('id: $id, ')
          ..write('inputType: $inputType, ')
          ..write('scanTypes: $scanTypes, ')
          ..write('title: $title, ')
          ..write('level: $level, ')
          ..write('score: $score, ')
          ..write('confidence: $confidence, ')
          ..write('modusCodes: $modusCodes, ')
          ..write('entityCount: $entityCount, ')
          ..write('verdictJson: $verdictJson, ')
          ..write('rulesVersion: $rulesVersion, ')
          ..write('wasOffline: $wasOffline, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    inputType,
    scanTypes,
    title,
    level,
    score,
    confidence,
    modusCodes,
    entityCount,
    verdictJson,
    rulesVersion,
    wasOffline,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoryRow &&
          other.id == this.id &&
          other.inputType == this.inputType &&
          other.scanTypes == this.scanTypes &&
          other.title == this.title &&
          other.level == this.level &&
          other.score == this.score &&
          other.confidence == this.confidence &&
          other.modusCodes == this.modusCodes &&
          other.entityCount == this.entityCount &&
          other.verdictJson == this.verdictJson &&
          other.rulesVersion == this.rulesVersion &&
          other.wasOffline == this.wasOffline &&
          other.createdAt == this.createdAt);
}

class ScanHistoryCompanion extends UpdateCompanion<HistoryRow> {
  final Value<String> id;
  final Value<String> inputType;
  final Value<String> scanTypes;
  final Value<String> title;
  final Value<String> level;
  final Value<int> score;
  final Value<String> confidence;
  final Value<String> modusCodes;
  final Value<int> entityCount;
  final Value<String> verdictJson;
  final Value<String> rulesVersion;
  final Value<bool> wasOffline;
  final Value<int> createdAt;
  final Value<int> rowid;
  const ScanHistoryCompanion({
    this.id = const Value.absent(),
    this.inputType = const Value.absent(),
    this.scanTypes = const Value.absent(),
    this.title = const Value.absent(),
    this.level = const Value.absent(),
    this.score = const Value.absent(),
    this.confidence = const Value.absent(),
    this.modusCodes = const Value.absent(),
    this.entityCount = const Value.absent(),
    this.verdictJson = const Value.absent(),
    this.rulesVersion = const Value.absent(),
    this.wasOffline = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScanHistoryCompanion.insert({
    required String id,
    required String inputType,
    required String scanTypes,
    required String title,
    required String level,
    required int score,
    required String confidence,
    required String modusCodes,
    required int entityCount,
    required String verdictJson,
    required String rulesVersion,
    required bool wasOffline,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       inputType = Value(inputType),
       scanTypes = Value(scanTypes),
       title = Value(title),
       level = Value(level),
       score = Value(score),
       confidence = Value(confidence),
       modusCodes = Value(modusCodes),
       entityCount = Value(entityCount),
       verdictJson = Value(verdictJson),
       rulesVersion = Value(rulesVersion),
       wasOffline = Value(wasOffline),
       createdAt = Value(createdAt);
  static Insertable<HistoryRow> custom({
    Expression<String>? id,
    Expression<String>? inputType,
    Expression<String>? scanTypes,
    Expression<String>? title,
    Expression<String>? level,
    Expression<int>? score,
    Expression<String>? confidence,
    Expression<String>? modusCodes,
    Expression<int>? entityCount,
    Expression<String>? verdictJson,
    Expression<String>? rulesVersion,
    Expression<bool>? wasOffline,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (inputType != null) 'input_type': inputType,
      if (scanTypes != null) 'scan_types': scanTypes,
      if (title != null) 'title': title,
      if (level != null) 'level': level,
      if (score != null) 'score': score,
      if (confidence != null) 'confidence': confidence,
      if (modusCodes != null) 'modus_codes': modusCodes,
      if (entityCount != null) 'entity_count': entityCount,
      if (verdictJson != null) 'verdict_json': verdictJson,
      if (rulesVersion != null) 'rules_version': rulesVersion,
      if (wasOffline != null) 'was_offline': wasOffline,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScanHistoryCompanion copyWith({
    Value<String>? id,
    Value<String>? inputType,
    Value<String>? scanTypes,
    Value<String>? title,
    Value<String>? level,
    Value<int>? score,
    Value<String>? confidence,
    Value<String>? modusCodes,
    Value<int>? entityCount,
    Value<String>? verdictJson,
    Value<String>? rulesVersion,
    Value<bool>? wasOffline,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return ScanHistoryCompanion(
      id: id ?? this.id,
      inputType: inputType ?? this.inputType,
      scanTypes: scanTypes ?? this.scanTypes,
      title: title ?? this.title,
      level: level ?? this.level,
      score: score ?? this.score,
      confidence: confidence ?? this.confidence,
      modusCodes: modusCodes ?? this.modusCodes,
      entityCount: entityCount ?? this.entityCount,
      verdictJson: verdictJson ?? this.verdictJson,
      rulesVersion: rulesVersion ?? this.rulesVersion,
      wasOffline: wasOffline ?? this.wasOffline,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (inputType.present) {
      map['input_type'] = Variable<String>(inputType.value);
    }
    if (scanTypes.present) {
      map['scan_types'] = Variable<String>(scanTypes.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<String>(confidence.value);
    }
    if (modusCodes.present) {
      map['modus_codes'] = Variable<String>(modusCodes.value);
    }
    if (entityCount.present) {
      map['entity_count'] = Variable<int>(entityCount.value);
    }
    if (verdictJson.present) {
      map['verdict_json'] = Variable<String>(verdictJson.value);
    }
    if (rulesVersion.present) {
      map['rules_version'] = Variable<String>(rulesVersion.value);
    }
    if (wasOffline.present) {
      map['was_offline'] = Variable<bool>(wasOffline.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScanHistoryCompanion(')
          ..write('id: $id, ')
          ..write('inputType: $inputType, ')
          ..write('scanTypes: $scanTypes, ')
          ..write('title: $title, ')
          ..write('level: $level, ')
          ..write('score: $score, ')
          ..write('confidence: $confidence, ')
          ..write('modusCodes: $modusCodes, ')
          ..write('entityCount: $entityCount, ')
          ..write('verdictJson: $verdictJson, ')
          ..write('rulesVersion: $rulesVersion, ')
          ..write('wasOffline: $wasOffline, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSetting copyWith({String? key, String? value}) =>
      AppSetting(key: key ?? this.key, value: value ?? this.value);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ScanHistoryTable scanHistory = $ScanHistoryTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    scanHistory,
    appSettings,
  ];
}

typedef $$ScanHistoryTableCreateCompanionBuilder =
    ScanHistoryCompanion Function({
      required String id,
      required String inputType,
      required String scanTypes,
      required String title,
      required String level,
      required int score,
      required String confidence,
      required String modusCodes,
      required int entityCount,
      required String verdictJson,
      required String rulesVersion,
      required bool wasOffline,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$ScanHistoryTableUpdateCompanionBuilder =
    ScanHistoryCompanion Function({
      Value<String> id,
      Value<String> inputType,
      Value<String> scanTypes,
      Value<String> title,
      Value<String> level,
      Value<int> score,
      Value<String> confidence,
      Value<String> modusCodes,
      Value<int> entityCount,
      Value<String> verdictJson,
      Value<String> rulesVersion,
      Value<bool> wasOffline,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$ScanHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $ScanHistoryTable> {
  $$ScanHistoryTableFilterComposer({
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

  ColumnFilters<String> get inputType => $composableBuilder(
    column: $table.inputType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scanTypes => $composableBuilder(
    column: $table.scanTypes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modusCodes => $composableBuilder(
    column: $table.modusCodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get entityCount => $composableBuilder(
    column: $table.entityCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verdictJson => $composableBuilder(
    column: $table.verdictJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesVersion => $composableBuilder(
    column: $table.rulesVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasOffline => $composableBuilder(
    column: $table.wasOffline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScanHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $ScanHistoryTable> {
  $$ScanHistoryTableOrderingComposer({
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

  ColumnOrderings<String> get inputType => $composableBuilder(
    column: $table.inputType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scanTypes => $composableBuilder(
    column: $table.scanTypes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modusCodes => $composableBuilder(
    column: $table.modusCodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get entityCount => $composableBuilder(
    column: $table.entityCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdictJson => $composableBuilder(
    column: $table.verdictJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesVersion => $composableBuilder(
    column: $table.rulesVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasOffline => $composableBuilder(
    column: $table.wasOffline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScanHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScanHistoryTable> {
  $$ScanHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get inputType =>
      $composableBuilder(column: $table.inputType, builder: (column) => column);

  GeneratedColumn<String> get scanTypes =>
      $composableBuilder(column: $table.scanTypes, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<String> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modusCodes => $composableBuilder(
    column: $table.modusCodes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get entityCount => $composableBuilder(
    column: $table.entityCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verdictJson => $composableBuilder(
    column: $table.verdictJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rulesVersion => $composableBuilder(
    column: $table.rulesVersion,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get wasOffline => $composableBuilder(
    column: $table.wasOffline,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ScanHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScanHistoryTable,
          HistoryRow,
          $$ScanHistoryTableFilterComposer,
          $$ScanHistoryTableOrderingComposer,
          $$ScanHistoryTableAnnotationComposer,
          $$ScanHistoryTableCreateCompanionBuilder,
          $$ScanHistoryTableUpdateCompanionBuilder,
          (
            HistoryRow,
            BaseReferences<_$AppDatabase, $ScanHistoryTable, HistoryRow>,
          ),
          HistoryRow,
          PrefetchHooks Function()
        > {
  $$ScanHistoryTableTableManager(_$AppDatabase db, $ScanHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScanHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScanHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScanHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> inputType = const Value.absent(),
                Value<String> scanTypes = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<int> score = const Value.absent(),
                Value<String> confidence = const Value.absent(),
                Value<String> modusCodes = const Value.absent(),
                Value<int> entityCount = const Value.absent(),
                Value<String> verdictJson = const Value.absent(),
                Value<String> rulesVersion = const Value.absent(),
                Value<bool> wasOffline = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScanHistoryCompanion(
                id: id,
                inputType: inputType,
                scanTypes: scanTypes,
                title: title,
                level: level,
                score: score,
                confidence: confidence,
                modusCodes: modusCodes,
                entityCount: entityCount,
                verdictJson: verdictJson,
                rulesVersion: rulesVersion,
                wasOffline: wasOffline,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String inputType,
                required String scanTypes,
                required String title,
                required String level,
                required int score,
                required String confidence,
                required String modusCodes,
                required int entityCount,
                required String verdictJson,
                required String rulesVersion,
                required bool wasOffline,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ScanHistoryCompanion.insert(
                id: id,
                inputType: inputType,
                scanTypes: scanTypes,
                title: title,
                level: level,
                score: score,
                confidence: confidence,
                modusCodes: modusCodes,
                entityCount: entityCount,
                verdictJson: verdictJson,
                rulesVersion: rulesVersion,
                wasOffline: wasOffline,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScanHistoryTable, HistoryRow>(table),
                  BaseReferences<_$AppDatabase, $ScanHistoryTable, HistoryRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScanHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScanHistoryTable,
      HistoryRow,
      $$ScanHistoryTableFilterComposer,
      $$ScanHistoryTableOrderingComposer,
      $$ScanHistoryTableAnnotationComposer,
      $$ScanHistoryTableCreateCompanionBuilder,
      $$ScanHistoryTableUpdateCompanionBuilder,
      (
        HistoryRow,
        BaseReferences<_$AppDatabase, $ScanHistoryTable, HistoryRow>,
      ),
      HistoryRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ScanHistoryTableTableManager get scanHistory =>
      $$ScanHistoryTableTableManager(_db, _db.scanHistory);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
