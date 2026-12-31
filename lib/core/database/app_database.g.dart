// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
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
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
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
  final DateTime updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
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
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UsageCacheTable extends UsageCache
    with TableInfo<$UsageCacheTable, UsageCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsageCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _usageDateMeta = const VerificationMeta(
    'usageDate',
  );
  @override
  late final GeneratedColumn<DateTime> usageDate = GeneratedColumn<DateTime>(
    'usage_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dailyLimitMeta = const VerificationMeta(
    'dailyLimit',
  );
  @override
  late final GeneratedColumn<int> dailyLimit = GeneratedColumn<int>(
    'daily_limit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usedCountMeta = const VerificationMeta(
    'usedCount',
  );
  @override
  late final GeneratedColumn<int> usedCount = GeneratedColumn<int>(
    'used_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remainingCountMeta = const VerificationMeta(
    'remainingCount',
  );
  @override
  late final GeneratedColumn<int> remainingCount = GeneratedColumn<int>(
    'remaining_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resetsAtMeta = const VerificationMeta(
    'resetsAt',
  );
  @override
  late final GeneratedColumn<DateTime> resetsAt = GeneratedColumn<DateTime>(
    'resets_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    usageDate,
    dailyLimit,
    usedCount,
    remainingCount,
    resetsAt,
    lastSyncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'usage_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsageCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('usage_date')) {
      context.handle(
        _usageDateMeta,
        usageDate.isAcceptableOrUnknown(data['usage_date']!, _usageDateMeta),
      );
    } else if (isInserting) {
      context.missing(_usageDateMeta);
    }
    if (data.containsKey('daily_limit')) {
      context.handle(
        _dailyLimitMeta,
        dailyLimit.isAcceptableOrUnknown(data['daily_limit']!, _dailyLimitMeta),
      );
    } else if (isInserting) {
      context.missing(_dailyLimitMeta);
    }
    if (data.containsKey('used_count')) {
      context.handle(
        _usedCountMeta,
        usedCount.isAcceptableOrUnknown(data['used_count']!, _usedCountMeta),
      );
    } else if (isInserting) {
      context.missing(_usedCountMeta);
    }
    if (data.containsKey('remaining_count')) {
      context.handle(
        _remainingCountMeta,
        remainingCount.isAcceptableOrUnknown(
          data['remaining_count']!,
          _remainingCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remainingCountMeta);
    }
    if (data.containsKey('resets_at')) {
      context.handle(
        _resetsAtMeta,
        resetsAt.isAcceptableOrUnknown(data['resets_at']!, _resetsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_resetsAtMeta);
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {usageDate};
  @override
  UsageCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsageCacheData(
      usageDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}usage_date'],
      )!,
      dailyLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_limit'],
      )!,
      usedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}used_count'],
      )!,
      remainingCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remaining_count'],
      )!,
      resetsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}resets_at'],
      )!,
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
    );
  }

  @override
  $UsageCacheTable createAlias(String alias) {
    return $UsageCacheTable(attachedDatabase, alias);
  }
}

