// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class Screenshots extends Table with TableInfo<Screenshots, Screenshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Screenshots(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ocrTextMeta = const VerificationMeta(
    'ocrText',
  );
  late final GeneratedColumn<String> ocrText = GeneratedColumn<String>(
    'ocr_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _labelsMeta = const VerificationMeta('labels');
  late final GeneratedColumn<String> labels = GeneratedColumn<String>(
    'labels',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'other\'',
    defaultValue: const CustomExpression('\'other\''),
  );
  static const VerificationMeta _isCategoryManualMeta = const VerificationMeta(
    'isCategoryManual',
  );
  late final GeneratedColumn<bool> isCategoryManual = GeneratedColumn<bool>(
    'is_category_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _userNoteMeta = const VerificationMeta(
    'userNote',
  );
  late final GeneratedColumn<String> userNote = GeneratedColumn<String>(
    'user_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT \'pending\' CHECK (status IN (\'pending\', \'done\', \'failed\'))',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta(
    'indexedAt',
  );
  late final GeneratedColumn<DateTime> indexedAt = GeneratedColumn<DateTime>(
    'indexed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    takenAt,
    ocrText,
    labels,
    category,
    isCategoryManual,
    userNote,
    isPinned,
    isArchived,
    status,
    retryCount,
    indexedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'screenshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<Screenshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_takenAtMeta);
    }
    if (data.containsKey('ocr_text')) {
      context.handle(
        _ocrTextMeta,
        ocrText.isAcceptableOrUnknown(data['ocr_text']!, _ocrTextMeta),
      );
    }
    if (data.containsKey('labels')) {
      context.handle(
        _labelsMeta,
        labels.isAcceptableOrUnknown(data['labels']!, _labelsMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('is_category_manual')) {
      context.handle(
        _isCategoryManualMeta,
        isCategoryManual.isAcceptableOrUnknown(
          data['is_category_manual']!,
          _isCategoryManualMeta,
        ),
      );
    }
    if (data.containsKey('user_note')) {
      context.handle(
        _userNoteMeta,
        userNote.isAcceptableOrUnknown(data['user_note']!, _userNoteMeta),
      );
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('indexed_at')) {
      context.handle(
        _indexedAtMeta,
        indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Screenshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Screenshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      )!,
      ocrText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_text'],
      )!,
      labels: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}labels'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      isCategoryManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_category_manual'],
      )!,
      userNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_note'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      indexedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}indexed_at'],
      ),
    );
  }

  @override
  Screenshots createAlias(String alias) {
    return Screenshots(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class Screenshot extends DataClass implements Insertable<Screenshot> {
  final String id;
  final DateTime takenAt;
  final String ocrText;
  final String labels;
  final String category;
  final bool isCategoryManual;
  final String userNote;
  final bool isPinned;
  final bool isArchived;
  final String status;
  final int retryCount;
  final DateTime? indexedAt;
  const Screenshot({
    required this.id,
    required this.takenAt,
    required this.ocrText,
    required this.labels,
    required this.category,
    required this.isCategoryManual,
    required this.userNote,
    required this.isPinned,
    required this.isArchived,
    required this.status,
    required this.retryCount,
    this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['taken_at'] = Variable<DateTime>(takenAt);
    map['ocr_text'] = Variable<String>(ocrText);
    map['labels'] = Variable<String>(labels);
    map['category'] = Variable<String>(category);
    map['is_category_manual'] = Variable<bool>(isCategoryManual);
    map['user_note'] = Variable<String>(userNote);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_archived'] = Variable<bool>(isArchived);
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || indexedAt != null) {
      map['indexed_at'] = Variable<DateTime>(indexedAt);
    }
    return map;
  }

  ScreenshotsCompanion toCompanion(bool nullToAbsent) {
    return ScreenshotsCompanion(
      id: Value(id),
      takenAt: Value(takenAt),
      ocrText: Value(ocrText),
      labels: Value(labels),
      category: Value(category),
      isCategoryManual: Value(isCategoryManual),
      userNote: Value(userNote),
      isPinned: Value(isPinned),
      isArchived: Value(isArchived),
      status: Value(status),
      retryCount: Value(retryCount),
      indexedAt: indexedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(indexedAt),
    );
  }

  factory Screenshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Screenshot(
      id: serializer.fromJson<String>(json['id']),
      takenAt: serializer.fromJson<DateTime>(json['taken_at']),
      ocrText: serializer.fromJson<String>(json['ocr_text']),
      labels: serializer.fromJson<String>(json['labels']),
      category: serializer.fromJson<String>(json['category']),
      isCategoryManual: serializer.fromJson<bool>(json['is_category_manual']),
      userNote: serializer.fromJson<String>(json['user_note']),
      isPinned: serializer.fromJson<bool>(json['is_pinned']),
      isArchived: serializer.fromJson<bool>(json['is_archived']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retry_count']),
      indexedAt: serializer.fromJson<DateTime?>(json['indexed_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taken_at': serializer.toJson<DateTime>(takenAt),
      'ocr_text': serializer.toJson<String>(ocrText),
      'labels': serializer.toJson<String>(labels),
      'category': serializer.toJson<String>(category),
      'is_category_manual': serializer.toJson<bool>(isCategoryManual),
      'user_note': serializer.toJson<String>(userNote),
      'is_pinned': serializer.toJson<bool>(isPinned),
      'is_archived': serializer.toJson<bool>(isArchived),
      'status': serializer.toJson<String>(status),
      'retry_count': serializer.toJson<int>(retryCount),
      'indexed_at': serializer.toJson<DateTime?>(indexedAt),
    };
  }

  Screenshot copyWith({
    String? id,
    DateTime? takenAt,
    String? ocrText,
    String? labels,
    String? category,
    bool? isCategoryManual,
    String? userNote,
    bool? isPinned,
    bool? isArchived,
    String? status,
    int? retryCount,
    Value<DateTime?> indexedAt = const Value.absent(),
  }) => Screenshot(
    id: id ?? this.id,
    takenAt: takenAt ?? this.takenAt,
    ocrText: ocrText ?? this.ocrText,
    labels: labels ?? this.labels,
    category: category ?? this.category,
    isCategoryManual: isCategoryManual ?? this.isCategoryManual,
    userNote: userNote ?? this.userNote,
    isPinned: isPinned ?? this.isPinned,
    isArchived: isArchived ?? this.isArchived,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    indexedAt: indexedAt.present ? indexedAt.value : this.indexedAt,
  );
  Screenshot copyWithCompanion(ScreenshotsCompanion data) {
    return Screenshot(
      id: data.id.present ? data.id.value : this.id,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      ocrText: data.ocrText.present ? data.ocrText.value : this.ocrText,
      labels: data.labels.present ? data.labels.value : this.labels,
      category: data.category.present ? data.category.value : this.category,
      isCategoryManual: data.isCategoryManual.present
          ? data.isCategoryManual.value
          : this.isCategoryManual,
      userNote: data.userNote.present ? data.userNote.value : this.userNote,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Screenshot(')
          ..write('id: $id, ')
          ..write('takenAt: $takenAt, ')
          ..write('ocrText: $ocrText, ')
          ..write('labels: $labels, ')
          ..write('category: $category, ')
          ..write('isCategoryManual: $isCategoryManual, ')
          ..write('userNote: $userNote, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    takenAt,
    ocrText,
    labels,
    category,
    isCategoryManual,
    userNote,
    isPinned,
    isArchived,
    status,
    retryCount,
    indexedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Screenshot &&
          other.id == this.id &&
          other.takenAt == this.takenAt &&
          other.ocrText == this.ocrText &&
          other.labels == this.labels &&
          other.category == this.category &&
          other.isCategoryManual == this.isCategoryManual &&
          other.userNote == this.userNote &&
          other.isPinned == this.isPinned &&
          other.isArchived == this.isArchived &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.indexedAt == this.indexedAt);
}

class ScreenshotsCompanion extends UpdateCompanion<Screenshot> {
  final Value<String> id;
  final Value<DateTime> takenAt;
  final Value<String> ocrText;
  final Value<String> labels;
  final Value<String> category;
  final Value<bool> isCategoryManual;
  final Value<String> userNote;
  final Value<bool> isPinned;
  final Value<bool> isArchived;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<DateTime?> indexedAt;
  final Value<int> rowid;
  const ScreenshotsCompanion({
    this.id = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.ocrText = const Value.absent(),
    this.labels = const Value.absent(),
    this.category = const Value.absent(),
    this.isCategoryManual = const Value.absent(),
    this.userNote = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScreenshotsCompanion.insert({
    required String id,
    required DateTime takenAt,
    this.ocrText = const Value.absent(),
    this.labels = const Value.absent(),
    this.category = const Value.absent(),
    this.isCategoryManual = const Value.absent(),
    this.userNote = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       takenAt = Value(takenAt);
  static Insertable<Screenshot> custom({
    Expression<String>? id,
    Expression<DateTime>? takenAt,
    Expression<String>? ocrText,
    Expression<String>? labels,
    Expression<String>? category,
    Expression<bool>? isCategoryManual,
    Expression<String>? userNote,
    Expression<bool>? isPinned,
    Expression<bool>? isArchived,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<DateTime>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (takenAt != null) 'taken_at': takenAt,
      if (ocrText != null) 'ocr_text': ocrText,
      if (labels != null) 'labels': labels,
      if (category != null) 'category': category,
      if (isCategoryManual != null) 'is_category_manual': isCategoryManual,
      if (userNote != null) 'user_note': userNote,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isArchived != null) 'is_archived': isArchived,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScreenshotsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? takenAt,
    Value<String>? ocrText,
    Value<String>? labels,
    Value<String>? category,
    Value<bool>? isCategoryManual,
    Value<String>? userNote,
    Value<bool>? isPinned,
    Value<bool>? isArchived,
    Value<String>? status,
    Value<int>? retryCount,
    Value<DateTime?>? indexedAt,
    Value<int>? rowid,
  }) {
    return ScreenshotsCompanion(
      id: id ?? this.id,
      takenAt: takenAt ?? this.takenAt,
      ocrText: ocrText ?? this.ocrText,
      labels: labels ?? this.labels,
      category: category ?? this.category,
      isCategoryManual: isCategoryManual ?? this.isCategoryManual,
      userNote: userNote ?? this.userNote,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (ocrText.present) {
      map['ocr_text'] = Variable<String>(ocrText.value);
    }
    if (labels.present) {
      map['labels'] = Variable<String>(labels.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (isCategoryManual.present) {
      map['is_category_manual'] = Variable<bool>(isCategoryManual.value);
    }
    if (userNote.present) {
      map['user_note'] = Variable<String>(userNote.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<DateTime>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotsCompanion(')
          ..write('id: $id, ')
          ..write('takenAt: $takenAt, ')
          ..write('ocrText: $ocrText, ')
          ..write('labels: $labels, ')
          ..write('category: $category, ')
          ..write('isCategoryManual: $isCategoryManual, ')
          ..write('userNote: $userNote, ')
          ..write('isPinned: $isPinned, ')
          ..write('isArchived: $isArchived, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AppSettings extends Table with TableInfo<AppSettings, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AppSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _settingKeyMeta = const VerificationMeta(
    'settingKey',
  );
  late final GeneratedColumn<String> settingKey = GeneratedColumn<String>(
    'setting_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _settingValueMeta = const VerificationMeta(
    'settingValue',
  );
  late final GeneratedColumn<String> settingValue = GeneratedColumn<String>(
    'setting_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [settingKey, settingValue];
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
    if (data.containsKey('setting_key')) {
      context.handle(
        _settingKeyMeta,
        settingKey.isAcceptableOrUnknown(data['setting_key']!, _settingKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_settingKeyMeta);
    }
    if (data.containsKey('setting_value')) {
      context.handle(
        _settingValueMeta,
        settingValue.isAcceptableOrUnknown(
          data['setting_value']!,
          _settingValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_settingValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {settingKey};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      settingKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}setting_key'],
      )!,
      settingValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}setting_value'],
      )!,
    );
  }

  @override
  AppSettings createAlias(String alias) {
    return AppSettings(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String settingKey;
  final String settingValue;
  const AppSetting({required this.settingKey, required this.settingValue});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['setting_key'] = Variable<String>(settingKey);
    map['setting_value'] = Variable<String>(settingValue);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      settingKey: Value(settingKey),
      settingValue: Value(settingValue),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      settingKey: serializer.fromJson<String>(json['setting_key']),
      settingValue: serializer.fromJson<String>(json['setting_value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'setting_key': serializer.toJson<String>(settingKey),
      'setting_value': serializer.toJson<String>(settingValue),
    };
  }

  AppSetting copyWith({String? settingKey, String? settingValue}) => AppSetting(
    settingKey: settingKey ?? this.settingKey,
    settingValue: settingValue ?? this.settingValue,
  );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      settingKey: data.settingKey.present
          ? data.settingKey.value
          : this.settingKey,
      settingValue: data.settingValue.present
          ? data.settingValue.value
          : this.settingValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('settingKey: $settingKey, ')
          ..write('settingValue: $settingValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(settingKey, settingValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.settingKey == this.settingKey &&
          other.settingValue == this.settingValue);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> settingKey;
  final Value<String> settingValue;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.settingKey = const Value.absent(),
    this.settingValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String settingKey,
    required String settingValue,
    this.rowid = const Value.absent(),
  }) : settingKey = Value(settingKey),
       settingValue = Value(settingValue);
  static Insertable<AppSetting> custom({
    Expression<String>? settingKey,
    Expression<String>? settingValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (settingKey != null) 'setting_key': settingKey,
      if (settingValue != null) 'setting_value': settingValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? settingKey,
    Value<String>? settingValue,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      settingKey: settingKey ?? this.settingKey,
      settingValue: settingValue ?? this.settingValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (settingKey.present) {
      map['setting_key'] = Variable<String>(settingKey.value);
    }
    if (settingValue.present) {
      map['setting_value'] = Variable<String>(settingValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('settingKey: $settingKey, ')
          ..write('settingValue: $settingValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ScreenshotsFts extends Table
    with
        TableInfo<ScreenshotsFts, ScreenshotsFt>,
        VirtualTableInfo<ScreenshotsFts, ScreenshotsFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ScreenshotsFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ocrTextMeta = const VerificationMeta(
    'ocrText',
  );
  late final GeneratedColumn<String> ocrText = GeneratedColumn<String>(
    'ocr_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _labelsMeta = const VerificationMeta('labels');
  late final GeneratedColumn<String> labels = GeneratedColumn<String>(
    'labels',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _userNoteMeta = const VerificationMeta(
    'userNote',
  );
  late final GeneratedColumn<String> userNote = GeneratedColumn<String>(
    'user_note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [ocrText, labels, category, userNote];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'screenshots_fts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScreenshotsFt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ocr_text')) {
      context.handle(
        _ocrTextMeta,
        ocrText.isAcceptableOrUnknown(data['ocr_text']!, _ocrTextMeta),
      );
    } else if (isInserting) {
      context.missing(_ocrTextMeta);
    }
    if (data.containsKey('labels')) {
      context.handle(
        _labelsMeta,
        labels.isAcceptableOrUnknown(data['labels']!, _labelsMeta),
      );
    } else if (isInserting) {
      context.missing(_labelsMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('user_note')) {
      context.handle(
        _userNoteMeta,
        userNote.isAcceptableOrUnknown(data['user_note']!, _userNoteMeta),
      );
    } else if (isInserting) {
      context.missing(_userNoteMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  ScreenshotsFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScreenshotsFt(
      ocrText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_text'],
      )!,
      labels: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}labels'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      userNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_note'],
      )!,
    );
  }

  @override
  ScreenshotsFts createAlias(String alias) {
    return ScreenshotsFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(ocr_text, labels, category, user_note, content=\'screenshots\', content_rowid=\'rowid\', tokenize=\'unicode61 remove_diacritics 2\', prefix=\'2 3\')';
}

class ScreenshotsFt extends DataClass implements Insertable<ScreenshotsFt> {
  final String ocrText;
  final String labels;
  final String category;
  final String userNote;
  const ScreenshotsFt({
    required this.ocrText,
    required this.labels,
    required this.category,
    required this.userNote,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ocr_text'] = Variable<String>(ocrText);
    map['labels'] = Variable<String>(labels);
    map['category'] = Variable<String>(category);
    map['user_note'] = Variable<String>(userNote);
    return map;
  }

  ScreenshotsFtsCompanion toCompanion(bool nullToAbsent) {
    return ScreenshotsFtsCompanion(
      ocrText: Value(ocrText),
      labels: Value(labels),
      category: Value(category),
      userNote: Value(userNote),
    );
  }

  factory ScreenshotsFt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScreenshotsFt(
      ocrText: serializer.fromJson<String>(json['ocr_text']),
      labels: serializer.fromJson<String>(json['labels']),
      category: serializer.fromJson<String>(json['category']),
      userNote: serializer.fromJson<String>(json['user_note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ocr_text': serializer.toJson<String>(ocrText),
      'labels': serializer.toJson<String>(labels),
      'category': serializer.toJson<String>(category),
      'user_note': serializer.toJson<String>(userNote),
    };
  }

  ScreenshotsFt copyWith({
    String? ocrText,
    String? labels,
    String? category,
    String? userNote,
  }) => ScreenshotsFt(
    ocrText: ocrText ?? this.ocrText,
    labels: labels ?? this.labels,
    category: category ?? this.category,
    userNote: userNote ?? this.userNote,
  );
  ScreenshotsFt copyWithCompanion(ScreenshotsFtsCompanion data) {
    return ScreenshotsFt(
      ocrText: data.ocrText.present ? data.ocrText.value : this.ocrText,
      labels: data.labels.present ? data.labels.value : this.labels,
      category: data.category.present ? data.category.value : this.category,
      userNote: data.userNote.present ? data.userNote.value : this.userNote,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotsFt(')
          ..write('ocrText: $ocrText, ')
          ..write('labels: $labels, ')
          ..write('category: $category, ')
          ..write('userNote: $userNote')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(ocrText, labels, category, userNote);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScreenshotsFt &&
          other.ocrText == this.ocrText &&
          other.labels == this.labels &&
          other.category == this.category &&
          other.userNote == this.userNote);
}

class ScreenshotsFtsCompanion extends UpdateCompanion<ScreenshotsFt> {
  final Value<String> ocrText;
  final Value<String> labels;
  final Value<String> category;
  final Value<String> userNote;
  final Value<int> rowid;
  const ScreenshotsFtsCompanion({
    this.ocrText = const Value.absent(),
    this.labels = const Value.absent(),
    this.category = const Value.absent(),
    this.userNote = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScreenshotsFtsCompanion.insert({
    required String ocrText,
    required String labels,
    required String category,
    required String userNote,
    this.rowid = const Value.absent(),
  }) : ocrText = Value(ocrText),
       labels = Value(labels),
       category = Value(category),
       userNote = Value(userNote);
  static Insertable<ScreenshotsFt> custom({
    Expression<String>? ocrText,
    Expression<String>? labels,
    Expression<String>? category,
    Expression<String>? userNote,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ocrText != null) 'ocr_text': ocrText,
      if (labels != null) 'labels': labels,
      if (category != null) 'category': category,
      if (userNote != null) 'user_note': userNote,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScreenshotsFtsCompanion copyWith({
    Value<String>? ocrText,
    Value<String>? labels,
    Value<String>? category,
    Value<String>? userNote,
    Value<int>? rowid,
  }) {
    return ScreenshotsFtsCompanion(
      ocrText: ocrText ?? this.ocrText,
      labels: labels ?? this.labels,
      category: category ?? this.category,
      userNote: userNote ?? this.userNote,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ocrText.present) {
      map['ocr_text'] = Variable<String>(ocrText.value);
    }
    if (labels.present) {
      map['labels'] = Variable<String>(labels.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (userNote.present) {
      map['user_note'] = Variable<String>(userNote.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScreenshotsFtsCompanion(')
          ..write('ocrText: $ocrText, ')
          ..write('labels: $labels, ')
          ..write('category: $category, ')
          ..write('userNote: $userNote, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final Screenshots screenshots = Screenshots(this);
  late final Index idxScreenshotsQueue = Index(
    'idx_screenshots_queue',
    'CREATE INDEX idx_screenshots_queue ON screenshots (status, taken_at DESC)',
  );
  late final Index idxScreenshotsGallery = Index(
    'idx_screenshots_gallery',
    'CREATE INDEX idx_screenshots_gallery ON screenshots (is_archived, is_pinned DESC, taken_at DESC)',
  );
  late final Index idxScreenshotsCategory = Index(
    'idx_screenshots_category',
    'CREATE INDEX idx_screenshots_category ON screenshots (category)',
  );
  late final AppSettings appSettings = AppSettings(this);
  late final ScreenshotsFts screenshotsFts = ScreenshotsFts(this);
  late final Trigger screenshotsAi = Trigger(
    'CREATE TRIGGER screenshots_ai AFTER INSERT ON screenshots BEGIN INSERT INTO screenshots_fts ("rowid", ocr_text, labels, category, user_note) VALUES (new."rowid", new.ocr_text, new.labels, new.category, new.user_note);END',
    'screenshots_ai',
  );
  late final Trigger screenshotsAd = Trigger(
    'CREATE TRIGGER screenshots_ad AFTER DELETE ON screenshots BEGIN INSERT INTO screenshots_fts (screenshots_fts, "rowid", ocr_text, labels, category, user_note) VALUES (\'delete\', old."rowid", old.ocr_text, old.labels, old.category, old.user_note);END',
    'screenshots_ad',
  );
  late final Trigger screenshotsAu = Trigger(
    'CREATE TRIGGER screenshots_au AFTER UPDATE OF ocr_text, labels, category, user_note ON screenshots BEGIN INSERT INTO screenshots_fts (screenshots_fts, "rowid", ocr_text, labels, category, user_note) VALUES (\'delete\', old."rowid", old.ocr_text, old.labels, old.category, old.user_note);INSERT INTO screenshots_fts ("rowid", ocr_text, labels, category, user_note) VALUES (new."rowid", new.ocr_text, new.labels, new.category, new.user_note);END',
    'screenshots_au',
  );
  Selectable<SearchScreenshotsResult> searchScreenshots(
    String highlightStart,
    String highlightEnd,
    String ftsQuery,
    int includeArchived,
    String category,
    int limit,
    int offset,
  ) {
    return customSelect(
      'SELECT"s"."id" AS "nested_0.id", "s"."taken_at" AS "nested_0.taken_at", "s"."ocr_text" AS "nested_0.ocr_text", "s"."labels" AS "nested_0.labels", "s"."category" AS "nested_0.category", "s"."is_category_manual" AS "nested_0.is_category_manual", "s"."user_note" AS "nested_0.user_note", "s"."is_pinned" AS "nested_0.is_pinned", "s"."is_archived" AS "nested_0.is_archived", "s"."status" AS "nested_0.status", "s"."retry_count" AS "nested_0.retry_count", "s"."indexed_at" AS "nested_0.indexed_at", bm25(screenshots_fts) AS rank, snippet(screenshots_fts, -1, ?1, ?2, \'…\', 16) AS match_snippet FROM screenshots_fts INNER JOIN screenshots AS s ON s."rowid" = screenshots_fts."rowid" WHERE screenshots_fts MATCH ?3 AND(?4 = 1 OR s.is_archived = 0)AND(?5 = \'\' OR s.category = ?5)ORDER BY s.is_pinned DESC, rank ASC, s.taken_at DESC LIMIT ?6 OFFSET ?7',
      variables: [
        Variable<String>(highlightStart),
        Variable<String>(highlightEnd),
        Variable<String>(ftsQuery),
        Variable<int>(includeArchived),
        Variable<String>(category),
        Variable<int>(limit),
        Variable<int>(offset),
      ],
      readsFrom: {screenshotsFts, screenshots},
    ).asyncMap(
      (QueryRow row) async => SearchScreenshotsResult(
        s: await screenshots.mapFromRow(row, tablePrefix: 'nested_0'),
        rank: row.read<double>('rank'),
        matchSnippet: row.readNullable<String>('match_snippet'),
      ),
    );
  }

  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    screenshots,
    idxScreenshotsQueue,
    idxScreenshotsGallery,
    idxScreenshotsCategory,
    appSettings,
    screenshotsFts,
    screenshotsAi,
    screenshotsAd,
    screenshotsAu,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'screenshots',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [TableUpdate('screenshots_fts', kind: UpdateKind.insert)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'screenshots',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('screenshots_fts', kind: UpdateKind.insert)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'screenshots',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('screenshots_fts', kind: UpdateKind.insert)],
    ),
  ]);
}

typedef $ScreenshotsCreateCompanionBuilder =
    ScreenshotsCompanion Function({
      required String id,
      required DateTime takenAt,
      Value<String> ocrText,
      Value<String> labels,
      Value<String> category,
      Value<bool> isCategoryManual,
      Value<String> userNote,
      Value<bool> isPinned,
      Value<bool> isArchived,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> indexedAt,
      Value<int> rowid,
    });
typedef $ScreenshotsUpdateCompanionBuilder =
    ScreenshotsCompanion Function({
      Value<String> id,
      Value<DateTime> takenAt,
      Value<String> ocrText,
      Value<String> labels,
      Value<String> category,
      Value<bool> isCategoryManual,
      Value<String> userNote,
      Value<bool> isPinned,
      Value<bool> isArchived,
      Value<String> status,
      Value<int> retryCount,
      Value<DateTime?> indexedAt,
      Value<int> rowid,
    });

class $ScreenshotsFilterComposer extends Composer<_$AppDatabase, Screenshots> {
  $ScreenshotsFilterComposer({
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

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labels => $composableBuilder(
    column: $table.labels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCategoryManual => $composableBuilder(
    column: $table.isCategoryManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userNote => $composableBuilder(
    column: $table.userNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScreenshotsOrderingComposer
    extends Composer<_$AppDatabase, Screenshots> {
  $ScreenshotsOrderingComposer({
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

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labels => $composableBuilder(
    column: $table.labels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCategoryManual => $composableBuilder(
    column: $table.isCategoryManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userNote => $composableBuilder(
    column: $table.userNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScreenshotsAnnotationComposer
    extends Composer<_$AppDatabase, Screenshots> {
  $ScreenshotsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<String> get ocrText =>
      $composableBuilder(column: $table.ocrText, builder: (column) => column);

  GeneratedColumn<String> get labels =>
      $composableBuilder(column: $table.labels, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get isCategoryManual => $composableBuilder(
    column: $table.isCategoryManual,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userNote =>
      $composableBuilder(column: $table.userNote, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => column);
}

class $ScreenshotsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          Screenshots,
          Screenshot,
          $ScreenshotsFilterComposer,
          $ScreenshotsOrderingComposer,
          $ScreenshotsAnnotationComposer,
          $ScreenshotsCreateCompanionBuilder,
          $ScreenshotsUpdateCompanionBuilder,
          (Screenshot, BaseReferences<_$AppDatabase, Screenshots, Screenshot>),
          Screenshot,
          PrefetchHooks Function()
        > {
  $ScreenshotsTableManager(_$AppDatabase db, Screenshots table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScreenshotsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScreenshotsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScreenshotsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> takenAt = const Value.absent(),
                Value<String> ocrText = const Value.absent(),
                Value<String> labels = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> isCategoryManual = const Value.absent(),
                Value<String> userNote = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsCompanion(
                id: id,
                takenAt: takenAt,
                ocrText: ocrText,
                labels: labels,
                category: category,
                isCategoryManual: isCategoryManual,
                userNote: userNote,
                isPinned: isPinned,
                isArchived: isArchived,
                status: status,
                retryCount: retryCount,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime takenAt,
                Value<String> ocrText = const Value.absent(),
                Value<String> labels = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> isCategoryManual = const Value.absent(),
                Value<String> userNote = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsCompanion.insert(
                id: id,
                takenAt: takenAt,
                ocrText: ocrText,
                labels: labels,
                category: category,
                isCategoryManual: isCategoryManual,
                userNote: userNote,
                isPinned: isPinned,
                isArchived: isArchived,
                status: status,
                retryCount: retryCount,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScreenshotsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      Screenshots,
      Screenshot,
      $ScreenshotsFilterComposer,
      $ScreenshotsOrderingComposer,
      $ScreenshotsAnnotationComposer,
      $ScreenshotsCreateCompanionBuilder,
      $ScreenshotsUpdateCompanionBuilder,
      (Screenshot, BaseReferences<_$AppDatabase, Screenshots, Screenshot>),
      Screenshot,
      PrefetchHooks Function()
    >;
typedef $AppSettingsCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String settingKey,
      required String settingValue,
      Value<int> rowid,
    });
typedef $AppSettingsUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> settingKey,
      Value<String> settingValue,
      Value<int> rowid,
    });

class $AppSettingsFilterComposer extends Composer<_$AppDatabase, AppSettings> {
  $AppSettingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get settingKey => $composableBuilder(
    column: $table.settingKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settingValue => $composableBuilder(
    column: $table.settingValue,
    builder: (column) => ColumnFilters(column),
  );
}

class $AppSettingsOrderingComposer
    extends Composer<_$AppDatabase, AppSettings> {
  $AppSettingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get settingKey => $composableBuilder(
    column: $table.settingKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settingValue => $composableBuilder(
    column: $table.settingValue,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AppSettingsAnnotationComposer
    extends Composer<_$AppDatabase, AppSettings> {
  $AppSettingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get settingKey => $composableBuilder(
    column: $table.settingKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get settingValue => $composableBuilder(
    column: $table.settingValue,
    builder: (column) => column,
  );
}

class $AppSettingsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AppSettings,
          AppSetting,
          $AppSettingsFilterComposer,
          $AppSettingsOrderingComposer,
          $AppSettingsAnnotationComposer,
          $AppSettingsCreateCompanionBuilder,
          $AppSettingsUpdateCompanionBuilder,
          (AppSetting, BaseReferences<_$AppDatabase, AppSettings, AppSetting>),
          AppSetting,
          PrefetchHooks Function()
        > {
  $AppSettingsTableManager(_$AppDatabase db, AppSettings table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AppSettingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AppSettingsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AppSettingsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> settingKey = const Value.absent(),
                Value<String> settingValue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                settingKey: settingKey,
                settingValue: settingValue,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String settingKey,
                required String settingValue,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                settingKey: settingKey,
                settingValue: settingValue,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AppSettingsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AppSettings,
      AppSetting,
      $AppSettingsFilterComposer,
      $AppSettingsOrderingComposer,
      $AppSettingsAnnotationComposer,
      $AppSettingsCreateCompanionBuilder,
      $AppSettingsUpdateCompanionBuilder,
      (AppSetting, BaseReferences<_$AppDatabase, AppSettings, AppSetting>),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $ScreenshotsFtsCreateCompanionBuilder =
    ScreenshotsFtsCompanion Function({
      required String ocrText,
      required String labels,
      required String category,
      required String userNote,
      Value<int> rowid,
    });
typedef $ScreenshotsFtsUpdateCompanionBuilder =
    ScreenshotsFtsCompanion Function({
      Value<String> ocrText,
      Value<String> labels,
      Value<String> category,
      Value<String> userNote,
      Value<int> rowid,
    });

class $ScreenshotsFtsFilterComposer
    extends Composer<_$AppDatabase, ScreenshotsFts> {
  $ScreenshotsFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labels => $composableBuilder(
    column: $table.labels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userNote => $composableBuilder(
    column: $table.userNote,
    builder: (column) => ColumnFilters(column),
  );
}

class $ScreenshotsFtsOrderingComposer
    extends Composer<_$AppDatabase, ScreenshotsFts> {
  $ScreenshotsFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labels => $composableBuilder(
    column: $table.labels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userNote => $composableBuilder(
    column: $table.userNote,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ScreenshotsFtsAnnotationComposer
    extends Composer<_$AppDatabase, ScreenshotsFts> {
  $ScreenshotsFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ocrText =>
      $composableBuilder(column: $table.ocrText, builder: (column) => column);

  GeneratedColumn<String> get labels =>
      $composableBuilder(column: $table.labels, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get userNote =>
      $composableBuilder(column: $table.userNote, builder: (column) => column);
}

class $ScreenshotsFtsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ScreenshotsFts,
          ScreenshotsFt,
          $ScreenshotsFtsFilterComposer,
          $ScreenshotsFtsOrderingComposer,
          $ScreenshotsFtsAnnotationComposer,
          $ScreenshotsFtsCreateCompanionBuilder,
          $ScreenshotsFtsUpdateCompanionBuilder,
          (
            ScreenshotsFt,
            BaseReferences<_$AppDatabase, ScreenshotsFts, ScreenshotsFt>,
          ),
          ScreenshotsFt,
          PrefetchHooks Function()
        > {
  $ScreenshotsFtsTableManager(_$AppDatabase db, ScreenshotsFts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ScreenshotsFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ScreenshotsFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ScreenshotsFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ocrText = const Value.absent(),
                Value<String> labels = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> userNote = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsFtsCompanion(
                ocrText: ocrText,
                labels: labels,
                category: category,
                userNote: userNote,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String ocrText,
                required String labels,
                required String category,
                required String userNote,
                Value<int> rowid = const Value.absent(),
              }) => ScreenshotsFtsCompanion.insert(
                ocrText: ocrText,
                labels: labels,
                category: category,
                userNote: userNote,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ScreenshotsFtsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ScreenshotsFts,
      ScreenshotsFt,
      $ScreenshotsFtsFilterComposer,
      $ScreenshotsFtsOrderingComposer,
      $ScreenshotsFtsAnnotationComposer,
      $ScreenshotsFtsCreateCompanionBuilder,
      $ScreenshotsFtsUpdateCompanionBuilder,
      (
        ScreenshotsFt,
        BaseReferences<_$AppDatabase, ScreenshotsFts, ScreenshotsFt>,
      ),
      ScreenshotsFt,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $ScreenshotsTableManager get screenshots =>
      $ScreenshotsTableManager(_db, _db.screenshots);
  $AppSettingsTableManager get appSettings =>
      $AppSettingsTableManager(_db, _db.appSettings);
  $ScreenshotsFtsTableManager get screenshotsFts =>
      $ScreenshotsFtsTableManager(_db, _db.screenshotsFts);
}

class SearchScreenshotsResult {
  final Screenshot s;
  final double rank;
  final String? matchSnippet;
  SearchScreenshotsResult({
    required this.s,
    required this.rank,
    this.matchSnippet,
  });
}