class UsageCacheData extends DataClass implements Insertable<UsageCacheData> {
  final DateTime usageDate;
  final int dailyLimit;
  final int usedCount;
  final int remainingCount;
  final DateTime resetsAt;
  final DateTime? lastSyncedAt;
  const UsageCacheData({
    required this.usageDate,
    required this.dailyLimit,
    required this.usedCount,
    required this.remainingCount,
    required this.resetsAt,
    this.lastSyncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['usage_date'] = Variable<DateTime>(usageDate);
    map['daily_limit'] = Variable<int>(dailyLimit);
    map['used_count'] = Variable<int>(usedCount);
    map['remaining_count'] = Variable<int>(remainingCount);
    map['resets_at'] = Variable<DateTime>(resetsAt);
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    return map;
  }

  UsageCacheCompanion toCompanion(bool nullToAbsent) {
    return UsageCacheCompanion(
      usageDate: Value(usageDate),
      dailyLimit: Value(dailyLimit),
      usedCount: Value(usedCount),
      remainingCount: Value(remainingCount),
      resetsAt: Value(resetsAt),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
    );
  }

  factory UsageCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsageCacheData(
      usageDate: serializer.fromJson<DateTime>(json['usageDate']),
      dailyLimit: serializer.fromJson<int>(json['dailyLimit']),
      usedCount: serializer.fromJson<int>(json['usedCount']),
      remainingCount: serializer.fromJson<int>(json['remainingCount']),
      resetsAt: serializer.fromJson<DateTime>(json['resetsAt']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'usageDate': serializer.toJson<DateTime>(usageDate),
      'dailyLimit': serializer.toJson<int>(dailyLimit),
      'usedCount': serializer.toJson<int>(usedCount),
      'remainingCount': serializer.toJson<int>(remainingCount),
      'resetsAt': serializer.toJson<DateTime>(resetsAt),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
    };
  }

  UsageCacheData copyWith({
    DateTime? usageDate,
    int? dailyLimit,
    int? usedCount,
    int? remainingCount,
    DateTime? resetsAt,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
  }) => UsageCacheData(
    usageDate: usageDate ?? this.usageDate,
    dailyLimit: dailyLimit ?? this.dailyLimit,
    usedCount: usedCount ?? this.usedCount,
    remainingCount: remainingCount ?? this.remainingCount,
    resetsAt: resetsAt ?? this.resetsAt,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
  );
  UsageCacheData copyWithCompanion(UsageCacheCompanion data) {
    return UsageCacheData(
      usageDate: data.usageDate.present ? data.usageDate.value : this.usageDate,
      dailyLimit: data.dailyLimit.present
          ? data.dailyLimit.value
          : this.dailyLimit,
      usedCount: data.usedCount.present ? data.usedCount.value : this.usedCount,
      remainingCount: data.remainingCount.present
          ? data.remainingCount.value
          : this.remainingCount,
      resetsAt: data.resetsAt.present ? data.resetsAt.value : this.resetsAt,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsageCacheData(')
          ..write('usageDate: $usageDate, ')
          ..write('dailyLimit: $dailyLimit, ')
          ..write('usedCount: $usedCount, ')
          ..write('remainingCount: $remainingCount, ')
          ..write('resetsAt: $resetsAt, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    usageDate,
    dailyLimit,
    usedCount,
    remainingCount,
    resetsAt,
    lastSyncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsageCacheData &&
          other.usageDate == this.usageDate &&
          other.dailyLimit == this.dailyLimit &&
          other.usedCount == this.usedCount &&
          other.remainingCount == this.remainingCount &&
          other.resetsAt == this.resetsAt &&
          other.lastSyncedAt == this.lastSyncedAt);
}

class UsageCacheCompanion extends UpdateCompanion<UsageCacheData> {
  final Value<DateTime> usageDate;
  final Value<int> dailyLimit;
  final Value<int> usedCount;
  final Value<int> remainingCount;
  final Value<DateTime> resetsAt;
  final Value<DateTime?> lastSyncedAt;
  final Value<int> rowid;
  const UsageCacheCompanion({
    this.usageDate = const Value.absent(),
    this.dailyLimit = const Value.absent(),
    this.usedCount = const Value.absent(),
    this.remainingCount = const Value.absent(),
    this.resetsAt = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsageCacheCompanion.insert({
    required DateTime usageDate,
    required int dailyLimit,
    required int usedCount,
    required int remainingCount,
    required DateTime resetsAt,
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : usageDate = Value(usageDate),
       dailyLimit = Value(dailyLimit),
       usedCount = Value(usedCount),
       remainingCount = Value(remainingCount),
       resetsAt = Value(resetsAt);
  static Insertable<UsageCacheData> custom({
    Expression<DateTime>? usageDate,
    Expression<int>? dailyLimit,
    Expression<int>? usedCount,
    Expression<int>? remainingCount,
    Expression<DateTime>? resetsAt,
    Expression<DateTime>? lastSyncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (usageDate != null) 'usage_date': usageDate,
      if (dailyLimit != null) 'daily_limit': dailyLimit,
      if (usedCount != null) 'used_count': usedCount,
      if (remainingCount != null) 'remaining_count': remainingCount,
      if (resetsAt != null) 'resets_at': resetsAt,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsageCacheCompanion copyWith({
    Value<DateTime>? usageDate,
    Value<int>? dailyLimit,
    Value<int>? usedCount,
    Value<int>? remainingCount,
    Value<DateTime>? resetsAt,
    Value<DateTime?>? lastSyncedAt,
    Value<int>? rowid,
  }) {
    return UsageCacheCompanion(
      usageDate: usageDate ?? this.usageDate,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      usedCount: usedCount ?? this.usedCount,
      remainingCount: remainingCount ?? this.remainingCount,
      resetsAt: resetsAt ?? this.resetsAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (usageDate.present) {
      map['usage_date'] = Variable<DateTime>(usageDate.value);
    }
    if (dailyLimit.present) {
      map['daily_limit'] = Variable<int>(dailyLimit.value);
    }
    if (usedCount.present) {
      map['used_count'] = Variable<int>(usedCount.value);
    }
    if (remainingCount.present) {
      map['remaining_count'] = Variable<int>(remainingCount.value);
    }
    if (resetsAt.present) {
      map['resets_at'] = Variable<DateTime>(resetsAt.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsageCacheCompanion(')
          ..write('usageDate: $usageDate, ')
          ..write('dailyLimit: $dailyLimit, ')
          ..write('usedCount: $usedCount, ')
          ..write('remainingCount: $remainingCount, ')
          ..write('resetsAt: $resetsAt, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RemindersTable extends Reminders
    with TableInfo<$RemindersTable, ReminderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RemindersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventDateMeta = const VerificationMeta(
    'eventDate',
  );
  @override
  late final GeneratedColumn<DateTime> eventDate = GeneratedColumn<DateTime>(
    'event_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventMinuteOfDayMeta = const VerificationMeta(
    'eventMinuteOfDay',
  );
  @override
  late final GeneratedColumn<int> eventMinuteOfDay = GeneratedColumn<int>(
    'event_minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReminderStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ReminderStatus>($RemindersTable.$converterstatus);
  static const VerificationMeta _isManualMeta = const VerificationMeta(
    'isManual',
  );
  @override
  late final GeneratedColumn<bool> isManual = GeneratedColumn<bool>(
    'is_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_manual" IN (0, 1))',
    ),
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
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    description,
    eventDate,
    eventMinuteOfDay,
    status,
    isManual,
    createdAt,
    updatedAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminders';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderRow> instance, {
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
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('event_date')) {
      context.handle(
        _eventDateMeta,
        eventDate.isAcceptableOrUnknown(data['event_date']!, _eventDateMeta),
      );
    } else if (isInserting) {
      context.missing(_eventDateMeta);
    }
    if (data.containsKey('event_minute_of_day')) {
      context.handle(
        _eventMinuteOfDayMeta,
        eventMinuteOfDay.isAcceptableOrUnknown(
          data['event_minute_of_day']!,
          _eventMinuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('is_manual')) {
      context.handle(
        _isManualMeta,
        isManual.isAcceptableOrUnknown(data['is_manual']!, _isManualMeta),
      );
    } else if (isInserting) {
      context.missing(_isManualMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      eventDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}event_date'],
      )!,
      eventMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_minute_of_day'],
      ),
      status: $RemindersTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      isManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_manual'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $RemindersTable createAlias(String alias) {
    return $RemindersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReminderStatus, String, String> $converterstatus =
      const EnumNameConverter<ReminderStatus>(ReminderStatus.values);
}

class ReminderRow extends DataClass implements Insertable<ReminderRow> {
  final String id;

  /// Editable by the user; prefilled from the document's title when created
  /// from a date (F09-T03).
  final String title;

  /// The user's own note — «ملاحظة». `null` until they write one.
  final String? description;

  /// The calendar day the *event* falls on — the deadline or appointment
  /// itself, not when the notification fires. Stored the same way
  /// `DocumentDates.date` is: the day as printed, with no timezone
  /// conversion (`document_date_label.dart`).
  final DateTime eventDate;

  /// Minutes since midnight on [eventDate], or `null` when the paper gave no
  /// hour (F09-T05/T06). Never guessed — a missing time stays missing here
  /// even though every alert on the reminder still needs a real clock time.
  final int? eventMinuteOfDay;
  final ReminderStatus status;

  /// `true` for a hand-entered reminder (F09-T04), `false` for one created
  /// from a document's date (F09-T03). Drives copy ("من ورقة" vs plain) but
  /// nothing structural — both kinds share every other column.
  final bool isManual;
  final DateTime createdAt;

  /// Last edit to title, description, event fields, or its alert set.
  final DateTime updatedAt;

  /// When [status] became [ReminderStatus.completed]. `null` while pending.
  final DateTime? completedAt;
  const ReminderRow({
    required this.id,
    required this.title,
    this.description,
    required this.eventDate,
    this.eventMinuteOfDay,
    required this.status,
    required this.isManual,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['event_date'] = Variable<DateTime>(eventDate);
    if (!nullToAbsent || eventMinuteOfDay != null) {
      map['event_minute_of_day'] = Variable<int>(eventMinuteOfDay);
    }
    {
      map['status'] = Variable<String>(
        $RemindersTable.$converterstatus.toSql(status),
      );
    }
    map['is_manual'] = Variable<bool>(isManual);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  RemindersCompanion toCompanion(bool nullToAbsent) {
    return RemindersCompanion(
      id: Value(id),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      eventDate: Value(eventDate),
      eventMinuteOfDay: eventMinuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(eventMinuteOfDay),
      status: Value(status),
      isManual: Value(isManual),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory ReminderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      eventDate: serializer.fromJson<DateTime>(json['eventDate']),
      eventMinuteOfDay: serializer.fromJson<int?>(json['eventMinuteOfDay']),
      status: $RemindersTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      isManual: serializer.fromJson<bool>(json['isManual']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'eventDate': serializer.toJson<DateTime>(eventDate),
      'eventMinuteOfDay': serializer.toJson<int?>(eventMinuteOfDay),
      'status': serializer.toJson<String>(
        $RemindersTable.$converterstatus.toJson(status),
      ),
      'isManual': serializer.toJson<bool>(isManual),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  ReminderRow copyWith({
    String? id,
    String? title,
    Value<String?> description = const Value.absent(),
    DateTime? eventDate,
    Value<int?> eventMinuteOfDay = const Value.absent(),
    ReminderStatus? status,
    bool? isManual,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> completedAt = const Value.absent(),
  }) => ReminderRow(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    eventDate: eventDate ?? this.eventDate,
    eventMinuteOfDay: eventMinuteOfDay.present
        ? eventMinuteOfDay.value
        : this.eventMinuteOfDay,
    status: status ?? this.status,
    isManual: isManual ?? this.isManual,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  ReminderRow copyWithCompanion(RemindersCompanion data) {
    return ReminderRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      eventDate: data.eventDate.present ? data.eventDate.value : this.eventDate,
      eventMinuteOfDay: data.eventMinuteOfDay.present
          ? data.eventMinuteOfDay.value
          : this.eventMinuteOfDay,
      status: data.status.present ? data.status.value : this.status,
      isManual: data.isManual.present ? data.isManual.value : this.isManual,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('eventDate: $eventDate, ')
          ..write('eventMinuteOfDay: $eventMinuteOfDay, ')
          ..write('status: $status, ')
          ..write('isManual: $isManual, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    eventDate,
    eventMinuteOfDay,
    status,
    isManual,
    createdAt,
    updatedAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.eventDate == this.eventDate &&
          other.eventMinuteOfDay == this.eventMinuteOfDay &&
          other.status == this.status &&
          other.isManual == this.isManual &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt);
}

class RemindersCompanion extends UpdateCompanion<ReminderRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> description;
  final Value<DateTime> eventDate;
  final Value<int?> eventMinuteOfDay;
  final Value<ReminderStatus> status;
  final Value<bool> isManual;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> completedAt;
  final Value<int> rowid;
  const RemindersCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.eventDate = const Value.absent(),
    this.eventMinuteOfDay = const Value.absent(),
    this.status = const Value.absent(),
    this.isManual = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RemindersCompanion.insert({
    required String id,
    required String title,
    this.description = const Value.absent(),
    required DateTime eventDate,
    this.eventMinuteOfDay = const Value.absent(),
    required ReminderStatus status,
    required bool isManual,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       eventDate = Value(eventDate),
       status = Value(status),
       isManual = Value(isManual),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ReminderRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<DateTime>? eventDate,
    Expression<int>? eventMinuteOfDay,
    Expression<String>? status,
    Expression<bool>? isManual,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (eventDate != null) 'event_date': eventDate,
      if (eventMinuteOfDay != null) 'event_minute_of_day': eventMinuteOfDay,
      if (status != null) 'status': status,
      if (isManual != null) 'is_manual': isManual,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RemindersCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? description,
    Value<DateTime>? eventDate,
    Value<int?>? eventMinuteOfDay,
    Value<ReminderStatus>? status,
    Value<bool>? isManual,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? completedAt,
    Value<int>? rowid,
  }) {
    return RemindersCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      eventMinuteOfDay: eventMinuteOfDay ?? this.eventMinuteOfDay,
      status: status ?? this.status,
      isManual: isManual ?? this.isManual,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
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
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (eventDate.present) {
      map['event_date'] = Variable<DateTime>(eventDate.value);
    }
    if (eventMinuteOfDay.present) {
      map['event_minute_of_day'] = Variable<int>(eventMinuteOfDay.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $RemindersTable.$converterstatus.toSql(status.value),
      );
    }
    if (isManual.present) {
      map['is_manual'] = Variable<bool>(isManual.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RemindersCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('eventDate: $eventDate, ')
          ..write('eventMinuteOfDay: $eventMinuteOfDay, ')
          ..write('status: $status, ')
          ..write('isManual: $isManual, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderAlertsTable extends ReminderAlerts
    with TableInfo<$ReminderAlertsTable, ReminderAlertRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderAlertsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderIdMeta = const VerificationMeta(
    'reminderId',
  );
  @override
  late final GeneratedColumn<String> reminderId = GeneratedColumn<String>(
    'reminder_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reminders (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notificationIdMeta = const VerificationMeta(
    'notificationId',
  );
  @override
  late final GeneratedColumn<int> notificationId = GeneratedColumn<int>(
    'notification_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReminderAlertStatus, String>
  status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ReminderAlertStatus>($ReminderAlertsTable.$converterstatus);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reminderId,
    scheduledAt,
    notificationId,
    status,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_alerts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReminderAlertRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('reminder_id')) {
      context.handle(
        _reminderIdMeta,
        reminderId.isAcceptableOrUnknown(data['reminder_id']!, _reminderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reminderIdMeta);
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('notification_id')) {
      context.handle(
        _notificationIdMeta,
        notificationId.isAcceptableOrUnknown(
          data['notification_id']!,
          _notificationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationIdMeta);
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
  ReminderAlertRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderAlertRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      reminderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reminder_id'],
      )!,
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_at'],
      )!,
      notificationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notification_id'],
      )!,
      status: $ReminderAlertsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ReminderAlertsTable createAlias(String alias) {
    return $ReminderAlertsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ReminderAlertStatus, String, String>
  $converterstatus = const EnumNameConverter<ReminderAlertStatus>(
    ReminderAlertStatus.values,
  );
}

class ReminderAlertRow extends DataClass
    implements Insertable<ReminderAlertRow> {
  final String id;
  final String reminderId;
  final DateTime scheduledAt;

  /// The id this alert was handed to `flutter_local_notifications` under —
  /// needed to cancel or reschedule the exact OS-side alarm later (F09-T10).
  /// A stable positive hash of [id] rather than a fresh int, so recomputing
  /// it never requires a lookup.
  final int notificationId;
  final ReminderAlertStatus status;
  final DateTime createdAt;
  const ReminderAlertRow({
    required this.id,
    required this.reminderId,
    required this.scheduledAt,
    required this.notificationId,
    required this.status,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['reminder_id'] = Variable<String>(reminderId);
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    map['notification_id'] = Variable<int>(notificationId);
    {
      map['status'] = Variable<String>(
        $ReminderAlertsTable.$converterstatus.toSql(status),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ReminderAlertsCompanion toCompanion(bool nullToAbsent) {
    return ReminderAlertsCompanion(
      id: Value(id),
      reminderId: Value(reminderId),
      scheduledAt: Value(scheduledAt),
      notificationId: Value(notificationId),
      status: Value(status),
      createdAt: Value(createdAt),
    );
  }

  factory ReminderAlertRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderAlertRow(
      id: serializer.fromJson<String>(json['id']),
      reminderId: serializer.fromJson<String>(json['reminderId']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      notificationId: serializer.fromJson<int>(json['notificationId']),
      status: $ReminderAlertsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reminderId': serializer.toJson<String>(reminderId),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'notificationId': serializer.toJson<int>(notificationId),
      'status': serializer.toJson<String>(
        $ReminderAlertsTable.$converterstatus.toJson(status),
      ),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ReminderAlertRow copyWith({
    String? id,
    String? reminderId,
    DateTime? scheduledAt,
    int? notificationId,
    ReminderAlertStatus? status,
    DateTime? createdAt,
  }) => ReminderAlertRow(
    id: id ?? this.id,
    reminderId: reminderId ?? this.reminderId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    notificationId: notificationId ?? this.notificationId,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
  ReminderAlertRow copyWithCompanion(ReminderAlertsCompanion data) {
    return ReminderAlertRow(
      id: data.id.present ? data.id.value : this.id,
      reminderId: data.reminderId.present
          ? data.reminderId.value
          : this.reminderId,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
      notificationId: data.notificationId.present
          ? data.notificationId.value
          : this.notificationId,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderAlertRow(')
          ..write('id: $id, ')
          ..write('reminderId: $reminderId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('notificationId: $notificationId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reminderId,
    scheduledAt,
    notificationId,
    status,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderAlertRow &&
          other.id == this.id &&
          other.reminderId == this.reminderId &&
          other.scheduledAt == this.scheduledAt &&
          other.notificationId == this.notificationId &&
          other.status == this.status &&
          other.createdAt == this.createdAt);
}

class ReminderAlertsCompanion extends UpdateCompanion<ReminderAlertRow> {
  final Value<String> id;
  final Value<String> reminderId;
  final Value<DateTime> scheduledAt;
  final Value<int> notificationId;
  final Value<ReminderAlertStatus> status;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ReminderAlertsCompanion({
    this.id = const Value.absent(),
    this.reminderId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.notificationId = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderAlertsCompanion.insert({
    required String id,
    required String reminderId,
    required DateTime scheduledAt,
    required int notificationId,
    required ReminderAlertStatus status,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       reminderId = Value(reminderId),
       scheduledAt = Value(scheduledAt),
       notificationId = Value(notificationId),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<ReminderAlertRow> custom({
    Expression<String>? id,
    Expression<String>? reminderId,
    Expression<DateTime>? scheduledAt,
    Expression<int>? notificationId,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reminderId != null) 'reminder_id': reminderId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (notificationId != null) 'notification_id': notificationId,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderAlertsCompanion copyWith({
    Value<String>? id,
    Value<String>? reminderId,
    Value<DateTime>? scheduledAt,
    Value<int>? notificationId,
    Value<ReminderAlertStatus>? status,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ReminderAlertsCompanion(
      id: id ?? this.id,
      reminderId: reminderId ?? this.reminderId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      notificationId: notificationId ?? this.notificationId,
      status: status ?? this.status,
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
    if (reminderId.present) {
      map['reminder_id'] = Variable<String>(reminderId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (notificationId.present) {
      map['notification_id'] = Variable<int>(notificationId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ReminderAlertsTable.$converterstatus.toSql(status.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderAlertsCompanion(')
          ..write('id: $id, ')
          ..write('reminderId: $reminderId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('notificationId: $notificationId, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PapersTable extends Papers with TableInfo<$PapersTable, PaperRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PapersTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<PaperStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PaperStatus>($PapersTable.$converterstatus);
  static const VerificationMeta _todoRequiredMeta = const VerificationMeta(
    'todoRequired',
  );
  @override
  late final GeneratedColumn<bool> todoRequired = GeneratedColumn<bool>(
    'todo_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("todo_required" IN (0, 1))',
    ),
  );
  static const VerificationMeta _todoTextMeta = const VerificationMeta(
    'todoText',
  );
  @override
  late final GeneratedColumn<String> todoText = GeneratedColumn<String>(
    'todo_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateDayMeta = const VerificationMeta(
    'dateDay',
  );
  @override
  late final GeneratedColumn<DateTime> dateDay = GeneratedColumn<DateTime>(
    'date_day',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateMinuteOfDayMeta = const VerificationMeta(
    'dateMinuteOfDay',
  );
  @override
  late final GeneratedColumn<int> dateMinuteOfDay = GeneratedColumn<int>(
    'date_minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateTextMeta = const VerificationMeta(
    'dateText',
  );
  @override
  late final GeneratedColumn<String> dateText = GeneratedColumn<String>(
    'date_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cautionTextMeta = const VerificationMeta(
    'cautionText',
  );
  @override
  late final GeneratedColumn<String> cautionText = GeneratedColumn<String>(
    'caution_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contactNameMeta = const VerificationMeta(
    'contactName',
  );
  @override
  late final GeneratedColumn<String> contactName = GeneratedColumn<String>(
    'contact_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contactPhoneMeta = const VerificationMeta(
    'contactPhone',
  );
  @override
  late final GeneratedColumn<String> contactPhone = GeneratedColumn<String>(
    'contact_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placeTextMeta = const VerificationMeta(
    'placeText',
  );
  @override
  late final GeneratedColumn<String> placeText = GeneratedColumn<String>(
    'place_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photographedAtMeta = const VerificationMeta(
    'photographedAt',
  );
  @override
  late final GeneratedColumn<DateTime> photographedAt =
      GeneratedColumn<DateTime>(
        'photographed_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _encryptedImagePathMeta =
      const VerificationMeta('encryptedImagePath');
  @override
  late final GeneratedColumn<String> encryptedImagePath =
      GeneratedColumn<String>(
        'encrypted_image_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _eventDayMeta = const VerificationMeta(
    'eventDay',
  );
  @override
  late final GeneratedColumn<DateTime> eventDay = GeneratedColumn<DateTime>(
    'event_day',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventMinuteOfDayMeta = const VerificationMeta(
    'eventMinuteOfDay',
  );
  @override
  late final GeneratedColumn<int> eventMinuteOfDay = GeneratedColumn<int>(
    'event_minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explainSchemaVersionMeta =
      const VerificationMeta('explainSchemaVersion');
  @override
  late final GeneratedColumn<String> explainSchemaVersion =
      GeneratedColumn<String>(
        'explain_schema_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _voiceEngineMeta = const VerificationMeta(
    'voiceEngine',
  );
  @override
  late final GeneratedColumn<String> voiceEngine = GeneratedColumn<String>(
    'voice_engine',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioSavedMeta = const VerificationMeta(
    'audioSaved',
  );
  @override
  late final GeneratedColumn<bool> audioSaved = GeneratedColumn<bool>(
    'audio_saved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("audio_saved" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _audioVerifiedMeta = const VerificationMeta(
    'audioVerified',
  );
  @override
  late final GeneratedColumn<bool> audioVerified = GeneratedColumn<bool>(
    'audio_verified',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("audio_verified" IN (0, 1))',
    ),
  );
  static const VerificationMeta _audioDurationMsMeta = const VerificationMeta(
    'audioDurationMs',
  );
  @override
  late final GeneratedColumn<int> audioDurationMs = GeneratedColumn<int>(
    'audio_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speechScriptMeta = const VerificationMeta(
    'speechScript',
  );
  @override
  late final GeneratedColumn<String> speechScript = GeneratedColumn<String>(
    'speech_script',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    status,
    todoRequired,
    todoText,
    dateDay,
    dateMinuteOfDay,
    dateText,
    cautionText,
    contactName,
    contactPhone,
    placeText,
    photographedAt,
    savedAt,
    encryptedImagePath,
    eventDay,
    eventMinuteOfDay,
    sessionId,
    explainSchemaVersion,
    voiceEngine,
    audioSaved,
    audioVerified,
    audioDurationMs,
    speechScript,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'papers';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaperRow> instance, {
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
    if (data.containsKey('todo_required')) {
      context.handle(
        _todoRequiredMeta,
        todoRequired.isAcceptableOrUnknown(
          data['todo_required']!,
          _todoRequiredMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_todoRequiredMeta);
    }
    if (data.containsKey('todo_text')) {
      context.handle(
        _todoTextMeta,
        todoText.isAcceptableOrUnknown(data['todo_text']!, _todoTextMeta),
      );
    } else if (isInserting) {
      context.missing(_todoTextMeta);
    }
    if (data.containsKey('date_day')) {
      context.handle(
        _dateDayMeta,
        dateDay.isAcceptableOrUnknown(data['date_day']!, _dateDayMeta),
      );
    }
    if (data.containsKey('date_minute_of_day')) {
      context.handle(
        _dateMinuteOfDayMeta,
        dateMinuteOfDay.isAcceptableOrUnknown(
          data['date_minute_of_day']!,
          _dateMinuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('date_text')) {
      context.handle(
        _dateTextMeta,
        dateText.isAcceptableOrUnknown(data['date_text']!, _dateTextMeta),
      );
    }
    if (data.containsKey('caution_text')) {
      context.handle(
        _cautionTextMeta,
        cautionText.isAcceptableOrUnknown(
          data['caution_text']!,
          _cautionTextMeta,
        ),
      );
    }
    if (data.containsKey('contact_name')) {
      context.handle(
        _contactNameMeta,
        contactName.isAcceptableOrUnknown(
          data['contact_name']!,
          _contactNameMeta,
        ),
      );
    }
    if (data.containsKey('contact_phone')) {
      context.handle(
        _contactPhoneMeta,
        contactPhone.isAcceptableOrUnknown(
          data['contact_phone']!,
          _contactPhoneMeta,
        ),
      );
    }
    if (data.containsKey('place_text')) {
      context.handle(
        _placeTextMeta,
        placeText.isAcceptableOrUnknown(data['place_text']!, _placeTextMeta),
      );
    }
    if (data.containsKey('photographed_at')) {
      context.handle(
        _photographedAtMeta,
        photographedAt.isAcceptableOrUnknown(
          data['photographed_at']!,
          _photographedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_photographedAtMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    if (data.containsKey('encrypted_image_path')) {
      context.handle(
        _encryptedImagePathMeta,
        encryptedImagePath.isAcceptableOrUnknown(
          data['encrypted_image_path']!,
          _encryptedImagePathMeta,
        ),
      );
    }
    if (data.containsKey('event_day')) {
      context.handle(
        _eventDayMeta,
        eventDay.isAcceptableOrUnknown(data['event_day']!, _eventDayMeta),
      );
    }
    if (data.containsKey('event_minute_of_day')) {
      context.handle(
        _eventMinuteOfDayMeta,
        eventMinuteOfDay.isAcceptableOrUnknown(
          data['event_minute_of_day']!,
          _eventMinuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('explain_schema_version')) {
      context.handle(
        _explainSchemaVersionMeta,
        explainSchemaVersion.isAcceptableOrUnknown(
          data['explain_schema_version']!,
          _explainSchemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_explainSchemaVersionMeta);
    }
    if (data.containsKey('voice_engine')) {
      context.handle(
        _voiceEngineMeta,
        voiceEngine.isAcceptableOrUnknown(
          data['voice_engine']!,
          _voiceEngineMeta,
        ),
      );
    }
    if (data.containsKey('audio_saved')) {
      context.handle(
        _audioSavedMeta,
        audioSaved.isAcceptableOrUnknown(data['audio_saved']!, _audioSavedMeta),
      );
    }
    if (data.containsKey('audio_verified')) {
      context.handle(
        _audioVerifiedMeta,
        audioVerified.isAcceptableOrUnknown(
          data['audio_verified']!,
          _audioVerifiedMeta,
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
    if (data.containsKey('speech_script')) {
      context.handle(
        _speechScriptMeta,
        speechScript.isAcceptableOrUnknown(
          data['speech_script']!,
          _speechScriptMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaperRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaperRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      status: $PapersTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      todoRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}todo_required'],
      )!,
      todoText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}todo_text'],
      )!,
      dateDay: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}date_day'],
      ),
      dateMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_minute_of_day'],
      ),
      dateText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_text'],
      ),
      cautionText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caution_text'],
      ),
      contactName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_name'],
      ),
      contactPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_phone'],
      ),
      placeText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place_text'],
      ),
      photographedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}photographed_at'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
      encryptedImagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encrypted_image_path'],
      ),
      eventDay: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}event_day'],
      ),
      eventMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_minute_of_day'],
      ),
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      explainSchemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explain_schema_version'],
      )!,
      voiceEngine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}voice_engine'],
      ),
      audioSaved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}audio_saved'],
      )!,
      audioVerified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}audio_verified'],
      ),
      audioDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}audio_duration_ms'],
      ),
      speechScript: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speech_script'],
      ),
    );
  }

  @override
  $PapersTable createAlias(String alias) {
    return $PapersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PaperStatus, String, String> $converterstatus =
      const EnumNameConverter<PaperStatus>(PaperStatus.values);
}

class PaperRow extends DataClass implements Insertable<PaperRow> {
  final String id;
  final String title;
  final PaperStatus status;
  final bool todoRequired;
  final String todoText;
  final DateTime? dateDay;
  final int? dateMinuteOfDay;
  final String? dateText;
  final String? cautionText;
  final String? contactName;
  final String? contactPhone;
  final String? placeText;
  final DateTime photographedAt;
  final DateTime savedAt;
  final String? encryptedImagePath;
  final DateTime? eventDay;
  final int? eventMinuteOfDay;
  final String sessionId;
  final String explainSchemaVersion;
  final String? voiceEngine;
  final bool audioSaved;
  final bool? audioVerified;
  final int? audioDurationMs;
  final String? speechScript;
  const PaperRow({
    required this.id,
    required this.title,
    required this.status,
    required this.todoRequired,
    required this.todoText,
    this.dateDay,
    this.dateMinuteOfDay,
    this.dateText,
    this.cautionText,
    this.contactName,
    this.contactPhone,
    this.placeText,
    required this.photographedAt,
    required this.savedAt,
    this.encryptedImagePath,
    this.eventDay,
    this.eventMinuteOfDay,
    required this.sessionId,
    required this.explainSchemaVersion,
    this.voiceEngine,
    required this.audioSaved,
    this.audioVerified,
    this.audioDurationMs,
    this.speechScript,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    {
      map['status'] = Variable<String>(
        $PapersTable.$converterstatus.toSql(status),
      );
    }
    map['todo_required'] = Variable<bool>(todoRequired);
    map['todo_text'] = Variable<String>(todoText);
    if (!nullToAbsent || dateDay != null) {
      map['date_day'] = Variable<DateTime>(dateDay);
    }
    if (!nullToAbsent || dateMinuteOfDay != null) {
      map['date_minute_of_day'] = Variable<int>(dateMinuteOfDay);
    }
    if (!nullToAbsent || dateText != null) {
      map['date_text'] = Variable<String>(dateText);
    }
    if (!nullToAbsent || cautionText != null) {
      map['caution_text'] = Variable<String>(cautionText);
    }
    if (!nullToAbsent || contactName != null) {
      map['contact_name'] = Variable<String>(contactName);
    }
    if (!nullToAbsent || contactPhone != null) {
      map['contact_phone'] = Variable<String>(contactPhone);
    }
    if (!nullToAbsent || placeText != null) {
      map['place_text'] = Variable<String>(placeText);
    }
    map['photographed_at'] = Variable<DateTime>(photographedAt);
    map['saved_at'] = Variable<DateTime>(savedAt);
    if (!nullToAbsent || encryptedImagePath != null) {
      map['encrypted_image_path'] = Variable<String>(encryptedImagePath);
    }
    if (!nullToAbsent || eventDay != null) {
      map['event_day'] = Variable<DateTime>(eventDay);
    }
    if (!nullToAbsent || eventMinuteOfDay != null) {
      map['event_minute_of_day'] = Variable<int>(eventMinuteOfDay);
    }
    map['session_id'] = Variable<String>(sessionId);
    map['explain_schema_version'] = Variable<String>(explainSchemaVersion);
    if (!nullToAbsent || voiceEngine != null) {
      map['voice_engine'] = Variable<String>(voiceEngine);
    }
    map['audio_saved'] = Variable<bool>(audioSaved);
    if (!nullToAbsent || audioVerified != null) {
      map['audio_verified'] = Variable<bool>(audioVerified);
    }
    if (!nullToAbsent || audioDurationMs != null) {
      map['audio_duration_ms'] = Variable<int>(audioDurationMs);
    }
    if (!nullToAbsent || speechScript != null) {
      map['speech_script'] = Variable<String>(speechScript);
    }
    return map;
  }

  PapersCompanion toCompanion(bool nullToAbsent) {
    return PapersCompanion(
      id: Value(id),
      title: Value(title),
      status: Value(status),
      todoRequired: Value(todoRequired),
      todoText: Value(todoText),
      dateDay: dateDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dateDay),
      dateMinuteOfDay: dateMinuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dateMinuteOfDay),
      dateText: dateText == null && nullToAbsent
          ? const Value.absent()
          : Value(dateText),
      cautionText: cautionText == null && nullToAbsent
          ? const Value.absent()
          : Value(cautionText),
      contactName: contactName == null && nullToAbsent
          ? const Value.absent()
          : Value(contactName),
      contactPhone: contactPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(contactPhone),
      placeText: placeText == null && nullToAbsent
          ? const Value.absent()
          : Value(placeText),
      photographedAt: Value(photographedAt),
      savedAt: Value(savedAt),
      encryptedImagePath: encryptedImagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(encryptedImagePath),
      eventDay: eventDay == null && nullToAbsent
          ? const Value.absent()
          : Value(eventDay),
      eventMinuteOfDay: eventMinuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(eventMinuteOfDay),
      sessionId: Value(sessionId),
      explainSchemaVersion: Value(explainSchemaVersion),
      voiceEngine: voiceEngine == null && nullToAbsent
          ? const Value.absent()
          : Value(voiceEngine),
      audioSaved: Value(audioSaved),
      audioVerified: audioVerified == null && nullToAbsent
          ? const Value.absent()
          : Value(audioVerified),
      audioDurationMs: audioDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(audioDurationMs),
      speechScript: speechScript == null && nullToAbsent
          ? const Value.absent()
          : Value(speechScript),
    );
  }

  factory PaperRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaperRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      status: $PapersTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      todoRequired: serializer.fromJson<bool>(json['todoRequired']),
      todoText: serializer.fromJson<String>(json['todoText']),
      dateDay: serializer.fromJson<DateTime?>(json['dateDay']),
      dateMinuteOfDay: serializer.fromJson<int?>(json['dateMinuteOfDay']),
      dateText: serializer.fromJson<String?>(json['dateText']),
      cautionText: serializer.fromJson<String?>(json['cautionText']),
      contactName: serializer.fromJson<String?>(json['contactName']),
      contactPhone: serializer.fromJson<String?>(json['contactPhone']),
      placeText: serializer.fromJson<String?>(json['placeText']),
      photographedAt: serializer.fromJson<DateTime>(json['photographedAt']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
      encryptedImagePath: serializer.fromJson<String?>(
        json['encryptedImagePath'],
      ),
      eventDay: serializer.fromJson<DateTime?>(json['eventDay']),
      eventMinuteOfDay: serializer.fromJson<int?>(json['eventMinuteOfDay']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      explainSchemaVersion: serializer.fromJson<String>(
        json['explainSchemaVersion'],
      ),
      voiceEngine: serializer.fromJson<String?>(json['voiceEngine']),
      audioSaved: serializer.fromJson<bool>(json['audioSaved']),
      audioVerified: serializer.fromJson<bool?>(json['audioVerified']),
      audioDurationMs: serializer.fromJson<int?>(json['audioDurationMs']),
      speechScript: serializer.fromJson<String?>(json['speechScript']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'status': serializer.toJson<String>(
        $PapersTable.$converterstatus.toJson(status),
      ),
      'todoRequired': serializer.toJson<bool>(todoRequired),
      'todoText': serializer.toJson<String>(todoText),
      'dateDay': serializer.toJson<DateTime?>(dateDay),
      'dateMinuteOfDay': serializer.toJson<int?>(dateMinuteOfDay),
      'dateText': serializer.toJson<String?>(dateText),
      'cautionText': serializer.toJson<String?>(cautionText),
      'contactName': serializer.toJson<String?>(contactName),
      'contactPhone': serializer.toJson<String?>(contactPhone),
      'placeText': serializer.toJson<String?>(placeText),
      'photographedAt': serializer.toJson<DateTime>(photographedAt),
      'savedAt': serializer.toJson<DateTime>(savedAt),
      'encryptedImagePath': serializer.toJson<String?>(encryptedImagePath),
      'eventDay': serializer.toJson<DateTime?>(eventDay),
      'eventMinuteOfDay': serializer.toJson<int?>(eventMinuteOfDay),
      'sessionId': serializer.toJson<String>(sessionId),
      'explainSchemaVersion': serializer.toJson<String>(explainSchemaVersion),
      'voiceEngine': serializer.toJson<String?>(voiceEngine),
      'audioSaved': serializer.toJson<bool>(audioSaved),
      'audioVerified': serializer.toJson<bool?>(audioVerified),
      'audioDurationMs': serializer.toJson<int?>(audioDurationMs),
      'speechScript': serializer.toJson<String?>(speechScript),
    };
  }

  PaperRow copyWith({
    String? id,
    String? title,
    PaperStatus? status,
    bool? todoRequired,
    String? todoText,
    Value<DateTime?> dateDay = const Value.absent(),
    Value<int?> dateMinuteOfDay = const Value.absent(),
    Value<String?> dateText = const Value.absent(),
    Value<String?> cautionText = const Value.absent(),
    Value<String?> contactName = const Value.absent(),
    Value<String?> contactPhone = const Value.absent(),
    Value<String?> placeText = const Value.absent(),
    DateTime? photographedAt,
    DateTime? savedAt,
    Value<String?> encryptedImagePath = const Value.absent(),
    Value<DateTime?> eventDay = const Value.absent(),
    Value<int?> eventMinuteOfDay = const Value.absent(),
    String? sessionId,
    String? explainSchemaVersion,
    Value<String?> voiceEngine = const Value.absent(),
    bool? audioSaved,
    Value<bool?> audioVerified = const Value.absent(),
    Value<int?> audioDurationMs = const Value.absent(),
    Value<String?> speechScript = const Value.absent(),
  }) => PaperRow(
    id: id ?? this.id,
    title: title ?? this.title,
    status: status ?? this.status,
    todoRequired: todoRequired ?? this.todoRequired,
    todoText: todoText ?? this.todoText,
    dateDay: dateDay.present ? dateDay.value : this.dateDay,
    dateMinuteOfDay: dateMinuteOfDay.present
        ? dateMinuteOfDay.value
        : this.dateMinuteOfDay,
    dateText: dateText.present ? dateText.value : this.dateText,
    cautionText: cautionText.present ? cautionText.value : this.cautionText,
    contactName: contactName.present ? contactName.value : this.contactName,
    contactPhone: contactPhone.present ? contactPhone.value : this.contactPhone,
    placeText: placeText.present ? placeText.value : this.placeText,
    photographedAt: photographedAt ?? this.photographedAt,
    savedAt: savedAt ?? this.savedAt,
    encryptedImagePath: encryptedImagePath.present
        ? encryptedImagePath.value
        : this.encryptedImagePath,
    eventDay: eventDay.present ? eventDay.value : this.eventDay,
    eventMinuteOfDay: eventMinuteOfDay.present
        ? eventMinuteOfDay.value
        : this.eventMinuteOfDay,
    sessionId: sessionId ?? this.sessionId,
    explainSchemaVersion: explainSchemaVersion ?? this.explainSchemaVersion,
    voiceEngine: voiceEngine.present ? voiceEngine.value : this.voiceEngine,
    audioSaved: audioSaved ?? this.audioSaved,
    audioVerified: audioVerified.present
        ? audioVerified.value
        : this.audioVerified,
    audioDurationMs: audioDurationMs.present
        ? audioDurationMs.value
        : this.audioDurationMs,
    speechScript: speechScript.present ? speechScript.value : this.speechScript,
  );
  PaperRow copyWithCompanion(PapersCompanion data) {
    return PaperRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      status: data.status.present ? data.status.value : this.status,
      todoRequired: data.todoRequired.present
          ? data.todoRequired.value
          : this.todoRequired,
      todoText: data.todoText.present ? data.todoText.value : this.todoText,
      dateDay: data.dateDay.present ? data.dateDay.value : this.dateDay,
      dateMinuteOfDay: data.dateMinuteOfDay.present
          ? data.dateMinuteOfDay.value
          : this.dateMinuteOfDay,
      dateText: data.dateText.present ? data.dateText.value : this.dateText,
      cautionText: data.cautionText.present
          ? data.cautionText.value
          : this.cautionText,
      contactName: data.contactName.present
          ? data.contactName.value
          : this.contactName,
      contactPhone: data.contactPhone.present
          ? data.contactPhone.value
          : this.contactPhone,
      placeText: data.placeText.present ? data.placeText.value : this.placeText,
      photographedAt: data.photographedAt.present
          ? data.photographedAt.value
          : this.photographedAt,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      encryptedImagePath: data.encryptedImagePath.present
          ? data.encryptedImagePath.value
          : this.encryptedImagePath,
      eventDay: data.eventDay.present ? data.eventDay.value : this.eventDay,
      eventMinuteOfDay: data.eventMinuteOfDay.present
          ? data.eventMinuteOfDay.value
          : this.eventMinuteOfDay,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      explainSchemaVersion: data.explainSchemaVersion.present
          ? data.explainSchemaVersion.value
          : this.explainSchemaVersion,
      voiceEngine: data.voiceEngine.present
          ? data.voiceEngine.value
          : this.voiceEngine,
      audioSaved: data.audioSaved.present
          ? data.audioSaved.value
          : this.audioSaved,
      audioVerified: data.audioVerified.present
          ? data.audioVerified.value
          : this.audioVerified,
      audioDurationMs: data.audioDurationMs.present
          ? data.audioDurationMs.value
          : this.audioDurationMs,
      speechScript: data.speechScript.present
          ? data.speechScript.value
          : this.speechScript,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaperRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('status: $status, ')
          ..write('todoRequired: $todoRequired, ')
          ..write('todoText: $todoText, ')
          ..write('dateDay: $dateDay, ')
          ..write('dateMinuteOfDay: $dateMinuteOfDay, ')
          ..write('dateText: $dateText, ')
          ..write('cautionText: $cautionText, ')
          ..write('contactName: $contactName, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('placeText: $placeText, ')
          ..write('photographedAt: $photographedAt, ')
          ..write('savedAt: $savedAt, ')
          ..write('encryptedImagePath: $encryptedImagePath, ')
          ..write('eventDay: $eventDay, ')
          ..write('eventMinuteOfDay: $eventMinuteOfDay, ')
          ..write('sessionId: $sessionId, ')
          ..write('explainSchemaVersion: $explainSchemaVersion, ')
          ..write('voiceEngine: $voiceEngine, ')
          ..write('audioSaved: $audioSaved, ')
          ..write('audioVerified: $audioVerified, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('speechScript: $speechScript')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    title,
    status,
    todoRequired,
    todoText,
    dateDay,
    dateMinuteOfDay,
    dateText,
    cautionText,
    contactName,
    contactPhone,
    placeText,
    photographedAt,
    savedAt,
    encryptedImagePath,
    eventDay,
    eventMinuteOfDay,
    sessionId,
    explainSchemaVersion,
    voiceEngine,
    audioSaved,
    audioVerified,
    audioDurationMs,
    speechScript,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaperRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.status == this.status &&
          other.todoRequired == this.todoRequired &&
          other.todoText == this.todoText &&
          other.dateDay == this.dateDay &&
          other.dateMinuteOfDay == this.dateMinuteOfDay &&
          other.dateText == this.dateText &&
          other.cautionText == this.cautionText &&
          other.contactName == this.contactName &&
          other.contactPhone == this.contactPhone &&
          other.placeText == this.placeText &&
          other.photographedAt == this.photographedAt &&
          other.savedAt == this.savedAt &&
          other.encryptedImagePath == this.encryptedImagePath &&
          other.eventDay == this.eventDay &&
          other.eventMinuteOfDay == this.eventMinuteOfDay &&
          other.sessionId == this.sessionId &&
          other.explainSchemaVersion == this.explainSchemaVersion &&
          other.voiceEngine == this.voiceEngine &&
          other.audioSaved == this.audioSaved &&
          other.audioVerified == this.audioVerified &&
          other.audioDurationMs == this.audioDurationMs &&
          other.speechScript == this.speechScript);
}

class PapersCompanion extends UpdateCompanion<PaperRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<PaperStatus> status;
  final Value<bool> todoRequired;
  final Value<String> todoText;
  final Value<DateTime?> dateDay;
  final Value<int?> dateMinuteOfDay;
  final Value<String?> dateText;
  final Value<String?> cautionText;
  final Value<String?> contactName;
  final Value<String?> contactPhone;
  final Value<String?> placeText;
  final Value<DateTime> photographedAt;
  final Value<DateTime> savedAt;
  final Value<String?> encryptedImagePath;
  final Value<DateTime?> eventDay;
  final Value<int?> eventMinuteOfDay;
  final Value<String> sessionId;
  final Value<String> explainSchemaVersion;
  final Value<String?> voiceEngine;
  final Value<bool> audioSaved;
  final Value<bool?> audioVerified;
  final Value<int?> audioDurationMs;
  final Value<String?> speechScript;
  final Value<int> rowid;
  const PapersCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.status = const Value.absent(),
    this.todoRequired = const Value.absent(),
    this.todoText = const Value.absent(),
    this.dateDay = const Value.absent(),
    this.dateMinuteOfDay = const Value.absent(),
    this.dateText = const Value.absent(),
    this.cautionText = const Value.absent(),
    this.contactName = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.placeText = const Value.absent(),
    this.photographedAt = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.encryptedImagePath = const Value.absent(),
    this.eventDay = const Value.absent(),
    this.eventMinuteOfDay = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.explainSchemaVersion = const Value.absent(),
    this.voiceEngine = const Value.absent(),
    this.audioSaved = const Value.absent(),
    this.audioVerified = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    this.speechScript = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PapersCompanion.insert({
    required String id,
    required String title,
    required PaperStatus status,
    required bool todoRequired,
    required String todoText,
    this.dateDay = const Value.absent(),
    this.dateMinuteOfDay = const Value.absent(),
    this.dateText = const Value.absent(),
    this.cautionText = const Value.absent(),
    this.contactName = const Value.absent(),
    this.contactPhone = const Value.absent(),
    this.placeText = const Value.absent(),
    required DateTime photographedAt,
    required DateTime savedAt,
    this.encryptedImagePath = const Value.absent(),
    this.eventDay = const Value.absent(),
    this.eventMinuteOfDay = const Value.absent(),
    required String sessionId,
    required String explainSchemaVersion,
    this.voiceEngine = const Value.absent(),
    this.audioSaved = const Value.absent(),
    this.audioVerified = const Value.absent(),
    this.audioDurationMs = const Value.absent(),
    this.speechScript = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       status = Value(status),
       todoRequired = Value(todoRequired),
       todoText = Value(todoText),
       photographedAt = Value(photographedAt),
       savedAt = Value(savedAt),
       sessionId = Value(sessionId),
       explainSchemaVersion = Value(explainSchemaVersion);
  static Insertable<PaperRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? status,
    Expression<bool>? todoRequired,
    Expression<String>? todoText,
    Expression<DateTime>? dateDay,
    Expression<int>? dateMinuteOfDay,
    Expression<String>? dateText,
    Expression<String>? cautionText,
    Expression<String>? contactName,
    Expression<String>? contactPhone,
    Expression<String>? placeText,
    Expression<DateTime>? photographedAt,
    Expression<DateTime>? savedAt,
    Expression<String>? encryptedImagePath,
    Expression<DateTime>? eventDay,
    Expression<int>? eventMinuteOfDay,
    Expression<String>? sessionId,
    Expression<String>? explainSchemaVersion,
    Expression<String>? voiceEngine,
    Expression<bool>? audioSaved,
    Expression<bool>? audioVerified,
    Expression<int>? audioDurationMs,
    Expression<String>? speechScript,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (status != null) 'status': status,
      if (todoRequired != null) 'todo_required': todoRequired,
      if (todoText != null) 'todo_text': todoText,
      if (dateDay != null) 'date_day': dateDay,
      if (dateMinuteOfDay != null) 'date_minute_of_day': dateMinuteOfDay,
      if (dateText != null) 'date_text': dateText,
      if (cautionText != null) 'caution_text': cautionText,
      if (contactName != null) 'contact_name': contactName,
      if (contactPhone != null) 'contact_phone': contactPhone,
      if (placeText != null) 'place_text': placeText,
      if (photographedAt != null) 'photographed_at': photographedAt,
      if (savedAt != null) 'saved_at': savedAt,
      if (encryptedImagePath != null)
        'encrypted_image_path': encryptedImagePath,
      if (eventDay != null) 'event_day': eventDay,
      if (eventMinuteOfDay != null) 'event_minute_of_day': eventMinuteOfDay,
      if (sessionId != null) 'session_id': sessionId,
      if (explainSchemaVersion != null)
        'explain_schema_version': explainSchemaVersion,
      if (voiceEngine != null) 'voice_engine': voiceEngine,
      if (audioSaved != null) 'audio_saved': audioSaved,
      if (audioVerified != null) 'audio_verified': audioVerified,
      if (audioDurationMs != null) 'audio_duration_ms': audioDurationMs,
      if (speechScript != null) 'speech_script': speechScript,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PapersCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<PaperStatus>? status,
    Value<bool>? todoRequired,
    Value<String>? todoText,
    Value<DateTime?>? dateDay,
    Value<int?>? dateMinuteOfDay,
    Value<String?>? dateText,
    Value<String?>? cautionText,
    Value<String?>? contactName,
    Value<String?>? contactPhone,
    Value<String?>? placeText,
    Value<DateTime>? photographedAt,
    Value<DateTime>? savedAt,
    Value<String?>? encryptedImagePath,
    Value<DateTime?>? eventDay,
    Value<int?>? eventMinuteOfDay,
    Value<String>? sessionId,
    Value<String>? explainSchemaVersion,
    Value<String?>? voiceEngine,
    Value<bool>? audioSaved,
    Value<bool?>? audioVerified,
    Value<int?>? audioDurationMs,
    Value<String?>? speechScript,
    Value<int>? rowid,
  }) {
    return PapersCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      todoRequired: todoRequired ?? this.todoRequired,
      todoText: todoText ?? this.todoText,
      dateDay: dateDay ?? this.dateDay,
      dateMinuteOfDay: dateMinuteOfDay ?? this.dateMinuteOfDay,
      dateText: dateText ?? this.dateText,
      cautionText: cautionText ?? this.cautionText,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      placeText: placeText ?? this.placeText,
      photographedAt: photographedAt ?? this.photographedAt,
      savedAt: savedAt ?? this.savedAt,
      encryptedImagePath: encryptedImagePath ?? this.encryptedImagePath,
      eventDay: eventDay ?? this.eventDay,
      eventMinuteOfDay: eventMinuteOfDay ?? this.eventMinuteOfDay,
      sessionId: sessionId ?? this.sessionId,
      explainSchemaVersion: explainSchemaVersion ?? this.explainSchemaVersion,
      voiceEngine: voiceEngine ?? this.voiceEngine,
      audioSaved: audioSaved ?? this.audioSaved,
      audioVerified: audioVerified ?? this.audioVerified,
      audioDurationMs: audioDurationMs ?? this.audioDurationMs,
      speechScript: speechScript ?? this.speechScript,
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
    if (status.present) {
      map['status'] = Variable<String>(
        $PapersTable.$converterstatus.toSql(status.value),
      );
    }
    if (todoRequired.present) {
      map['todo_required'] = Variable<bool>(todoRequired.value);
    }
    if (todoText.present) {
      map['todo_text'] = Variable<String>(todoText.value);
    }
    if (dateDay.present) {
      map['date_day'] = Variable<DateTime>(dateDay.value);
    }
    if (dateMinuteOfDay.present) {
      map['date_minute_of_day'] = Variable<int>(dateMinuteOfDay.value);
    }
    if (dateText.present) {
      map['date_text'] = Variable<String>(dateText.value);
    }
    if (cautionText.present) {
      map['caution_text'] = Variable<String>(cautionText.value);
    }
    if (contactName.present) {
      map['contact_name'] = Variable<String>(contactName.value);
    }
    if (contactPhone.present) {
      map['contact_phone'] = Variable<String>(contactPhone.value);
    }
    if (placeText.present) {
      map['place_text'] = Variable<String>(placeText.value);
    }
    if (photographedAt.present) {
      map['photographed_at'] = Variable<DateTime>(photographedAt.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    if (encryptedImagePath.present) {
      map['encrypted_image_path'] = Variable<String>(encryptedImagePath.value);
    }
    if (eventDay.present) {
      map['event_day'] = Variable<DateTime>(eventDay.value);
    }
    if (eventMinuteOfDay.present) {
      map['event_minute_of_day'] = Variable<int>(eventMinuteOfDay.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (explainSchemaVersion.present) {
      map['explain_schema_version'] = Variable<String>(
        explainSchemaVersion.value,
      );
    }
    if (voiceEngine.present) {
      map['voice_engine'] = Variable<String>(voiceEngine.value);
    }
    if (audioSaved.present) {
      map['audio_saved'] = Variable<bool>(audioSaved.value);
    }
    if (audioVerified.present) {
      map['audio_verified'] = Variable<bool>(audioVerified.value);
    }
    if (audioDurationMs.present) {
      map['audio_duration_ms'] = Variable<int>(audioDurationMs.value);
    }
    if (speechScript.present) {
      map['speech_script'] = Variable<String>(speechScript.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PapersCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('status: $status, ')
          ..write('todoRequired: $todoRequired, ')
          ..write('todoText: $todoText, ')
          ..write('dateDay: $dateDay, ')
          ..write('dateMinuteOfDay: $dateMinuteOfDay, ')
          ..write('dateText: $dateText, ')
          ..write('cautionText: $cautionText, ')
          ..write('contactName: $contactName, ')
          ..write('contactPhone: $contactPhone, ')
          ..write('placeText: $placeText, ')
          ..write('photographedAt: $photographedAt, ')
          ..write('savedAt: $savedAt, ')
          ..write('encryptedImagePath: $encryptedImagePath, ')
          ..write('eventDay: $eventDay, ')
          ..write('eventMinuteOfDay: $eventMinuteOfDay, ')
          ..write('sessionId: $sessionId, ')
          ..write('explainSchemaVersion: $explainSchemaVersion, ')
          ..write('voiceEngine: $voiceEngine, ')
          ..write('audioSaved: $audioSaved, ')
          ..write('audioVerified: $audioVerified, ')
          ..write('audioDurationMs: $audioDurationMs, ')
          ..write('speechScript: $speechScript, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaperParagraphsTable extends PaperParagraphs
    with TableInfo<$PaperParagraphsTable, PaperParagraphRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaperParagraphsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _paperIdMeta = const VerificationMeta(
    'paperId',
  );
  @override
  late final GeneratedColumn<String> paperId = GeneratedColumn<String>(
    'paper_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES papers (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  List<GeneratedColumn> get $columns => [paperId, position, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'paper_paragraphs';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaperParagraphRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('paper_id')) {
      context.handle(
        _paperIdMeta,
        paperId.isAcceptableOrUnknown(data['paper_id']!, _paperIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paperIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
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
  Set<GeneratedColumn> get $primaryKey => {paperId, position};
  @override
  PaperParagraphRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaperParagraphRow(
      paperId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $PaperParagraphsTable createAlias(String alias) {
    return $PaperParagraphsTable(attachedDatabase, alias);
  }
}

class PaperParagraphRow extends DataClass
    implements Insertable<PaperParagraphRow> {
  final String paperId;
  final int position;
  final String value;
  const PaperParagraphRow({
    required this.paperId,
    required this.position,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['paper_id'] = Variable<String>(paperId);
    map['position'] = Variable<int>(position);
    map['value'] = Variable<String>(value);
    return map;
  }

  PaperParagraphsCompanion toCompanion(bool nullToAbsent) {
    return PaperParagraphsCompanion(
      paperId: Value(paperId),
      position: Value(position),
      value: Value(value),
    );
  }

  factory PaperParagraphRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaperParagraphRow(
      paperId: serializer.fromJson<String>(json['paperId']),
      position: serializer.fromJson<int>(json['position']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'paperId': serializer.toJson<String>(paperId),
      'position': serializer.toJson<int>(position),
      'value': serializer.toJson<String>(value),
    };
  }

  PaperParagraphRow copyWith({String? paperId, int? position, String? value}) =>
      PaperParagraphRow(
        paperId: paperId ?? this.paperId,
        position: position ?? this.position,
        value: value ?? this.value,
      );
  PaperParagraphRow copyWithCompanion(PaperParagraphsCompanion data) {
    return PaperParagraphRow(
      paperId: data.paperId.present ? data.paperId.value : this.paperId,
      position: data.position.present ? data.position.value : this.position,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaperParagraphRow(')
          ..write('paperId: $paperId, ')
          ..write('position: $position, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(paperId, position, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaperParagraphRow &&
          other.paperId == this.paperId &&
          other.position == this.position &&
          other.value == this.value);
}

class PaperParagraphsCompanion extends UpdateCompanion<PaperParagraphRow> {
  final Value<String> paperId;
  final Value<int> position;
  final Value<String> value;
  final Value<int> rowid;
  const PaperParagraphsCompanion({
    this.paperId = const Value.absent(),
    this.position = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaperParagraphsCompanion.insert({
    required String paperId,
    required int position,
    required String value,
    this.rowid = const Value.absent(),
  }) : paperId = Value(paperId),
       position = Value(position),
       value = Value(value);
  static Insertable<PaperParagraphRow> custom({
    Expression<String>? paperId,
    Expression<int>? position,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (paperId != null) 'paper_id': paperId,
      if (position != null) 'position': position,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaperParagraphsCompanion copyWith({
    Value<String>? paperId,
    Value<int>? position,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return PaperParagraphsCompanion(
      paperId: paperId ?? this.paperId,
      position: position ?? this.position,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (paperId.present) {
      map['paper_id'] = Variable<String>(paperId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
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
    return (StringBuffer('PaperParagraphsCompanion(')
          ..write('paperId: $paperId, ')
          ..write('position: $position, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaperSpansTable extends PaperSpans
    with TableInfo<$PaperSpansTable, PaperSpanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaperSpansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _paperIdMeta = const VerificationMeta(
    'paperId',
  );
  @override
  late final GeneratedColumn<String> paperId = GeneratedColumn<String>(
    'paper_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES papers (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  @override
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exactMeta = const VerificationMeta('exact');
  @override
  late final GeneratedColumn<bool> exact = GeneratedColumn<bool>(
    'exact',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("exact" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    paperId,
    position,
    segmentId,
    startMs,
    endMs,
    exact,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'paper_spans';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaperSpanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('paper_id')) {
      context.handle(
        _paperIdMeta,
        paperId.isAcceptableOrUnknown(data['paper_id']!, _paperIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paperIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('exact')) {
      context.handle(
        _exactMeta,
        exact.isAcceptableOrUnknown(data['exact']!, _exactMeta),
      );
    } else if (isInserting) {
      context.missing(_exactMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {paperId, position};
  @override
  PaperSpanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaperSpanRow(
      paperId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paper_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      exact: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}exact'],
      )!,
    );
  }

  @override
  $PaperSpansTable createAlias(String alias) {
    return $PaperSpansTable(attachedDatabase, alias);
  }
}

class PaperSpanRow extends DataClass implements Insertable<PaperSpanRow> {
  final String paperId;
  final int position;
  final String segmentId;
  final int startMs;
  final int endMs;
  final bool exact;
  const PaperSpanRow({
    required this.paperId,
    required this.position,
    required this.segmentId,
    required this.startMs,
    required this.endMs,
    required this.exact,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['paper_id'] = Variable<String>(paperId);
    map['position'] = Variable<int>(position);
    map['segment_id'] = Variable<String>(segmentId);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    map['exact'] = Variable<bool>(exact);
    return map;
  }

  PaperSpansCompanion toCompanion(bool nullToAbsent) {
    return PaperSpansCompanion(
      paperId: Value(paperId),
      position: Value(position),
      segmentId: Value(segmentId),
      startMs: Value(startMs),
      endMs: Value(endMs),
      exact: Value(exact),
    );
  }

  factory PaperSpanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaperSpanRow(
      paperId: serializer.fromJson<String>(json['paperId']),
      position: serializer.fromJson<int>(json['position']),
      segmentId: serializer.fromJson<String>(json['segmentId']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      exact: serializer.fromJson<bool>(json['exact']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'paperId': serializer.toJson<String>(paperId),
      'position': serializer.toJson<int>(position),
      'segmentId': serializer.toJson<String>(segmentId),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'exact': serializer.toJson<bool>(exact),
    };
  }

  PaperSpanRow copyWith({
    String? paperId,
    int? position,
    String? segmentId,
    int? startMs,
    int? endMs,
    bool? exact,
  }) => PaperSpanRow(
    paperId: paperId ?? this.paperId,
    position: position ?? this.position,
    segmentId: segmentId ?? this.segmentId,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    exact: exact ?? this.exact,
  );
  PaperSpanRow copyWithCompanion(PaperSpansCompanion data) {
    return PaperSpanRow(
      paperId: data.paperId.present ? data.paperId.value : this.paperId,
      position: data.position.present ? data.position.value : this.position,
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      exact: data.exact.present ? data.exact.value : this.exact,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaperSpanRow(')
          ..write('paperId: $paperId, ')
          ..write('position: $position, ')
          ..write('segmentId: $segmentId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('exact: $exact')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(paperId, position, segmentId, startMs, endMs, exact);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaperSpanRow &&
          other.paperId == this.paperId &&
          other.position == this.position &&
          other.segmentId == this.segmentId &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.exact == this.exact);
}

class PaperSpansCompanion extends UpdateCompanion<PaperSpanRow> {
  final Value<String> paperId;
  final Value<int> position;
  final Value<String> segmentId;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<bool> exact;
  final Value<int> rowid;
  const PaperSpansCompanion({
    this.paperId = const Value.absent(),
    this.position = const Value.absent(),
    this.segmentId = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.exact = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaperSpansCompanion.insert({
    required String paperId,
    required int position,
    required String segmentId,
    required int startMs,
    required int endMs,
    required bool exact,
    this.rowid = const Value.absent(),
  }) : paperId = Value(paperId),
       position = Value(position),
       segmentId = Value(segmentId),
       startMs = Value(startMs),
       endMs = Value(endMs),
       exact = Value(exact);
  static Insertable<PaperSpanRow> custom({
    Expression<String>? paperId,
    Expression<int>? position,
    Expression<String>? segmentId,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<bool>? exact,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (paperId != null) 'paper_id': paperId,
      if (position != null) 'position': position,
      if (segmentId != null) 'segment_id': segmentId,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (exact != null) 'exact': exact,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaperSpansCompanion copyWith({
    Value<String>? paperId,
    Value<int>? position,
    Value<String>? segmentId,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<bool>? exact,
    Value<int>? rowid,
  }) {
    return PaperSpansCompanion(
      paperId: paperId ?? this.paperId,
      position: position ?? this.position,
      segmentId: segmentId ?? this.segmentId,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      exact: exact ?? this.exact,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (paperId.present) {
      map['paper_id'] = Variable<String>(paperId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (exact.present) {
      map['exact'] = Variable<bool>(exact.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaperSpansCompanion(')
          ..write('paperId: $paperId, ')
          ..write('position: $position, ')
          ..write('segmentId: $segmentId, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('exact: $exact, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $UsageCacheTable usageCache = $UsageCacheTable(this);
  late final $RemindersTable reminders = $RemindersTable(this);
  late final $ReminderAlertsTable reminderAlerts = $ReminderAlertsTable(this);
  late final $PapersTable papers = $PapersTable(this);
  late final $PaperParagraphsTable paperParagraphs = $PaperParagraphsTable(
    this,
  );
  late final $PaperSpansTable paperSpans = $PaperSpansTable(this);
  late final Index remindersEventDate = Index(
    'reminders_event_date',
    'CREATE INDEX reminders_event_date ON reminders (event_date)',
  );
  late final Index remindersStatus = Index(
    'reminders_status',
    'CREATE INDEX reminders_status ON reminders (status)',
  );
  late final Index reminderAlertsReminder = Index(
    'reminder_alerts_reminder',
    'CREATE INDEX reminder_alerts_reminder ON reminder_alerts (reminder_id)',
  );
  late final Index papersEventDay = Index(
    'papers_event_day',
    'CREATE INDEX papers_event_day ON papers (event_day, event_minute_of_day)',
  );
  late final RemindersDao remindersDao = RemindersDao(this as AppDatabase);
  late final PapersDao papersDao = PapersDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appSettings,
    usageCache,
    reminders,
    reminderAlerts,
    papers,
    paperParagraphs,
    paperSpans,
    remindersEventDate,
    remindersStatus,
    reminderAlertsReminder,
    papersEventDay,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reminders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reminder_alerts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'papers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('paper_paragraphs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'papers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('paper_spans', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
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

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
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

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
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

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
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
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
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
typedef $$UsageCacheTableCreateCompanionBuilder =
    UsageCacheCompanion Function({
      required DateTime usageDate,
      required int dailyLimit,
      required int usedCount,
      required int remainingCount,
      required DateTime resetsAt,
      Value<DateTime?> lastSyncedAt,
      Value<int> rowid,
    });
typedef $$UsageCacheTableUpdateCompanionBuilder =
    UsageCacheCompanion Function({
      Value<DateTime> usageDate,
      Value<int> dailyLimit,
      Value<int> usedCount,
      Value<int> remainingCount,
      Value<DateTime> resetsAt,
      Value<DateTime?> lastSyncedAt,
      Value<int> rowid,
    });

class $$UsageCacheTableFilterComposer
    extends Composer<_$AppDatabase, $UsageCacheTable> {
  $$UsageCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get usageDate => $composableBuilder(
    column: $table.usageDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyLimit => $composableBuilder(
    column: $table.dailyLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get usedCount => $composableBuilder(
    column: $table.usedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remainingCount => $composableBuilder(
    column: $table.remainingCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get resetsAt => $composableBuilder(
    column: $table.resetsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UsageCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $UsageCacheTable> {
  $$UsageCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get usageDate => $composableBuilder(
    column: $table.usageDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyLimit => $composableBuilder(
    column: $table.dailyLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get usedCount => $composableBuilder(
    column: $table.usedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remainingCount => $composableBuilder(
    column: $table.remainingCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resetsAt => $composableBuilder(
    column: $table.resetsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UsageCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsageCacheTable> {
  $$UsageCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get usageDate =>
      $composableBuilder(column: $table.usageDate, builder: (column) => column);

  GeneratedColumn<int> get dailyLimit => $composableBuilder(
    column: $table.dailyLimit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get usedCount =>
      $composableBuilder(column: $table.usedCount, builder: (column) => column);

  GeneratedColumn<int> get remainingCount => $composableBuilder(
    column: $table.remainingCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get resetsAt =>
      $composableBuilder(column: $table.resetsAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );
}

class $$UsageCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsageCacheTable,
          UsageCacheData,
          $$UsageCacheTableFilterComposer,
          $$UsageCacheTableOrderingComposer,
          $$UsageCacheTableAnnotationComposer,
          $$UsageCacheTableCreateCompanionBuilder,
          $$UsageCacheTableUpdateCompanionBuilder,
          (
            UsageCacheData,
            BaseReferences<_$AppDatabase, $UsageCacheTable, UsageCacheData>,
          ),
          UsageCacheData,
          PrefetchHooks Function()
        > {
  $$UsageCacheTableTableManager(_$AppDatabase db, $UsageCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsageCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsageCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsageCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> usageDate = const Value.absent(),
                Value<int> dailyLimit = const Value.absent(),
                Value<int> usedCount = const Value.absent(),
                Value<int> remainingCount = const Value.absent(),
                Value<DateTime> resetsAt = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsageCacheCompanion(
                usageDate: usageDate,
                dailyLimit: dailyLimit,
                usedCount: usedCount,
                remainingCount: remainingCount,
                resetsAt: resetsAt,
                lastSyncedAt: lastSyncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime usageDate,
                required int dailyLimit,
                required int usedCount,
                required int remainingCount,
                required DateTime resetsAt,
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsageCacheCompanion.insert(
                usageDate: usageDate,
                dailyLimit: dailyLimit,
                usedCount: usedCount,
                remainingCount: remainingCount,
                resetsAt: resetsAt,
                lastSyncedAt: lastSyncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UsageCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsageCacheTable,
      UsageCacheData,
      $$UsageCacheTableFilterComposer,
      $$UsageCacheTableOrderingComposer,
      $$UsageCacheTableAnnotationComposer,
      $$UsageCacheTableCreateCompanionBuilder,
      $$UsageCacheTableUpdateCompanionBuilder,
      (
        UsageCacheData,
        BaseReferences<_$AppDatabase, $UsageCacheTable, UsageCacheData>,
      ),
      UsageCacheData,
      PrefetchHooks Function()
    >;
typedef $$RemindersTableCreateCompanionBuilder =
    RemindersCompanion Function({
      required String id,
      required String title,
      Value<String?> description,
      required DateTime eventDate,
      Value<int?> eventMinuteOfDay,
      required ReminderStatus status,
      required bool isManual,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });
typedef $$RemindersTableUpdateCompanionBuilder =
    RemindersCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> description,
      Value<DateTime> eventDate,
      Value<int?> eventMinuteOfDay,
      Value<ReminderStatus> status,
      Value<bool> isManual,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> completedAt,
      Value<int> rowid,
    });

final class $$RemindersTableReferences
    extends BaseReferences<_$AppDatabase, $RemindersTable, ReminderRow> {
  $$RemindersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ReminderAlertsTable, List<ReminderAlertRow>>
  _reminderAlertsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reminderAlerts,
    aliasName: 'reminders__id__reminder_alerts__reminder_id',
  );

  $$ReminderAlertsTableProcessedTableManager get reminderAlertsRefs {
    final manager = $$ReminderAlertsTableTableManager(
      $_db,
      $_db.reminderAlerts,
    ).filter((f) => f.reminderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reminderAlertsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RemindersTableFilterComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableFilterComposer({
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

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReminderStatus, ReminderStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> reminderAlertsRefs(
    Expression<bool> Function($$ReminderAlertsTableFilterComposer f) f,
  ) {
    final $$ReminderAlertsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminderAlerts,
      getReferencedColumn: (t) => t.reminderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReminderAlertsTableFilterComposer(
            $db: $db,
            $table: $db.reminderAlerts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableOrderingComposer({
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

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get eventDate => $composableBuilder(
    column: $table.eventDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isManual => $composableBuilder(
    column: $table.isManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $RemindersTable> {
  $$RemindersTableAnnotationComposer({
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

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get eventDate =>
      $composableBuilder(column: $table.eventDate, builder: (column) => column);

  GeneratedColumn<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ReminderStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isManual =>
      $composableBuilder(column: $table.isManual, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  Expression<T> reminderAlertsRefs<T extends Object>(
    Expression<T> Function($$ReminderAlertsTableAnnotationComposer a) f,
  ) {
    final $$ReminderAlertsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reminderAlerts,
      getReferencedColumn: (t) => t.reminderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReminderAlertsTableAnnotationComposer(
            $db: $db,
            $table: $db.reminderAlerts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RemindersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RemindersTable,
          ReminderRow,
          $$RemindersTableFilterComposer,
          $$RemindersTableOrderingComposer,
          $$RemindersTableAnnotationComposer,
          $$RemindersTableCreateCompanionBuilder,
          $$RemindersTableUpdateCompanionBuilder,
          (ReminderRow, $$RemindersTableReferences),
          ReminderRow,
          PrefetchHooks Function({bool reminderAlertsRefs})
        > {
  $$RemindersTableTableManager(_$AppDatabase db, $RemindersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DateTime> eventDate = const Value.absent(),
                Value<int?> eventMinuteOfDay = const Value.absent(),
                Value<ReminderStatus> status = const Value.absent(),
                Value<bool> isManual = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RemindersCompanion(
                id: id,
                title: title,
                description: description,
                eventDate: eventDate,
                eventMinuteOfDay: eventMinuteOfDay,
                status: status,
                isManual: isManual,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> description = const Value.absent(),
                required DateTime eventDate,
                Value<int?> eventMinuteOfDay = const Value.absent(),
                required ReminderStatus status,
                required bool isManual,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RemindersCompanion.insert(
                id: id,
                title: title,
                description: description,
                eventDate: eventDate,
                eventMinuteOfDay: eventMinuteOfDay,
                status: status,
                isManual: isManual,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$RemindersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reminderAlertsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (reminderAlertsRefs) db.reminderAlerts,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (reminderAlertsRefs)
                    await $_getPrefetchedData<
                      ReminderRow,
                      $RemindersTable,
                      ReminderAlertRow
                    >(
                      currentTable: table,
                      referencedTable: $$RemindersTableReferences
                          ._reminderAlertsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$RemindersTableReferences(
                            db,
                            table,
                            p0,
                          ).reminderAlertsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.reminderId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$RemindersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RemindersTable,
      ReminderRow,
      $$RemindersTableFilterComposer,
      $$RemindersTableOrderingComposer,
      $$RemindersTableAnnotationComposer,
      $$RemindersTableCreateCompanionBuilder,
      $$RemindersTableUpdateCompanionBuilder,
      (ReminderRow, $$RemindersTableReferences),
      ReminderRow,
      PrefetchHooks Function({bool reminderAlertsRefs})
    >;
typedef $$ReminderAlertsTableCreateCompanionBuilder =
    ReminderAlertsCompanion Function({
      required String id,
      required String reminderId,
      required DateTime scheduledAt,
      required int notificationId,
      required ReminderAlertStatus status,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$ReminderAlertsTableUpdateCompanionBuilder =
    ReminderAlertsCompanion Function({
      Value<String> id,
      Value<String> reminderId,
      Value<DateTime> scheduledAt,
      Value<int> notificationId,
      Value<ReminderAlertStatus> status,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$ReminderAlertsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReminderAlertsTable, ReminderAlertRow> {
  $$ReminderAlertsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $RemindersTable _reminderIdTable(_$AppDatabase db) =>
      db.reminders.createAlias('reminder_alerts__reminder_id__reminders__id');

  $$RemindersTableProcessedTableManager get reminderId {
    final $_column = $_itemColumn<String>('reminder_id')!;

    final manager = $$RemindersTableTableManager(
      $_db,
      $_db.reminders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reminderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReminderAlertsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderAlertsTable> {
  $$ReminderAlertsTableFilterComposer({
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

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    ReminderAlertStatus,
    ReminderAlertStatus,
    String
  >
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$RemindersTableFilterComposer get reminderId {
    final $$RemindersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reminderId,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableFilterComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReminderAlertsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderAlertsTable> {
  $$ReminderAlertsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$RemindersTableOrderingComposer get reminderId {
    final $$RemindersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reminderId,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableOrderingComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReminderAlertsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderAlertsTable> {
  $$ReminderAlertsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get notificationId => $composableBuilder(
    column: $table.notificationId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ReminderAlertStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$RemindersTableAnnotationComposer get reminderId {
    final $$RemindersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reminderId,
      referencedTable: $db.reminders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RemindersTableAnnotationComposer(
            $db: $db,
            $table: $db.reminders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReminderAlertsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReminderAlertsTable,
          ReminderAlertRow,
          $$ReminderAlertsTableFilterComposer,
          $$ReminderAlertsTableOrderingComposer,
          $$ReminderAlertsTableAnnotationComposer,
          $$ReminderAlertsTableCreateCompanionBuilder,
          $$ReminderAlertsTableUpdateCompanionBuilder,
          (ReminderAlertRow, $$ReminderAlertsTableReferences),
          ReminderAlertRow,
          PrefetchHooks Function({bool reminderId})
        > {
  $$ReminderAlertsTableTableManager(
    _$AppDatabase db,
    $ReminderAlertsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderAlertsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderAlertsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderAlertsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> reminderId = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<int> notificationId = const Value.absent(),
                Value<ReminderAlertStatus> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReminderAlertsCompanion(
                id: id,
                reminderId: reminderId,
                scheduledAt: scheduledAt,
                notificationId: notificationId,
                status: status,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String reminderId,
                required DateTime scheduledAt,
                required int notificationId,
                required ReminderAlertStatus status,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ReminderAlertsCompanion.insert(
                id: id,
                reminderId: reminderId,
                scheduledAt: scheduledAt,
                notificationId: notificationId,
                status: status,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReminderAlertsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reminderId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (reminderId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reminderId,
                                referencedTable: $$ReminderAlertsTableReferences
                                    ._reminderIdTable(db),
                                referencedColumn:
                                    $$ReminderAlertsTableReferences
                                        ._reminderIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReminderAlertsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReminderAlertsTable,
      ReminderAlertRow,
      $$ReminderAlertsTableFilterComposer,
      $$ReminderAlertsTableOrderingComposer,
      $$ReminderAlertsTableAnnotationComposer,
      $$ReminderAlertsTableCreateCompanionBuilder,
      $$ReminderAlertsTableUpdateCompanionBuilder,
      (ReminderAlertRow, $$ReminderAlertsTableReferences),
      ReminderAlertRow,
      PrefetchHooks Function({bool reminderId})
    >;
typedef $$PapersTableCreateCompanionBuilder =
    PapersCompanion Function({
      required String id,
      required String title,
      required PaperStatus status,
      required bool todoRequired,
      required String todoText,
      Value<DateTime?> dateDay,
      Value<int?> dateMinuteOfDay,
      Value<String?> dateText,
      Value<String?> cautionText,
      Value<String?> contactName,
      Value<String?> contactPhone,
      Value<String?> placeText,
      required DateTime photographedAt,
      required DateTime savedAt,
      Value<String?> encryptedImagePath,
      Value<DateTime?> eventDay,
      Value<int?> eventMinuteOfDay,
      required String sessionId,
      required String explainSchemaVersion,
      Value<String?> voiceEngine,
      Value<bool> audioSaved,
      Value<bool?> audioVerified,
      Value<int?> audioDurationMs,
      Value<String?> speechScript,
      Value<int> rowid,
    });
typedef $$PapersTableUpdateCompanionBuilder =
    PapersCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<PaperStatus> status,
      Value<bool> todoRequired,
      Value<String> todoText,
      Value<DateTime?> dateDay,
      Value<int?> dateMinuteOfDay,
      Value<String?> dateText,
      Value<String?> cautionText,
      Value<String?> contactName,
      Value<String?> contactPhone,
      Value<String?> placeText,
      Value<DateTime> photographedAt,
      Value<DateTime> savedAt,
      Value<String?> encryptedImagePath,
      Value<DateTime?> eventDay,
      Value<int?> eventMinuteOfDay,
      Value<String> sessionId,
      Value<String> explainSchemaVersion,
      Value<String?> voiceEngine,
      Value<bool> audioSaved,
      Value<bool?> audioVerified,
      Value<int?> audioDurationMs,
      Value<String?> speechScript,
      Value<int> rowid,
    });

final class $$PapersTableReferences
    extends BaseReferences<_$AppDatabase, $PapersTable, PaperRow> {
  $$PapersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PaperParagraphsTable, List<PaperParagraphRow>>
  _paperParagraphsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.paperParagraphs,
    aliasName: 'papers__id__paper_paragraphs__paper_id',
  );

  $$PaperParagraphsTableProcessedTableManager get paperParagraphsRefs {
    final manager = $$PaperParagraphsTableTableManager(
      $_db,
      $_db.paperParagraphs,
    ).filter((f) => f.paperId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _paperParagraphsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PaperSpansTable, List<PaperSpanRow>>
  _paperSpansRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.paperSpans,
    aliasName: 'papers__id__paper_spans__paper_id',
  );

  $$PaperSpansTableProcessedTableManager get paperSpansRefs {
    final manager = $$PaperSpansTableTableManager(
      $_db,
      $_db.paperSpans,
    ).filter((f) => f.paperId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_paperSpansRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PapersTableFilterComposer
    extends Composer<_$AppDatabase, $PapersTable> {
  $$PapersTableFilterComposer({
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

  ColumnWithTypeConverterFilters<PaperStatus, PaperStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get todoRequired => $composableBuilder(
    column: $table.todoRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get todoText => $composableBuilder(
    column: $table.todoText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dateDay => $composableBuilder(
    column: $table.dateDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateMinuteOfDay => $composableBuilder(
    column: $table.dateMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateText => $composableBuilder(
    column: $table.dateText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cautionText => $composableBuilder(
    column: $table.cautionText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get placeText => $composableBuilder(
    column: $table.placeText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get photographedAt => $composableBuilder(
    column: $table.photographedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get encryptedImagePath => $composableBuilder(
    column: $table.encryptedImagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get eventDay => $composableBuilder(
    column: $table.eventDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explainSchemaVersion => $composableBuilder(
    column: $table.explainSchemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voiceEngine => $composableBuilder(
    column: $table.voiceEngine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get audioSaved => $composableBuilder(
    column: $table.audioSaved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get audioVerified => $composableBuilder(
    column: $table.audioVerified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get speechScript => $composableBuilder(
    column: $table.speechScript,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> paperParagraphsRefs(
    Expression<bool> Function($$PaperParagraphsTableFilterComposer f) f,
  ) {
    final $$PaperParagraphsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paperParagraphs,
      getReferencedColumn: (t) => t.paperId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaperParagraphsTableFilterComposer(
            $db: $db,
            $table: $db.paperParagraphs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paperSpansRefs(
    Expression<bool> Function($$PaperSpansTableFilterComposer f) f,
  ) {
    final $$PaperSpansTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paperSpans,
      getReferencedColumn: (t) => t.paperId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaperSpansTableFilterComposer(
            $db: $db,
            $table: $db.paperSpans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PapersTableOrderingComposer
    extends Composer<_$AppDatabase, $PapersTable> {
  $$PapersTableOrderingComposer({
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

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get todoRequired => $composableBuilder(
    column: $table.todoRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get todoText => $composableBuilder(
    column: $table.todoText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dateDay => $composableBuilder(
    column: $table.dateDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateMinuteOfDay => $composableBuilder(
    column: $table.dateMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateText => $composableBuilder(
    column: $table.dateText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cautionText => $composableBuilder(
    column: $table.cautionText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get placeText => $composableBuilder(
    column: $table.placeText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get photographedAt => $composableBuilder(
    column: $table.photographedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get encryptedImagePath => $composableBuilder(
    column: $table.encryptedImagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get eventDay => $composableBuilder(
    column: $table.eventDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explainSchemaVersion => $composableBuilder(
    column: $table.explainSchemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voiceEngine => $composableBuilder(
    column: $table.voiceEngine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get audioSaved => $composableBuilder(
    column: $table.audioSaved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get audioVerified => $composableBuilder(
    column: $table.audioVerified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get speechScript => $composableBuilder(
    column: $table.speechScript,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PapersTableAnnotationComposer
    extends Composer<_$AppDatabase, $PapersTable> {
  $$PapersTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<PaperStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get todoRequired => $composableBuilder(
    column: $table.todoRequired,
    builder: (column) => column,
  );

  GeneratedColumn<String> get todoText =>
      $composableBuilder(column: $table.todoText, builder: (column) => column);

  GeneratedColumn<DateTime> get dateDay =>
      $composableBuilder(column: $table.dateDay, builder: (column) => column);

  GeneratedColumn<int> get dateMinuteOfDay => $composableBuilder(
    column: $table.dateMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dateText =>
      $composableBuilder(column: $table.dateText, builder: (column) => column);

  GeneratedColumn<String> get cautionText => $composableBuilder(
    column: $table.cautionText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contactName => $composableBuilder(
    column: $table.contactName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contactPhone => $composableBuilder(
    column: $table.contactPhone,
    builder: (column) => column,
  );

  GeneratedColumn<String> get placeText =>
      $composableBuilder(column: $table.placeText, builder: (column) => column);

  GeneratedColumn<DateTime> get photographedAt => $composableBuilder(
    column: $table.photographedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumn<String> get encryptedImagePath => $composableBuilder(
    column: $table.encryptedImagePath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get eventDay =>
      $composableBuilder(column: $table.eventDay, builder: (column) => column);

  GeneratedColumn<int> get eventMinuteOfDay => $composableBuilder(
    column: $table.eventMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get explainSchemaVersion => $composableBuilder(
    column: $table.explainSchemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get voiceEngine => $composableBuilder(
    column: $table.voiceEngine,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get audioSaved => $composableBuilder(
    column: $table.audioSaved,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get audioVerified => $composableBuilder(
    column: $table.audioVerified,
    builder: (column) => column,
  );

  GeneratedColumn<int> get audioDurationMs => $composableBuilder(
    column: $table.audioDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get speechScript => $composableBuilder(
    column: $table.speechScript,
    builder: (column) => column,
  );

  Expression<T> paperParagraphsRefs<T extends Object>(
    Expression<T> Function($$PaperParagraphsTableAnnotationComposer a) f,
  ) {
    final $$PaperParagraphsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paperParagraphs,
      getReferencedColumn: (t) => t.paperId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaperParagraphsTableAnnotationComposer(
            $db: $db,
            $table: $db.paperParagraphs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paperSpansRefs<T extends Object>(
    Expression<T> Function($$PaperSpansTableAnnotationComposer a) f,
  ) {
    final $$PaperSpansTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paperSpans,
      getReferencedColumn: (t) => t.paperId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PaperSpansTableAnnotationComposer(
            $db: $db,
            $table: $db.paperSpans,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PapersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PapersTable,
          PaperRow,
          $$PapersTableFilterComposer,
          $$PapersTableOrderingComposer,
          $$PapersTableAnnotationComposer,
          $$PapersTableCreateCompanionBuilder,
          $$PapersTableUpdateCompanionBuilder,
          (PaperRow, $$PapersTableReferences),
          PaperRow,
          PrefetchHooks Function({
            bool paperParagraphsRefs,
            bool paperSpansRefs,
          })
        > {
  $$PapersTableTableManager(_$AppDatabase db, $PapersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PapersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PapersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PapersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<PaperStatus> status = const Value.absent(),
                Value<bool> todoRequired = const Value.absent(),
                Value<String> todoText = const Value.absent(),
                Value<DateTime?> dateDay = const Value.absent(),
                Value<int?> dateMinuteOfDay = const Value.absent(),
                Value<String?> dateText = const Value.absent(),
                Value<String?> cautionText = const Value.absent(),
                Value<String?> contactName = const Value.absent(),
                Value<String?> contactPhone = const Value.absent(),
                Value<String?> placeText = const Value.absent(),
                Value<DateTime> photographedAt = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<String?> encryptedImagePath = const Value.absent(),
                Value<DateTime?> eventDay = const Value.absent(),
                Value<int?> eventMinuteOfDay = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> explainSchemaVersion = const Value.absent(),
                Value<String?> voiceEngine = const Value.absent(),
                Value<bool> audioSaved = const Value.absent(),
                Value<bool?> audioVerified = const Value.absent(),
                Value<int?> audioDurationMs = const Value.absent(),
                Value<String?> speechScript = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PapersCompanion(
                id: id,
                title: title,
                status: status,
                todoRequired: todoRequired,
                todoText: todoText,
                dateDay: dateDay,
                dateMinuteOfDay: dateMinuteOfDay,
                dateText: dateText,
                cautionText: cautionText,
                contactName: contactName,
                contactPhone: contactPhone,
                placeText: placeText,
                photographedAt: photographedAt,
                savedAt: savedAt,
                encryptedImagePath: encryptedImagePath,
                eventDay: eventDay,
                eventMinuteOfDay: eventMinuteOfDay,
                sessionId: sessionId,
                explainSchemaVersion: explainSchemaVersion,
                voiceEngine: voiceEngine,
                audioSaved: audioSaved,
                audioVerified: audioVerified,
                audioDurationMs: audioDurationMs,
                speechScript: speechScript,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required PaperStatus status,
                required bool todoRequired,
                required String todoText,
                Value<DateTime?> dateDay = const Value.absent(),
                Value<int?> dateMinuteOfDay = const Value.absent(),
                Value<String?> dateText = const Value.absent(),
                Value<String?> cautionText = const Value.absent(),
                Value<String?> contactName = const Value.absent(),
                Value<String?> contactPhone = const Value.absent(),
                Value<String?> placeText = const Value.absent(),
                required DateTime photographedAt,
                required DateTime savedAt,
                Value<String?> encryptedImagePath = const Value.absent(),
                Value<DateTime?> eventDay = const Value.absent(),
                Value<int?> eventMinuteOfDay = const Value.absent(),
                required String sessionId,
                required String explainSchemaVersion,
                Value<String?> voiceEngine = const Value.absent(),
                Value<bool> audioSaved = const Value.absent(),
                Value<bool?> audioVerified = const Value.absent(),
                Value<int?> audioDurationMs = const Value.absent(),
                Value<String?> speechScript = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PapersCompanion.insert(
                id: id,
                title: title,
                status: status,
                todoRequired: todoRequired,
                todoText: todoText,
                dateDay: dateDay,
                dateMinuteOfDay: dateMinuteOfDay,
                dateText: dateText,
                cautionText: cautionText,
                contactName: contactName,
                contactPhone: contactPhone,
                placeText: placeText,
                photographedAt: photographedAt,
                savedAt: savedAt,
                encryptedImagePath: encryptedImagePath,
                eventDay: eventDay,
                eventMinuteOfDay: eventMinuteOfDay,
                sessionId: sessionId,
                explainSchemaVersion: explainSchemaVersion,
                voiceEngine: voiceEngine,
                audioSaved: audioSaved,
                audioVerified: audioVerified,
                audioDurationMs: audioDurationMs,
                speechScript: speechScript,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$PapersTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({paperParagraphsRefs = false, paperSpansRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (paperParagraphsRefs) db.paperParagraphs,
                    if (paperSpansRefs) db.paperSpans,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (paperParagraphsRefs)
                        await $_getPrefetchedData<
                          PaperRow,
                          $PapersTable,
                          PaperParagraphRow
                        >(
                          currentTable: table,
                          referencedTable: $$PapersTableReferences
                              ._paperParagraphsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PapersTableReferences(
                                db,
                                table,
                                p0,
                              ).paperParagraphsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.paperId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (paperSpansRefs)
                        await $_getPrefetchedData<
                          PaperRow,
                          $PapersTable,
                          PaperSpanRow
                        >(
                          currentTable: table,
                          referencedTable: $$PapersTableReferences
                              ._paperSpansRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PapersTableReferences(
                                db,
                                table,
                                p0,
                              ).paperSpansRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.paperId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PapersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PapersTable,
      PaperRow,
      $$PapersTableFilterComposer,
      $$PapersTableOrderingComposer,
      $$PapersTableAnnotationComposer,
      $$PapersTableCreateCompanionBuilder,
      $$PapersTableUpdateCompanionBuilder,
      (PaperRow, $$PapersTableReferences),
      PaperRow,
      PrefetchHooks Function({bool paperParagraphsRefs, bool paperSpansRefs})
    >;
typedef $$PaperParagraphsTableCreateCompanionBuilder =
    PaperParagraphsCompanion Function({
      required String paperId,
      required int position,
      required String value,
      Value<int> rowid,
    });
typedef $$PaperParagraphsTableUpdateCompanionBuilder =
    PaperParagraphsCompanion Function({
      Value<String> paperId,
      Value<int> position,
      Value<String> value,
      Value<int> rowid,
    });

final class $$PaperParagraphsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $PaperParagraphsTable,
          PaperParagraphRow
        > {
  $$PaperParagraphsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PapersTable _paperIdTable(_$AppDatabase db) =>
      db.papers.createAlias('paper_paragraphs__paper_id__papers__id');

  $$PapersTableProcessedTableManager get paperId {
    final $_column = $_itemColumn<String>('paper_id')!;

    final manager = $$PapersTableTableManager(
      $_db,
      $_db.papers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paperIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PaperParagraphsTableFilterComposer
    extends Composer<_$AppDatabase, $PaperParagraphsTable> {
  $$PaperParagraphsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  $$PapersTableFilterComposer get paperId {
    final $$PapersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableFilterComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperParagraphsTableOrderingComposer
    extends Composer<_$AppDatabase, $PaperParagraphsTable> {
  $$PaperParagraphsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  $$PapersTableOrderingComposer get paperId {
    final $$PapersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableOrderingComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperParagraphsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaperParagraphsTable> {
  $$PaperParagraphsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  $$PapersTableAnnotationComposer get paperId {
    final $$PapersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableAnnotationComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperParagraphsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaperParagraphsTable,
          PaperParagraphRow,
          $$PaperParagraphsTableFilterComposer,
          $$PaperParagraphsTableOrderingComposer,
          $$PaperParagraphsTableAnnotationComposer,
          $$PaperParagraphsTableCreateCompanionBuilder,
          $$PaperParagraphsTableUpdateCompanionBuilder,
          (PaperParagraphRow, $$PaperParagraphsTableReferences),
          PaperParagraphRow,
          PrefetchHooks Function({bool paperId})
        > {
  $$PaperParagraphsTableTableManager(
    _$AppDatabase db,
    $PaperParagraphsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaperParagraphsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaperParagraphsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaperParagraphsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> paperId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaperParagraphsCompanion(
                paperId: paperId,
                position: position,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String paperId,
                required int position,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => PaperParagraphsCompanion.insert(
                paperId: paperId,
                position: position,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PaperParagraphsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({paperId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (paperId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.paperId,
                                referencedTable:
                                    $$PaperParagraphsTableReferences
                                        ._paperIdTable(db),
                                referencedColumn:
                                    $$PaperParagraphsTableReferences
                                        ._paperIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PaperParagraphsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaperParagraphsTable,
      PaperParagraphRow,
      $$PaperParagraphsTableFilterComposer,
      $$PaperParagraphsTableOrderingComposer,
      $$PaperParagraphsTableAnnotationComposer,
      $$PaperParagraphsTableCreateCompanionBuilder,
      $$PaperParagraphsTableUpdateCompanionBuilder,
      (PaperParagraphRow, $$PaperParagraphsTableReferences),
      PaperParagraphRow,
      PrefetchHooks Function({bool paperId})
    >;
typedef $$PaperSpansTableCreateCompanionBuilder =
    PaperSpansCompanion Function({
      required String paperId,
      required int position,
      required String segmentId,
      required int startMs,
      required int endMs,
      required bool exact,
      Value<int> rowid,
    });
typedef $$PaperSpansTableUpdateCompanionBuilder =
    PaperSpansCompanion Function({
      Value<String> paperId,
      Value<int> position,
      Value<String> segmentId,
      Value<int> startMs,
      Value<int> endMs,
      Value<bool> exact,
      Value<int> rowid,
    });

final class $$PaperSpansTableReferences
    extends BaseReferences<_$AppDatabase, $PaperSpansTable, PaperSpanRow> {
  $$PaperSpansTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PapersTable _paperIdTable(_$AppDatabase db) =>
      db.papers.createAlias('paper_spans__paper_id__papers__id');

  $$PapersTableProcessedTableManager get paperId {
    final $_column = $_itemColumn<String>('paper_id')!;

    final manager = $$PapersTableTableManager(
      $_db,
      $_db.papers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paperIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PaperSpansTableFilterComposer
    extends Composer<_$AppDatabase, $PaperSpansTable> {
  $$PaperSpansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get segmentId => $composableBuilder(
    column: $table.segmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get exact => $composableBuilder(
    column: $table.exact,
    builder: (column) => ColumnFilters(column),
  );

  $$PapersTableFilterComposer get paperId {
    final $$PapersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableFilterComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperSpansTableOrderingComposer
    extends Composer<_$AppDatabase, $PaperSpansTable> {
  $$PaperSpansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get segmentId => $composableBuilder(
    column: $table.segmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get exact => $composableBuilder(
    column: $table.exact,
    builder: (column) => ColumnOrderings(column),
  );

  $$PapersTableOrderingComposer get paperId {
    final $$PapersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableOrderingComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperSpansTableAnnotationComposer
    extends Composer<_$AppDatabase, $PaperSpansTable> {
  $$PaperSpansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get segmentId =>
      $composableBuilder(column: $table.segmentId, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<bool> get exact =>
      $composableBuilder(column: $table.exact, builder: (column) => column);

  $$PapersTableAnnotationComposer get paperId {
    final $$PapersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paperId,
      referencedTable: $db.papers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PapersTableAnnotationComposer(
            $db: $db,
            $table: $db.papers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaperSpansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PaperSpansTable,
          PaperSpanRow,
          $$PaperSpansTableFilterComposer,
          $$PaperSpansTableOrderingComposer,
          $$PaperSpansTableAnnotationComposer,
          $$PaperSpansTableCreateCompanionBuilder,
          $$PaperSpansTableUpdateCompanionBuilder,
          (PaperSpanRow, $$PaperSpansTableReferences),
          PaperSpanRow,
          PrefetchHooks Function({bool paperId})
        > {
  $$PaperSpansTableTableManager(_$AppDatabase db, $PaperSpansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PaperSpansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PaperSpansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaperSpansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> paperId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> segmentId = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<bool> exact = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaperSpansCompanion(
                paperId: paperId,
                position: position,
                segmentId: segmentId,
                startMs: startMs,
                endMs: endMs,
                exact: exact,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String paperId,
                required int position,
                required String segmentId,
                required int startMs,
                required int endMs,
                required bool exact,
                Value<int> rowid = const Value.absent(),
              }) => PaperSpansCompanion.insert(
                paperId: paperId,
                position: position,
                segmentId: segmentId,
                startMs: startMs,
                endMs: endMs,
                exact: exact,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PaperSpansTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({paperId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (paperId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.paperId,
                                referencedTable: $$PaperSpansTableReferences
                                    ._paperIdTable(db),
                                referencedColumn: $$PaperSpansTableReferences
                                    ._paperIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PaperSpansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PaperSpansTable,
      PaperSpanRow,
      $$PaperSpansTableFilterComposer,
      $$PaperSpansTableOrderingComposer,
      $$PaperSpansTableAnnotationComposer,
      $$PaperSpansTableCreateCompanionBuilder,
      $$PaperSpansTableUpdateCompanionBuilder,
      (PaperSpanRow, $$PaperSpansTableReferences),
      PaperSpanRow,
      PrefetchHooks Function({bool paperId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$UsageCacheTableTableManager get usageCache =>
      $$UsageCacheTableTableManager(_db, _db.usageCache);
  $$RemindersTableTableManager get reminders =>
      $$RemindersTableTableManager(_db, _db.reminders);
  $$ReminderAlertsTableTableManager get reminderAlerts =>
      $$ReminderAlertsTableTableManager(_db, _db.reminderAlerts);
  $$PapersTableTableManager get papers =>
      $$PapersTableTableManager(_db, _db.papers);
  $$PaperParagraphsTableTableManager get paperParagraphs =>
      $$PaperParagraphsTableTableManager(_db, _db.paperParagraphs);
  $$PaperSpansTableTableManager get paperSpans =>
      $$PaperSpansTableTableManager(_db, _db.paperSpans);
}
