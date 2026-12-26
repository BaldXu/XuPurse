// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _initialBalanceMeta = const VerificationMeta(
    'initialBalance',
  );
  @override
  late final GeneratedColumn<int> initialBalance = GeneratedColumn<int>(
    'initial_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentBalanceMeta = const VerificationMeta(
    'currentBalance',
  );
  @override
  late final GeneratedColumn<int> currentBalance = GeneratedColumn<int>(
    'current_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('CNY'),
  );
  static const VerificationMeta _includeInAssetsMeta = const VerificationMeta(
    'includeInAssets',
  );
  @override
  late final GeneratedColumn<bool> includeInAssets = GeneratedColumn<bool>(
    'include_in_assets',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include_in_assets" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _creditLimitMeta = const VerificationMeta(
    'creditLimit',
  );
  @override
  late final GeneratedColumn<int> creditLimit = GeneratedColumn<int>(
    'credit_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cardCodeMeta = const VerificationMeta(
    'cardCode',
  );
  @override
  late final GeneratedColumn<String> cardCode = GeneratedColumn<String>(
    'card_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statementDateMeta = const VerificationMeta(
    'statementDate',
  );
  @override
  late final GeneratedColumn<int> statementDate = GeneratedColumn<int>(
    'statement_date',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repaymentDateMeta = const VerificationMeta(
    'repaymentDate',
  );
  @override
  late final GeneratedColumn<int> repaymentDate = GeneratedColumn<int>(
    'repayment_date',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remarkMeta = const VerificationMeta('remark');
  @override
  late final GeneratedColumn<String> remark = GeneratedColumn<String>(
    'remark',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _hideAmountMeta = const VerificationMeta(
    'hideAmount',
  );
  @override
  late final GeneratedColumn<bool> hideAmount = GeneratedColumn<bool>(
    'hide_amount',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hide_amount" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _yimuAssetIdMeta = const VerificationMeta(
    'yimuAssetId',
  );
  @override
  late final GeneratedColumn<int> yimuAssetId = GeneratedColumn<int>(
    'yimu_asset_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _zhouhuAccountIdMeta = const VerificationMeta(
    'zhouhuAccountId',
  );
  @override
  late final GeneratedColumn<int> zhouhuAccountId = GeneratedColumn<int>(
    'zhouhu_account_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qianjiAssetIdMeta = const VerificationMeta(
    'qianjiAssetId',
  );
  @override
  late final GeneratedColumn<int> qianjiAssetId = GeneratedColumn<int>(
    'qianji_asset_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    category,
    type,
    icon,
    color,
    initialBalance,
    currentBalance,
    currency,
    includeInAssets,
    creditLimit,
    cardCode,
    statementDate,
    repaymentDate,
    remark,
    enabled,
    hideAmount,
    yimuAssetId,
    zhouhuAccountId,
    qianjiAssetId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Account> instance, {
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
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('initial_balance')) {
      context.handle(
        _initialBalanceMeta,
        initialBalance.isAcceptableOrUnknown(
          data['initial_balance']!,
          _initialBalanceMeta,
        ),
      );
    }
    if (data.containsKey('current_balance')) {
      context.handle(
        _currentBalanceMeta,
        currentBalance.isAcceptableOrUnknown(
          data['current_balance']!,
          _currentBalanceMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('include_in_assets')) {
      context.handle(
        _includeInAssetsMeta,
        includeInAssets.isAcceptableOrUnknown(
          data['include_in_assets']!,
          _includeInAssetsMeta,
        ),
      );
    }
    if (data.containsKey('credit_limit')) {
      context.handle(
        _creditLimitMeta,
        creditLimit.isAcceptableOrUnknown(
          data['credit_limit']!,
          _creditLimitMeta,
        ),
      );
    }
    if (data.containsKey('card_code')) {
      context.handle(
        _cardCodeMeta,
        cardCode.isAcceptableOrUnknown(data['card_code']!, _cardCodeMeta),
      );
    }
    if (data.containsKey('statement_date')) {
      context.handle(
        _statementDateMeta,
        statementDate.isAcceptableOrUnknown(
          data['statement_date']!,
          _statementDateMeta,
        ),
      );
    }
    if (data.containsKey('repayment_date')) {
      context.handle(
        _repaymentDateMeta,
        repaymentDate.isAcceptableOrUnknown(
          data['repayment_date']!,
          _repaymentDateMeta,
        ),
      );
    }
    if (data.containsKey('remark')) {
      context.handle(
        _remarkMeta,
        remark.isAcceptableOrUnknown(data['remark']!, _remarkMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('hide_amount')) {
      context.handle(
        _hideAmountMeta,
        hideAmount.isAcceptableOrUnknown(data['hide_amount']!, _hideAmountMeta),
      );
    }
    if (data.containsKey('yimu_asset_id')) {
      context.handle(
        _yimuAssetIdMeta,
        yimuAssetId.isAcceptableOrUnknown(
          data['yimu_asset_id']!,
          _yimuAssetIdMeta,
        ),
      );
    }
    if (data.containsKey('zhouhu_account_id')) {
      context.handle(
        _zhouhuAccountIdMeta,
        zhouhuAccountId.isAcceptableOrUnknown(
          data['zhouhu_account_id']!,
          _zhouhuAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('qianji_asset_id')) {
      context.handle(
        _qianjiAssetIdMeta,
        qianjiAssetId.isAcceptableOrUnknown(
          data['qianji_asset_id']!,
          _qianjiAssetIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      initialBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}initial_balance'],
      )!,
      currentBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_balance'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      includeInAssets: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include_in_assets'],
      )!,
      creditLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit'],
      ),
      cardCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_code'],
      ),
      statementDate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}statement_date'],
      ),
      repaymentDate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repayment_date'],
      ),
      remark: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remark'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      hideAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hide_amount'],
      )!,
      yimuAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_asset_id'],
      ),
      zhouhuAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}zhouhu_account_id'],
      ),
      qianjiAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qianji_asset_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String name;
  final String category;
  final String type;
  final String? icon;
  final String? color;
  final int initialBalance;
  final int currentBalance;
  final String currency;
  final bool includeInAssets;
  final int? creditLimit;
  final String? cardCode;
  final int? statementDate;
  final int? repaymentDate;
  final String? remark;
  final bool enabled;

  /// 金额隐藏：开启后该账户余额在「离开 App 再回来」时打码为 ****，
  /// 单击恢复显示；任一账户开启时总资产同样打码。
  final bool hideAmount;
  final int? yimuAssetId;
  final int? zhouhuAccountId;
  final int? qianjiAssetId;
  final int createdAt;
  final int updatedAt;
  const Account({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    this.icon,
    this.color,
    required this.initialBalance,
    required this.currentBalance,
    required this.currency,
    required this.includeInAssets,
    this.creditLimit,
    this.cardCode,
    this.statementDate,
    this.repaymentDate,
    this.remark,
    required this.enabled,
    required this.hideAmount,
    this.yimuAssetId,
    this.zhouhuAccountId,
    this.qianjiAssetId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['category'] = Variable<String>(category);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    map['initial_balance'] = Variable<int>(initialBalance);
    map['current_balance'] = Variable<int>(currentBalance);
    map['currency'] = Variable<String>(currency);
    map['include_in_assets'] = Variable<bool>(includeInAssets);
    if (!nullToAbsent || creditLimit != null) {
      map['credit_limit'] = Variable<int>(creditLimit);
    }
    if (!nullToAbsent || cardCode != null) {
      map['card_code'] = Variable<String>(cardCode);
    }
    if (!nullToAbsent || statementDate != null) {
      map['statement_date'] = Variable<int>(statementDate);
    }
    if (!nullToAbsent || repaymentDate != null) {
      map['repayment_date'] = Variable<int>(repaymentDate);
    }
    if (!nullToAbsent || remark != null) {
      map['remark'] = Variable<String>(remark);
    }
    map['enabled'] = Variable<bool>(enabled);
    map['hide_amount'] = Variable<bool>(hideAmount);
    if (!nullToAbsent || yimuAssetId != null) {
      map['yimu_asset_id'] = Variable<int>(yimuAssetId);
    }
    if (!nullToAbsent || zhouhuAccountId != null) {
      map['zhouhu_account_id'] = Variable<int>(zhouhuAccountId);
    }
    if (!nullToAbsent || qianjiAssetId != null) {
      map['qianji_asset_id'] = Variable<int>(qianjiAssetId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      category: Value(category),
      type: Value(type),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      initialBalance: Value(initialBalance),
      currentBalance: Value(currentBalance),
      currency: Value(currency),
      includeInAssets: Value(includeInAssets),
      creditLimit: creditLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(creditLimit),
      cardCode: cardCode == null && nullToAbsent
          ? const Value.absent()
          : Value(cardCode),
      statementDate: statementDate == null && nullToAbsent
          ? const Value.absent()
          : Value(statementDate),
      repaymentDate: repaymentDate == null && nullToAbsent
          ? const Value.absent()
          : Value(repaymentDate),
      remark: remark == null && nullToAbsent
          ? const Value.absent()
          : Value(remark),
      enabled: Value(enabled),
      hideAmount: Value(hideAmount),
      yimuAssetId: yimuAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuAssetId),
      zhouhuAccountId: zhouhuAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(zhouhuAccountId),
      qianjiAssetId: qianjiAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(qianjiAssetId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Account.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String>(json['category']),
      type: serializer.fromJson<String>(json['type']),
      icon: serializer.fromJson<String?>(json['icon']),
      color: serializer.fromJson<String?>(json['color']),
      initialBalance: serializer.fromJson<int>(json['initialBalance']),
      currentBalance: serializer.fromJson<int>(json['currentBalance']),
      currency: serializer.fromJson<String>(json['currency']),
      includeInAssets: serializer.fromJson<bool>(json['includeInAssets']),
      creditLimit: serializer.fromJson<int?>(json['creditLimit']),
      cardCode: serializer.fromJson<String?>(json['cardCode']),
      statementDate: serializer.fromJson<int?>(json['statementDate']),
      repaymentDate: serializer.fromJson<int?>(json['repaymentDate']),
      remark: serializer.fromJson<String?>(json['remark']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      hideAmount: serializer.fromJson<bool>(json['hideAmount']),
      yimuAssetId: serializer.fromJson<int?>(json['yimuAssetId']),
      zhouhuAccountId: serializer.fromJson<int?>(json['zhouhuAccountId']),
      qianjiAssetId: serializer.fromJson<int?>(json['qianjiAssetId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String>(category),
      'type': serializer.toJson<String>(type),
      'icon': serializer.toJson<String?>(icon),
      'color': serializer.toJson<String?>(color),
      'initialBalance': serializer.toJson<int>(initialBalance),
      'currentBalance': serializer.toJson<int>(currentBalance),
      'currency': serializer.toJson<String>(currency),
      'includeInAssets': serializer.toJson<bool>(includeInAssets),
      'creditLimit': serializer.toJson<int?>(creditLimit),
      'cardCode': serializer.toJson<String?>(cardCode),
      'statementDate': serializer.toJson<int?>(statementDate),
      'repaymentDate': serializer.toJson<int?>(repaymentDate),
      'remark': serializer.toJson<String?>(remark),
      'enabled': serializer.toJson<bool>(enabled),
      'hideAmount': serializer.toJson<bool>(hideAmount),
      'yimuAssetId': serializer.toJson<int?>(yimuAssetId),
      'zhouhuAccountId': serializer.toJson<int?>(zhouhuAccountId),
      'qianjiAssetId': serializer.toJson<int?>(qianjiAssetId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Account copyWith({
    String? id,
    String? name,
    String? category,
    String? type,
    Value<String?> icon = const Value.absent(),
    Value<String?> color = const Value.absent(),
    int? initialBalance,
    int? currentBalance,
    String? currency,
    bool? includeInAssets,
    Value<int?> creditLimit = const Value.absent(),
    Value<String?> cardCode = const Value.absent(),
    Value<int?> statementDate = const Value.absent(),
    Value<int?> repaymentDate = const Value.absent(),
    Value<String?> remark = const Value.absent(),
    bool? enabled,
    bool? hideAmount,
    Value<int?> yimuAssetId = const Value.absent(),
    Value<int?> zhouhuAccountId = const Value.absent(),
    Value<int?> qianjiAssetId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Account(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    type: type ?? this.type,
    icon: icon.present ? icon.value : this.icon,
    color: color.present ? color.value : this.color,
    initialBalance: initialBalance ?? this.initialBalance,
    currentBalance: currentBalance ?? this.currentBalance,
    currency: currency ?? this.currency,
    includeInAssets: includeInAssets ?? this.includeInAssets,
    creditLimit: creditLimit.present ? creditLimit.value : this.creditLimit,
    cardCode: cardCode.present ? cardCode.value : this.cardCode,
    statementDate: statementDate.present
        ? statementDate.value
        : this.statementDate,
    repaymentDate: repaymentDate.present
        ? repaymentDate.value
        : this.repaymentDate,
    remark: remark.present ? remark.value : this.remark,
    enabled: enabled ?? this.enabled,
    hideAmount: hideAmount ?? this.hideAmount,
    yimuAssetId: yimuAssetId.present ? yimuAssetId.value : this.yimuAssetId,
    zhouhuAccountId: zhouhuAccountId.present
        ? zhouhuAccountId.value
        : this.zhouhuAccountId,
    qianjiAssetId: qianjiAssetId.present
        ? qianjiAssetId.value
        : this.qianjiAssetId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      type: data.type.present ? data.type.value : this.type,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      initialBalance: data.initialBalance.present
          ? data.initialBalance.value
          : this.initialBalance,
      currentBalance: data.currentBalance.present
          ? data.currentBalance.value
          : this.currentBalance,
      currency: data.currency.present ? data.currency.value : this.currency,
      includeInAssets: data.includeInAssets.present
          ? data.includeInAssets.value
          : this.includeInAssets,
      creditLimit: data.creditLimit.present
          ? data.creditLimit.value
          : this.creditLimit,
      cardCode: data.cardCode.present ? data.cardCode.value : this.cardCode,
      statementDate: data.statementDate.present
          ? data.statementDate.value
          : this.statementDate,
      repaymentDate: data.repaymentDate.present
          ? data.repaymentDate.value
          : this.repaymentDate,
      remark: data.remark.present ? data.remark.value : this.remark,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      hideAmount: data.hideAmount.present
          ? data.hideAmount.value
          : this.hideAmount,
      yimuAssetId: data.yimuAssetId.present
          ? data.yimuAssetId.value
          : this.yimuAssetId,
      zhouhuAccountId: data.zhouhuAccountId.present
          ? data.zhouhuAccountId.value
          : this.zhouhuAccountId,
      qianjiAssetId: data.qianjiAssetId.present
          ? data.qianjiAssetId.value
          : this.qianjiAssetId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('type: $type, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('initialBalance: $initialBalance, ')
          ..write('currentBalance: $currentBalance, ')
          ..write('currency: $currency, ')
          ..write('includeInAssets: $includeInAssets, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('cardCode: $cardCode, ')
          ..write('statementDate: $statementDate, ')
          ..write('repaymentDate: $repaymentDate, ')
          ..write('remark: $remark, ')
          ..write('enabled: $enabled, ')
          ..write('hideAmount: $hideAmount, ')
          ..write('yimuAssetId: $yimuAssetId, ')
          ..write('zhouhuAccountId: $zhouhuAccountId, ')
          ..write('qianjiAssetId: $qianjiAssetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    category,
    type,
    icon,
    color,
    initialBalance,
    currentBalance,
    currency,
    includeInAssets,
    creditLimit,
    cardCode,
    statementDate,
    repaymentDate,
    remark,
    enabled,
    hideAmount,
    yimuAssetId,
    zhouhuAccountId,
    qianjiAssetId,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.name == this.name &&
          other.category == this.category &&
          other.type == this.type &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.initialBalance == this.initialBalance &&
          other.currentBalance == this.currentBalance &&
          other.currency == this.currency &&
          other.includeInAssets == this.includeInAssets &&
          other.creditLimit == this.creditLimit &&
          other.cardCode == this.cardCode &&
          other.statementDate == this.statementDate &&
          other.repaymentDate == this.repaymentDate &&
          other.remark == this.remark &&
          other.enabled == this.enabled &&
          other.hideAmount == this.hideAmount &&
          other.yimuAssetId == this.yimuAssetId &&
          other.zhouhuAccountId == this.zhouhuAccountId &&
          other.qianjiAssetId == this.qianjiAssetId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> category;
  final Value<String> type;
  final Value<String?> icon;
  final Value<String?> color;
  final Value<int> initialBalance;
  final Value<int> currentBalance;
  final Value<String> currency;
  final Value<bool> includeInAssets;
  final Value<int?> creditLimit;
  final Value<String?> cardCode;
  final Value<int?> statementDate;
  final Value<int?> repaymentDate;
  final Value<String?> remark;
  final Value<bool> enabled;
  final Value<bool> hideAmount;
  final Value<int?> yimuAssetId;
  final Value<int?> zhouhuAccountId;
  final Value<int?> qianjiAssetId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.type = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.initialBalance = const Value.absent(),
    this.currentBalance = const Value.absent(),
    this.currency = const Value.absent(),
    this.includeInAssets = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.cardCode = const Value.absent(),
    this.statementDate = const Value.absent(),
    this.repaymentDate = const Value.absent(),
    this.remark = const Value.absent(),
    this.enabled = const Value.absent(),
    this.hideAmount = const Value.absent(),
    this.yimuAssetId = const Value.absent(),
    this.zhouhuAccountId = const Value.absent(),
    this.qianjiAssetId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required String category,
    required String type,
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.initialBalance = const Value.absent(),
    this.currentBalance = const Value.absent(),
    this.currency = const Value.absent(),
    this.includeInAssets = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.cardCode = const Value.absent(),
    this.statementDate = const Value.absent(),
    this.repaymentDate = const Value.absent(),
    this.remark = const Value.absent(),
    this.enabled = const Value.absent(),
    this.hideAmount = const Value.absent(),
    this.yimuAssetId = const Value.absent(),
    this.zhouhuAccountId = const Value.absent(),
    this.qianjiAssetId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       category = Value(category),
       type = Value(type),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? type,
    Expression<String>? icon,
    Expression<String>? color,
    Expression<int>? initialBalance,
    Expression<int>? currentBalance,
    Expression<String>? currency,
    Expression<bool>? includeInAssets,
    Expression<int>? creditLimit,
    Expression<String>? cardCode,
    Expression<int>? statementDate,
    Expression<int>? repaymentDate,
    Expression<String>? remark,
    Expression<bool>? enabled,
    Expression<bool>? hideAmount,
    Expression<int>? yimuAssetId,
    Expression<int>? zhouhuAccountId,
    Expression<int>? qianjiAssetId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (type != null) 'type': type,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (initialBalance != null) 'initial_balance': initialBalance,
      if (currentBalance != null) 'current_balance': currentBalance,
      if (currency != null) 'currency': currency,
      if (includeInAssets != null) 'include_in_assets': includeInAssets,
      if (creditLimit != null) 'credit_limit': creditLimit,
      if (cardCode != null) 'card_code': cardCode,
      if (statementDate != null) 'statement_date': statementDate,
      if (repaymentDate != null) 'repayment_date': repaymentDate,
      if (remark != null) 'remark': remark,
      if (enabled != null) 'enabled': enabled,
      if (hideAmount != null) 'hide_amount': hideAmount,
      if (yimuAssetId != null) 'yimu_asset_id': yimuAssetId,
      if (zhouhuAccountId != null) 'zhouhu_account_id': zhouhuAccountId,
      if (qianjiAssetId != null) 'qianji_asset_id': qianjiAssetId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? category,
    Value<String>? type,
    Value<String?>? icon,
    Value<String?>? color,
    Value<int>? initialBalance,
    Value<int>? currentBalance,
    Value<String>? currency,
    Value<bool>? includeInAssets,
    Value<int?>? creditLimit,
    Value<String?>? cardCode,
    Value<int?>? statementDate,
    Value<int?>? repaymentDate,
    Value<String?>? remark,
    Value<bool>? enabled,
    Value<bool>? hideAmount,
    Value<int?>? yimuAssetId,
    Value<int?>? zhouhuAccountId,
    Value<int?>? qianjiAssetId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      initialBalance: initialBalance ?? this.initialBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      currency: currency ?? this.currency,
      includeInAssets: includeInAssets ?? this.includeInAssets,
      creditLimit: creditLimit ?? this.creditLimit,
      cardCode: cardCode ?? this.cardCode,
      statementDate: statementDate ?? this.statementDate,
      repaymentDate: repaymentDate ?? this.repaymentDate,
      remark: remark ?? this.remark,
      enabled: enabled ?? this.enabled,
      hideAmount: hideAmount ?? this.hideAmount,
      yimuAssetId: yimuAssetId ?? this.yimuAssetId,
      zhouhuAccountId: zhouhuAccountId ?? this.zhouhuAccountId,
      qianjiAssetId: qianjiAssetId ?? this.qianjiAssetId,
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
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (initialBalance.present) {
      map['initial_balance'] = Variable<int>(initialBalance.value);
    }
    if (currentBalance.present) {
      map['current_balance'] = Variable<int>(currentBalance.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (includeInAssets.present) {
      map['include_in_assets'] = Variable<bool>(includeInAssets.value);
    }
    if (creditLimit.present) {
      map['credit_limit'] = Variable<int>(creditLimit.value);
    }
    if (cardCode.present) {
      map['card_code'] = Variable<String>(cardCode.value);
    }
    if (statementDate.present) {
      map['statement_date'] = Variable<int>(statementDate.value);
    }
    if (repaymentDate.present) {
      map['repayment_date'] = Variable<int>(repaymentDate.value);
    }
    if (remark.present) {
      map['remark'] = Variable<String>(remark.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (hideAmount.present) {
      map['hide_amount'] = Variable<bool>(hideAmount.value);
    }
    if (yimuAssetId.present) {
      map['yimu_asset_id'] = Variable<int>(yimuAssetId.value);
    }
    if (zhouhuAccountId.present) {
      map['zhouhu_account_id'] = Variable<int>(zhouhuAccountId.value);
    }
    if (qianjiAssetId.present) {
      map['qianji_asset_id'] = Variable<int>(qianjiAssetId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('type: $type, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('initialBalance: $initialBalance, ')
          ..write('currentBalance: $currentBalance, ')
          ..write('currency: $currency, ')
          ..write('includeInAssets: $includeInAssets, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('cardCode: $cardCode, ')
          ..write('statementDate: $statementDate, ')
          ..write('repaymentDate: $repaymentDate, ')
          ..write('remark: $remark, ')
          ..write('enabled: $enabled, ')
          ..write('hideAmount: $hideAmount, ')
          ..write('yimuAssetId: $yimuAssetId, ')
          ..write('zhouhuAccountId: $zhouhuAccountId, ')
          ..write('qianjiAssetId: $qianjiAssetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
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
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customNameMeta = const VerificationMeta(
    'customName',
  );
  @override
  late final GeneratedColumn<bool> customName = GeneratedColumn<bool>(
    'custom_name',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("custom_name" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _defaultSelectMeta = const VerificationMeta(
    'defaultSelect',
  );
  @override
  late final GeneratedColumn<bool> defaultSelect = GeneratedColumn<bool>(
    'default_select',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("default_select" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _seedKeyMeta = const VerificationMeta(
    'seedKey',
  );
  @override
  late final GeneratedColumn<String> seedKey = GeneratedColumn<String>(
    'seed_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    name,
    icon,
    color,
    parentId,
    customName,
    defaultSelect,
    sort,
    seedKey,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('custom_name')) {
      context.handle(
        _customNameMeta,
        customName.isAcceptableOrUnknown(data['custom_name']!, _customNameMeta),
      );
    }
    if (data.containsKey('default_select')) {
      context.handle(
        _defaultSelectMeta,
        defaultSelect.isAcceptableOrUnknown(
          data['default_select']!,
          _defaultSelectMeta,
        ),
      );
    }
    if (data.containsKey('sort')) {
      context.handle(
        _sortMeta,
        sort.isAcceptableOrUnknown(data['sort']!, _sortMeta),
      );
    }
    if (data.containsKey('seed_key')) {
      context.handle(
        _seedKeyMeta,
        seedKey.isAcceptableOrUnknown(data['seed_key']!, _seedKeyMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      customName: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}custom_name'],
      )!,
      defaultSelect: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}default_select'],
      )!,
      sort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort'],
      )!,
      seedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seed_key'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final String id;
  final String type;
  final String name;
  final String? icon;
  final String? color;
  final String? parentId;
  final bool customName;
  final bool defaultSelect;
  final int sort;
  final String? seedKey;
  final int createdAt;
  final int updatedAt;
  const Category({
    required this.id,
    required this.type,
    required this.name,
    this.icon,
    this.color,
    this.parentId,
    required this.customName,
    required this.defaultSelect,
    required this.sort,
    this.seedKey,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['custom_name'] = Variable<bool>(customName);
    map['default_select'] = Variable<bool>(defaultSelect);
    map['sort'] = Variable<int>(sort);
    if (!nullToAbsent || seedKey != null) {
      map['seed_key'] = Variable<String>(seedKey);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      type: Value(type),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      customName: Value(customName),
      defaultSelect: Value(defaultSelect),
      sort: Value(sort),
      seedKey: seedKey == null && nullToAbsent
          ? const Value.absent()
          : Value(seedKey),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      color: serializer.fromJson<String?>(json['color']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      customName: serializer.fromJson<bool>(json['customName']),
      defaultSelect: serializer.fromJson<bool>(json['defaultSelect']),
      sort: serializer.fromJson<int>(json['sort']),
      seedKey: serializer.fromJson<String?>(json['seedKey']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'color': serializer.toJson<String?>(color),
      'parentId': serializer.toJson<String?>(parentId),
      'customName': serializer.toJson<bool>(customName),
      'defaultSelect': serializer.toJson<bool>(defaultSelect),
      'sort': serializer.toJson<int>(sort),
      'seedKey': serializer.toJson<String?>(seedKey),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Category copyWith({
    String? id,
    String? type,
    String? name,
    Value<String?> icon = const Value.absent(),
    Value<String?> color = const Value.absent(),
    Value<String?> parentId = const Value.absent(),
    bool? customName,
    bool? defaultSelect,
    int? sort,
    Value<String?> seedKey = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Category(
    id: id ?? this.id,
    type: type ?? this.type,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    color: color.present ? color.value : this.color,
    parentId: parentId.present ? parentId.value : this.parentId,
    customName: customName ?? this.customName,
    defaultSelect: defaultSelect ?? this.defaultSelect,
    sort: sort ?? this.sort,
    seedKey: seedKey.present ? seedKey.value : this.seedKey,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      customName: data.customName.present
          ? data.customName.value
          : this.customName,
      defaultSelect: data.defaultSelect.present
          ? data.defaultSelect.value
          : this.defaultSelect,
      sort: data.sort.present ? data.sort.value : this.sort,
      seedKey: data.seedKey.present ? data.seedKey.value : this.seedKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('parentId: $parentId, ')
          ..write('customName: $customName, ')
          ..write('defaultSelect: $defaultSelect, ')
          ..write('sort: $sort, ')
          ..write('seedKey: $seedKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    name,
    icon,
    color,
    parentId,
    customName,
    defaultSelect,
    sort,
    seedKey,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.type == this.type &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.parentId == this.parentId &&
          other.customName == this.customName &&
          other.defaultSelect == this.defaultSelect &&
          other.sort == this.sort &&
          other.seedKey == this.seedKey &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> name;
  final Value<String?> icon;
  final Value<String?> color;
  final Value<String?> parentId;
  final Value<bool> customName;
  final Value<bool> defaultSelect;
  final Value<int> sort;
  final Value<String?> seedKey;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.parentId = const Value.absent(),
    this.customName = const Value.absent(),
    this.defaultSelect = const Value.absent(),
    this.sort = const Value.absent(),
    this.seedKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String type,
    required String name,
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.parentId = const Value.absent(),
    this.customName = const Value.absent(),
    this.defaultSelect = const Value.absent(),
    this.sort = const Value.absent(),
    this.seedKey = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Category> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? color,
    Expression<String>? parentId,
    Expression<bool>? customName,
    Expression<bool>? defaultSelect,
    Expression<int>? sort,
    Expression<String>? seedKey,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (parentId != null) 'parent_id': parentId,
      if (customName != null) 'custom_name': customName,
      if (defaultSelect != null) 'default_select': defaultSelect,
      if (sort != null) 'sort': sort,
      if (seedKey != null) 'seed_key': seedKey,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? name,
    Value<String?>? icon,
    Value<String?>? color,
    Value<String?>? parentId,
    Value<bool>? customName,
    Value<bool>? defaultSelect,
    Value<int>? sort,
    Value<String?>? seedKey,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      parentId: parentId ?? this.parentId,
      customName: customName ?? this.customName,
      defaultSelect: defaultSelect ?? this.defaultSelect,
      sort: sort ?? this.sort,
      seedKey: seedKey ?? this.seedKey,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (customName.present) {
      map['custom_name'] = Variable<bool>(customName.value);
    }
    if (defaultSelect.present) {
      map['default_select'] = Variable<bool>(defaultSelect.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
    }
    if (seedKey.present) {
      map['seed_key'] = Variable<String>(seedKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('parentId: $parentId, ')
          ..write('customName: $customName, ')
          ..write('defaultSelect: $defaultSelect, ')
          ..write('sort: $sort, ')
          ..write('seedKey: $seedKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, Tag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preferCurrencyMeta = const VerificationMeta(
    'preferCurrency',
  );
  @override
  late final GeneratedColumn<String> preferCurrency = GeneratedColumn<String>(
    'prefer_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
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
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    color,
    groupId,
    icon,
    preferCurrency,
    sort,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Tag> instance, {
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
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('prefer_currency')) {
      context.handle(
        _preferCurrencyMeta,
        preferCurrency.isAcceptableOrUnknown(
          data['prefer_currency']!,
          _preferCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('sort')) {
      context.handle(
        _sortMeta,
        sort.isAcceptableOrUnknown(data['sort']!, _sortMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Tag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Tag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      preferCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prefer_currency'],
      ),
      sort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class Tag extends DataClass implements Insertable<Tag> {
  final String id;
  final String name;
  final String? color;
  final String? groupId;

  /// 自定义图片引用（`custom:<id>`，图片存全局库、不随备份导出）。
  final String? icon;
  final String? preferCurrency;
  final int sort;
  final int createdAt;
  final int updatedAt;
  const Tag({
    required this.id,
    required this.name,
    this.color,
    this.groupId,
    this.icon,
    this.preferCurrency,
    required this.sort,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    if (!nullToAbsent || groupId != null) {
      map['group_id'] = Variable<String>(groupId);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || preferCurrency != null) {
      map['prefer_currency'] = Variable<String>(preferCurrency);
    }
    map['sort'] = Variable<int>(sort);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      name: Value(name),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      groupId: groupId == null && nullToAbsent
          ? const Value.absent()
          : Value(groupId),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      preferCurrency: preferCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(preferCurrency),
      sort: Value(sort),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Tag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Tag(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      color: serializer.fromJson<String?>(json['color']),
      groupId: serializer.fromJson<String?>(json['groupId']),
      icon: serializer.fromJson<String?>(json['icon']),
      preferCurrency: serializer.fromJson<String?>(json['preferCurrency']),
      sort: serializer.fromJson<int>(json['sort']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'color': serializer.toJson<String?>(color),
      'groupId': serializer.toJson<String?>(groupId),
      'icon': serializer.toJson<String?>(icon),
      'preferCurrency': serializer.toJson<String?>(preferCurrency),
      'sort': serializer.toJson<int>(sort),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Tag copyWith({
    String? id,
    String? name,
    Value<String?> color = const Value.absent(),
    Value<String?> groupId = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> preferCurrency = const Value.absent(),
    int? sort,
    int? createdAt,
    int? updatedAt,
  }) => Tag(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color.present ? color.value : this.color,
    groupId: groupId.present ? groupId.value : this.groupId,
    icon: icon.present ? icon.value : this.icon,
    preferCurrency: preferCurrency.present
        ? preferCurrency.value
        : this.preferCurrency,
    sort: sort ?? this.sort,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Tag copyWithCompanion(TagsCompanion data) {
    return Tag(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      icon: data.icon.present ? data.icon.value : this.icon,
      preferCurrency: data.preferCurrency.present
          ? data.preferCurrency.value
          : this.preferCurrency,
      sort: data.sort.present ? data.sort.value : this.sort,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Tag(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('groupId: $groupId, ')
          ..write('icon: $icon, ')
          ..write('preferCurrency: $preferCurrency, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    color,
    groupId,
    icon,
    preferCurrency,
    sort,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tag &&
          other.id == this.id &&
          other.name == this.name &&
          other.color == this.color &&
          other.groupId == this.groupId &&
          other.icon == this.icon &&
          other.preferCurrency == this.preferCurrency &&
          other.sort == this.sort &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TagsCompanion extends UpdateCompanion<Tag> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> color;
  final Value<String?> groupId;
  final Value<String?> icon;
  final Value<String?> preferCurrency;
  final Value<int> sort;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.groupId = const Value.absent(),
    this.icon = const Value.absent(),
    this.preferCurrency = const Value.absent(),
    this.sort = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String name,
    this.color = const Value.absent(),
    this.groupId = const Value.absent(),
    this.icon = const Value.absent(),
    this.preferCurrency = const Value.absent(),
    this.sort = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Tag> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? color,
    Expression<String>? groupId,
    Expression<String>? icon,
    Expression<String>? preferCurrency,
    Expression<int>? sort,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (groupId != null) 'group_id': groupId,
      if (icon != null) 'icon': icon,
      if (preferCurrency != null) 'prefer_currency': preferCurrency,
      if (sort != null) 'sort': sort,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? color,
    Value<String?>? groupId,
    Value<String?>? icon,
    Value<String?>? preferCurrency,
    Value<int>? sort,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      groupId: groupId ?? this.groupId,
      icon: icon ?? this.icon,
      preferCurrency: preferCurrency ?? this.preferCurrency,
      sort: sort ?? this.sort,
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
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (preferCurrency.present) {
      map['prefer_currency'] = Variable<String>(preferCurrency.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('groupId: $groupId, ')
          ..write('icon: $icon, ')
          ..write('preferCurrency: $preferCurrency, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagGroupsTable extends TagGroups
    with TableInfo<$TagGroupsTable, TagGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagGroupsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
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
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, sort, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tag_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagGroup> instance, {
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
    if (data.containsKey('sort')) {
      context.handle(
        _sortMeta,
        sort.isAcceptableOrUnknown(data['sort']!, _sortMeta),
      );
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
  TagGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TagGroupsTable createAlias(String alias) {
    return $TagGroupsTable(attachedDatabase, alias);
  }
}

class TagGroup extends DataClass implements Insertable<TagGroup> {
  final String id;
  final String name;
  final int sort;
  final int createdAt;
  const TagGroup({
    required this.id,
    required this.name,
    required this.sort,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['sort'] = Variable<int>(sort);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TagGroupsCompanion toCompanion(bool nullToAbsent) {
    return TagGroupsCompanion(
      id: Value(id),
      name: Value(name),
      sort: Value(sort),
      createdAt: Value(createdAt),
    );
  }

  factory TagGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagGroup(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      sort: serializer.fromJson<int>(json['sort']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'sort': serializer.toJson<int>(sort),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TagGroup copyWith({String? id, String? name, int? sort, int? createdAt}) =>
      TagGroup(
        id: id ?? this.id,
        name: name ?? this.name,
        sort: sort ?? this.sort,
        createdAt: createdAt ?? this.createdAt,
      );
  TagGroup copyWithCompanion(TagGroupsCompanion data) {
    return TagGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sort: data.sort.present ? data.sort.value : this.sort,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, sort, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.sort == this.sort &&
          other.createdAt == this.createdAt);
}

class TagGroupsCompanion extends UpdateCompanion<TagGroup> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> sort;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TagGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sort = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagGroupsCompanion.insert({
    required String id,
    required String name,
    this.sort = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<TagGroup> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? sort,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sort != null) 'sort': sort,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? sort,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TagGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      sort: sort ?? this.sort,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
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
    return (StringBuffer('TagGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillsTable extends Bills with TableInfo<$BillsTable, Bill> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _incomeAccountIdMeta = const VerificationMeta(
    'incomeAccountId',
  );
  @override
  late final GeneratedColumn<String> incomeAccountId = GeneratedColumn<String>(
    'income_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationLatMeta = const VerificationMeta(
    'locationLat',
  );
  @override
  late final GeneratedColumn<double> locationLat = GeneratedColumn<double>(
    'location_lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _locationLngMeta = const VerificationMeta(
    'locationLng',
  );
  @override
  late final GeneratedColumn<double> locationLng = GeneratedColumn<double>(
    'location_lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imagesMeta = const VerificationMeta('images');
  @override
  late final GeneratedColumn<String> images = GeneratedColumn<String>(
    'images',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyAmountMeta = const VerificationMeta(
    'currencyAmount',
  );
  @override
  late final GeneratedColumn<int> currencyAmount = GeneratedColumn<int>(
    'currency_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseCurrencyMeta = const VerificationMeta(
    'baseCurrency',
  );
  @override
  late final GeneratedColumn<String> baseCurrency = GeneratedColumn<String>(
    'base_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extraMeta = const VerificationMeta('extra');
  @override
  late final GeneratedColumn<String> extra = GeneratedColumn<String>(
    'extra',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _creatorIdMeta = const VerificationMeta(
    'creatorId',
  );
  @override
  late final GeneratedColumn<String> creatorId = GeneratedColumn<String>(
    'creator_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    categoryId,
    amount,
    accountId,
    incomeAccountId,
    time,
    comment,
    locationLat,
    locationLng,
    images,
    currencyCode,
    currencyAmount,
    baseCurrency,
    extra,
    creatorId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bills';
  @override
  VerificationContext validateIntegrity(
    Insertable<Bill> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('income_account_id')) {
      context.handle(
        _incomeAccountIdMeta,
        incomeAccountId.isAcceptableOrUnknown(
          data['income_account_id']!,
          _incomeAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('location_lat')) {
      context.handle(
        _locationLatMeta,
        locationLat.isAcceptableOrUnknown(
          data['location_lat']!,
          _locationLatMeta,
        ),
      );
    }
    if (data.containsKey('location_lng')) {
      context.handle(
        _locationLngMeta,
        locationLng.isAcceptableOrUnknown(
          data['location_lng']!,
          _locationLngMeta,
        ),
      );
    }
    if (data.containsKey('images')) {
      context.handle(
        _imagesMeta,
        images.isAcceptableOrUnknown(data['images']!, _imagesMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('currency_amount')) {
      context.handle(
        _currencyAmountMeta,
        currencyAmount.isAcceptableOrUnknown(
          data['currency_amount']!,
          _currencyAmountMeta,
        ),
      );
    }
    if (data.containsKey('base_currency')) {
      context.handle(
        _baseCurrencyMeta,
        baseCurrency.isAcceptableOrUnknown(
          data['base_currency']!,
          _baseCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('extra')) {
      context.handle(
        _extraMeta,
        extra.isAcceptableOrUnknown(data['extra']!, _extraMeta),
      );
    }
    if (data.containsKey('creator_id')) {
      context.handle(
        _creatorIdMeta,
        creatorId.isAcceptableOrUnknown(data['creator_id']!, _creatorIdMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bill map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bill(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      incomeAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_account_id'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      locationLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}location_lat'],
      ),
      locationLng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}location_lng'],
      ),
      images: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}images'],
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      ),
      currencyAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}currency_amount'],
      ),
      baseCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_currency'],
      ),
      extra: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra'],
      ),
      creatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creator_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BillsTable createAlias(String alias) {
    return $BillsTable(attachedDatabase, alias);
  }
}

class Bill extends DataClass implements Insertable<Bill> {
  final String id;
  final String type;
  final String categoryId;
  final int amount;
  final String? accountId;
  final String? incomeAccountId;
  final int time;
  final String? comment;
  final double? locationLat;
  final double? locationLng;
  final String? images;
  final String? currencyCode;
  final int? currencyAmount;
  final String? baseCurrency;
  final String? extra;
  final String? creatorId;
  final int createdAt;
  final int updatedAt;
  const Bill({
    required this.id,
    required this.type,
    required this.categoryId,
    required this.amount,
    this.accountId,
    this.incomeAccountId,
    required this.time,
    this.comment,
    this.locationLat,
    this.locationLng,
    this.images,
    this.currencyCode,
    this.currencyAmount,
    this.baseCurrency,
    this.extra,
    this.creatorId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['category_id'] = Variable<String>(categoryId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || incomeAccountId != null) {
      map['income_account_id'] = Variable<String>(incomeAccountId);
    }
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || locationLat != null) {
      map['location_lat'] = Variable<double>(locationLat);
    }
    if (!nullToAbsent || locationLng != null) {
      map['location_lng'] = Variable<double>(locationLng);
    }
    if (!nullToAbsent || images != null) {
      map['images'] = Variable<String>(images);
    }
    if (!nullToAbsent || currencyCode != null) {
      map['currency_code'] = Variable<String>(currencyCode);
    }
    if (!nullToAbsent || currencyAmount != null) {
      map['currency_amount'] = Variable<int>(currencyAmount);
    }
    if (!nullToAbsent || baseCurrency != null) {
      map['base_currency'] = Variable<String>(baseCurrency);
    }
    if (!nullToAbsent || extra != null) {
      map['extra'] = Variable<String>(extra);
    }
    if (!nullToAbsent || creatorId != null) {
      map['creator_id'] = Variable<String>(creatorId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BillsCompanion toCompanion(bool nullToAbsent) {
    return BillsCompanion(
      id: Value(id),
      type: Value(type),
      categoryId: Value(categoryId),
      amount: Value(amount),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      incomeAccountId: incomeAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(incomeAccountId),
      time: Value(time),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      locationLat: locationLat == null && nullToAbsent
          ? const Value.absent()
          : Value(locationLat),
      locationLng: locationLng == null && nullToAbsent
          ? const Value.absent()
          : Value(locationLng),
      images: images == null && nullToAbsent
          ? const Value.absent()
          : Value(images),
      currencyCode: currencyCode == null && nullToAbsent
          ? const Value.absent()
          : Value(currencyCode),
      currencyAmount: currencyAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(currencyAmount),
      baseCurrency: baseCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(baseCurrency),
      extra: extra == null && nullToAbsent
          ? const Value.absent()
          : Value(extra),
      creatorId: creatorId == null && nullToAbsent
          ? const Value.absent()
          : Value(creatorId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Bill.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bill(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      amount: serializer.fromJson<int>(json['amount']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      incomeAccountId: serializer.fromJson<String?>(json['incomeAccountId']),
      time: serializer.fromJson<int>(json['time']),
      comment: serializer.fromJson<String?>(json['comment']),
      locationLat: serializer.fromJson<double?>(json['locationLat']),
      locationLng: serializer.fromJson<double?>(json['locationLng']),
      images: serializer.fromJson<String?>(json['images']),
      currencyCode: serializer.fromJson<String?>(json['currencyCode']),
      currencyAmount: serializer.fromJson<int?>(json['currencyAmount']),
      baseCurrency: serializer.fromJson<String?>(json['baseCurrency']),
      extra: serializer.fromJson<String?>(json['extra']),
      creatorId: serializer.fromJson<String?>(json['creatorId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'categoryId': serializer.toJson<String>(categoryId),
      'amount': serializer.toJson<int>(amount),
      'accountId': serializer.toJson<String?>(accountId),
      'incomeAccountId': serializer.toJson<String?>(incomeAccountId),
      'time': serializer.toJson<int>(time),
      'comment': serializer.toJson<String?>(comment),
      'locationLat': serializer.toJson<double?>(locationLat),
      'locationLng': serializer.toJson<double?>(locationLng),
      'images': serializer.toJson<String?>(images),
      'currencyCode': serializer.toJson<String?>(currencyCode),
      'currencyAmount': serializer.toJson<int?>(currencyAmount),
      'baseCurrency': serializer.toJson<String?>(baseCurrency),
      'extra': serializer.toJson<String?>(extra),
      'creatorId': serializer.toJson<String?>(creatorId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Bill copyWith({
    String? id,
    String? type,
    String? categoryId,
    int? amount,
    Value<String?> accountId = const Value.absent(),
    Value<String?> incomeAccountId = const Value.absent(),
    int? time,
    Value<String?> comment = const Value.absent(),
    Value<double?> locationLat = const Value.absent(),
    Value<double?> locationLng = const Value.absent(),
    Value<String?> images = const Value.absent(),
    Value<String?> currencyCode = const Value.absent(),
    Value<int?> currencyAmount = const Value.absent(),
    Value<String?> baseCurrency = const Value.absent(),
    Value<String?> extra = const Value.absent(),
    Value<String?> creatorId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Bill(
    id: id ?? this.id,
    type: type ?? this.type,
    categoryId: categoryId ?? this.categoryId,
    amount: amount ?? this.amount,
    accountId: accountId.present ? accountId.value : this.accountId,
    incomeAccountId: incomeAccountId.present
        ? incomeAccountId.value
        : this.incomeAccountId,
    time: time ?? this.time,
    comment: comment.present ? comment.value : this.comment,
    locationLat: locationLat.present ? locationLat.value : this.locationLat,
    locationLng: locationLng.present ? locationLng.value : this.locationLng,
    images: images.present ? images.value : this.images,
    currencyCode: currencyCode.present ? currencyCode.value : this.currencyCode,
    currencyAmount: currencyAmount.present
        ? currencyAmount.value
        : this.currencyAmount,
    baseCurrency: baseCurrency.present ? baseCurrency.value : this.baseCurrency,
    extra: extra.present ? extra.value : this.extra,
    creatorId: creatorId.present ? creatorId.value : this.creatorId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Bill copyWithCompanion(BillsCompanion data) {
    return Bill(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amount: data.amount.present ? data.amount.value : this.amount,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      incomeAccountId: data.incomeAccountId.present
          ? data.incomeAccountId.value
          : this.incomeAccountId,
      time: data.time.present ? data.time.value : this.time,
      comment: data.comment.present ? data.comment.value : this.comment,
      locationLat: data.locationLat.present
          ? data.locationLat.value
          : this.locationLat,
      locationLng: data.locationLng.present
          ? data.locationLng.value
          : this.locationLng,
      images: data.images.present ? data.images.value : this.images,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      currencyAmount: data.currencyAmount.present
          ? data.currencyAmount.value
          : this.currencyAmount,
      baseCurrency: data.baseCurrency.present
          ? data.baseCurrency.value
          : this.baseCurrency,
      extra: data.extra.present ? data.extra.value : this.extra,
      creatorId: data.creatorId.present ? data.creatorId.value : this.creatorId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bill(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('incomeAccountId: $incomeAccountId, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('locationLat: $locationLat, ')
          ..write('locationLng: $locationLng, ')
          ..write('images: $images, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyAmount: $currencyAmount, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('extra: $extra, ')
          ..write('creatorId: $creatorId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    categoryId,
    amount,
    accountId,
    incomeAccountId,
    time,
    comment,
    locationLat,
    locationLng,
    images,
    currencyCode,
    currencyAmount,
    baseCurrency,
    extra,
    creatorId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bill &&
          other.id == this.id &&
          other.type == this.type &&
          other.categoryId == this.categoryId &&
          other.amount == this.amount &&
          other.accountId == this.accountId &&
          other.incomeAccountId == this.incomeAccountId &&
          other.time == this.time &&
          other.comment == this.comment &&
          other.locationLat == this.locationLat &&
          other.locationLng == this.locationLng &&
          other.images == this.images &&
          other.currencyCode == this.currencyCode &&
          other.currencyAmount == this.currencyAmount &&
          other.baseCurrency == this.baseCurrency &&
          other.extra == this.extra &&
          other.creatorId == this.creatorId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BillsCompanion extends UpdateCompanion<Bill> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> categoryId;
  final Value<int> amount;
  final Value<String?> accountId;
  final Value<String?> incomeAccountId;
  final Value<int> time;
  final Value<String?> comment;
  final Value<double?> locationLat;
  final Value<double?> locationLng;
  final Value<String?> images;
  final Value<String?> currencyCode;
  final Value<int?> currencyAmount;
  final Value<String?> baseCurrency;
  final Value<String?> extra;
  final Value<String?> creatorId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BillsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amount = const Value.absent(),
    this.accountId = const Value.absent(),
    this.incomeAccountId = const Value.absent(),
    this.time = const Value.absent(),
    this.comment = const Value.absent(),
    this.locationLat = const Value.absent(),
    this.locationLng = const Value.absent(),
    this.images = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyAmount = const Value.absent(),
    this.baseCurrency = const Value.absent(),
    this.extra = const Value.absent(),
    this.creatorId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillsCompanion.insert({
    required String id,
    required String type,
    required String categoryId,
    required int amount,
    this.accountId = const Value.absent(),
    this.incomeAccountId = const Value.absent(),
    required int time,
    this.comment = const Value.absent(),
    this.locationLat = const Value.absent(),
    this.locationLng = const Value.absent(),
    this.images = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.currencyAmount = const Value.absent(),
    this.baseCurrency = const Value.absent(),
    this.extra = const Value.absent(),
    this.creatorId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       categoryId = Value(categoryId),
       amount = Value(amount),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Bill> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? categoryId,
    Expression<int>? amount,
    Expression<String>? accountId,
    Expression<String>? incomeAccountId,
    Expression<int>? time,
    Expression<String>? comment,
    Expression<double>? locationLat,
    Expression<double>? locationLng,
    Expression<String>? images,
    Expression<String>? currencyCode,
    Expression<int>? currencyAmount,
    Expression<String>? baseCurrency,
    Expression<String>? extra,
    Expression<String>? creatorId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (categoryId != null) 'category_id': categoryId,
      if (amount != null) 'amount': amount,
      if (accountId != null) 'account_id': accountId,
      if (incomeAccountId != null) 'income_account_id': incomeAccountId,
      if (time != null) 'time': time,
      if (comment != null) 'comment': comment,
      if (locationLat != null) 'location_lat': locationLat,
      if (locationLng != null) 'location_lng': locationLng,
      if (images != null) 'images': images,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (currencyAmount != null) 'currency_amount': currencyAmount,
      if (baseCurrency != null) 'base_currency': baseCurrency,
      if (extra != null) 'extra': extra,
      if (creatorId != null) 'creator_id': creatorId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillsCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? categoryId,
    Value<int>? amount,
    Value<String?>? accountId,
    Value<String?>? incomeAccountId,
    Value<int>? time,
    Value<String?>? comment,
    Value<double?>? locationLat,
    Value<double?>? locationLng,
    Value<String?>? images,
    Value<String?>? currencyCode,
    Value<int?>? currencyAmount,
    Value<String?>? baseCurrency,
    Value<String?>? extra,
    Value<String?>? creatorId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BillsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      incomeAccountId: incomeAccountId ?? this.incomeAccountId,
      time: time ?? this.time,
      comment: comment ?? this.comment,
      locationLat: locationLat ?? this.locationLat,
      locationLng: locationLng ?? this.locationLng,
      images: images ?? this.images,
      currencyCode: currencyCode ?? this.currencyCode,
      currencyAmount: currencyAmount ?? this.currencyAmount,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      extra: extra ?? this.extra,
      creatorId: creatorId ?? this.creatorId,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (incomeAccountId.present) {
      map['income_account_id'] = Variable<String>(incomeAccountId.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (locationLat.present) {
      map['location_lat'] = Variable<double>(locationLat.value);
    }
    if (locationLng.present) {
      map['location_lng'] = Variable<double>(locationLng.value);
    }
    if (images.present) {
      map['images'] = Variable<String>(images.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (currencyAmount.present) {
      map['currency_amount'] = Variable<int>(currencyAmount.value);
    }
    if (baseCurrency.present) {
      map['base_currency'] = Variable<String>(baseCurrency.value);
    }
    if (extra.present) {
      map['extra'] = Variable<String>(extra.value);
    }
    if (creatorId.present) {
      map['creator_id'] = Variable<String>(creatorId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('incomeAccountId: $incomeAccountId, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('locationLat: $locationLat, ')
          ..write('locationLng: $locationLng, ')
          ..write('images: $images, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('currencyAmount: $currencyAmount, ')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('extra: $extra, ')
          ..write('creatorId: $creatorId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillTagsTable extends BillTags with TableInfo<$BillTagsTable, BillTag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [billId, tagId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillTag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {billId, tagId};
  @override
  BillTag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillTag(
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $BillTagsTable createAlias(String alias) {
    return $BillTagsTable(attachedDatabase, alias);
  }
}

class BillTag extends DataClass implements Insertable<BillTag> {
  final String billId;
  final String tagId;
  const BillTag({required this.billId, required this.tagId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['bill_id'] = Variable<String>(billId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  BillTagsCompanion toCompanion(bool nullToAbsent) {
    return BillTagsCompanion(billId: Value(billId), tagId: Value(tagId));
  }

  factory BillTag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillTag(
      billId: serializer.fromJson<String>(json['billId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'billId': serializer.toJson<String>(billId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  BillTag copyWith({String? billId, String? tagId}) =>
      BillTag(billId: billId ?? this.billId, tagId: tagId ?? this.tagId);
  BillTag copyWithCompanion(BillTagsCompanion data) {
    return BillTag(
      billId: data.billId.present ? data.billId.value : this.billId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillTag(')
          ..write('billId: $billId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(billId, tagId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillTag &&
          other.billId == this.billId &&
          other.tagId == this.tagId);
}

class BillTagsCompanion extends UpdateCompanion<BillTag> {
  final Value<String> billId;
  final Value<String> tagId;
  final Value<int> rowid;
  const BillTagsCompanion({
    this.billId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillTagsCompanion.insert({
    required String billId,
    required String tagId,
    this.rowid = const Value.absent(),
  }) : billId = Value(billId),
       tagId = Value(tagId);
  static Insertable<BillTag> custom({
    Expression<String>? billId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (billId != null) 'bill_id': billId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillTagsCompanion copyWith({
    Value<String>? billId,
    Value<String>? tagId,
    Value<int>? rowid,
  }) {
    return BillTagsCompanion(
      billId: billId ?? this.billId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillTagsCompanion(')
          ..write('billId: $billId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillLocationsTable extends BillLocations
    with TableInfo<$BillLocationsTable, BillLocation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillLocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lngMeta = const VerificationMeta('lng');
  @override
  late final GeneratedColumn<double> lng = GeneratedColumn<double>(
    'lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coordSystemMeta = const VerificationMeta(
    'coordSystem',
  );
  @override
  late final GeneratedColumn<String> coordSystem = GeneratedColumn<String>(
    'coord_system',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('wgs84'),
  );
  static const VerificationMeta _accuracyMeta = const VerificationMeta(
    'accuracy',
  );
  @override
  late final GeneratedColumn<double> accuracy = GeneratedColumn<double>(
    'accuracy',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _provinceMeta = const VerificationMeta(
    'province',
  );
  @override
  late final GeneratedColumn<String> province = GeneratedColumn<String>(
    'province',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _districtMeta = const VerificationMeta(
    'district',
  );
  @override
  late final GeneratedColumn<String> district = GeneratedColumn<String>(
    'district',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adcodeMeta = const VerificationMeta('adcode');
  @override
  late final GeneratedColumn<String> adcode = GeneratedColumn<String>(
    'adcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _poiIdMeta = const VerificationMeta('poiId');
  @override
  late final GeneratedColumn<String> poiId = GeneratedColumn<String>(
    'poi_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    billId,
    lat,
    lng,
    coordSystem,
    accuracy,
    name,
    address,
    province,
    city,
    district,
    adcode,
    poiId,
    source,
    capturedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillLocation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lng')) {
      context.handle(
        _lngMeta,
        lng.isAcceptableOrUnknown(data['lng']!, _lngMeta),
      );
    }
    if (data.containsKey('coord_system')) {
      context.handle(
        _coordSystemMeta,
        coordSystem.isAcceptableOrUnknown(
          data['coord_system']!,
          _coordSystemMeta,
        ),
      );
    }
    if (data.containsKey('accuracy')) {
      context.handle(
        _accuracyMeta,
        accuracy.isAcceptableOrUnknown(data['accuracy']!, _accuracyMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('province')) {
      context.handle(
        _provinceMeta,
        province.isAcceptableOrUnknown(data['province']!, _provinceMeta),
      );
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    }
    if (data.containsKey('district')) {
      context.handle(
        _districtMeta,
        district.isAcceptableOrUnknown(data['district']!, _districtMeta),
      );
    }
    if (data.containsKey('adcode')) {
      context.handle(
        _adcodeMeta,
        adcode.isAcceptableOrUnknown(data['adcode']!, _adcodeMeta),
      );
    }
    if (data.containsKey('poi_id')) {
      context.handle(
        _poiIdMeta,
        poiId.isAcceptableOrUnknown(data['poi_id']!, _poiIdMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {billId};
  @override
  BillLocation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillLocation(
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lng'],
      ),
      coordSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coord_system'],
      )!,
      accuracy: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      province: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}province'],
      ),
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      ),
      district: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}district'],
      ),
      adcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adcode'],
      ),
      poiId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poi_id'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
      )!,
    );
  }

  @override
  $BillLocationsTable createAlias(String alias) {
    return $BillLocationsTable(attachedDatabase, alias);
  }
}

class BillLocation extends DataClass implements Insertable<BillLocation> {
  final String billId;
  final double? lat;
  final double? lng;

  /// 坐标系：wgs84（GPS / IP 原始）或 gcj02（国内地图底图）。
  final String coordSystem;

  /// 定位精度（米）；IP 级定位为空。
  final double? accuracy;

  /// 用户可见地点名（如「深圳」「公司楼下」）。
  final String? name;

  /// 详细地址（逆地理服务接入后才会有值）。
  final String? address;
  final String? province;
  final String? city;
  final String? district;

  /// 行政区划码（未来地图边界匹配用）。
  final String? adcode;

  /// 地图 POI id（未来接入地图选点时写入）。
  final String? poiId;

  /// 来源：ip / gps / manual / import。
  final String source;

  /// 采集时间（位置具有时效性）。
  final int capturedAt;
  const BillLocation({
    required this.billId,
    this.lat,
    this.lng,
    required this.coordSystem,
    this.accuracy,
    this.name,
    this.address,
    this.province,
    this.city,
    this.district,
    this.adcode,
    this.poiId,
    required this.source,
    required this.capturedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['bill_id'] = Variable<String>(billId);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lng != null) {
      map['lng'] = Variable<double>(lng);
    }
    map['coord_system'] = Variable<String>(coordSystem);
    if (!nullToAbsent || accuracy != null) {
      map['accuracy'] = Variable<double>(accuracy);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || province != null) {
      map['province'] = Variable<String>(province);
    }
    if (!nullToAbsent || city != null) {
      map['city'] = Variable<String>(city);
    }
    if (!nullToAbsent || district != null) {
      map['district'] = Variable<String>(district);
    }
    if (!nullToAbsent || adcode != null) {
      map['adcode'] = Variable<String>(adcode);
    }
    if (!nullToAbsent || poiId != null) {
      map['poi_id'] = Variable<String>(poiId);
    }
    map['source'] = Variable<String>(source);
    map['captured_at'] = Variable<int>(capturedAt);
    return map;
  }

  BillLocationsCompanion toCompanion(bool nullToAbsent) {
    return BillLocationsCompanion(
      billId: Value(billId),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lng: lng == null && nullToAbsent ? const Value.absent() : Value(lng),
      coordSystem: Value(coordSystem),
      accuracy: accuracy == null && nullToAbsent
          ? const Value.absent()
          : Value(accuracy),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      province: province == null && nullToAbsent
          ? const Value.absent()
          : Value(province),
      city: city == null && nullToAbsent ? const Value.absent() : Value(city),
      district: district == null && nullToAbsent
          ? const Value.absent()
          : Value(district),
      adcode: adcode == null && nullToAbsent
          ? const Value.absent()
          : Value(adcode),
      poiId: poiId == null && nullToAbsent
          ? const Value.absent()
          : Value(poiId),
      source: Value(source),
      capturedAt: Value(capturedAt),
    );
  }

  factory BillLocation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillLocation(
      billId: serializer.fromJson<String>(json['billId']),
      lat: serializer.fromJson<double?>(json['lat']),
      lng: serializer.fromJson<double?>(json['lng']),
      coordSystem: serializer.fromJson<String>(json['coordSystem']),
      accuracy: serializer.fromJson<double?>(json['accuracy']),
      name: serializer.fromJson<String?>(json['name']),
      address: serializer.fromJson<String?>(json['address']),
      province: serializer.fromJson<String?>(json['province']),
      city: serializer.fromJson<String?>(json['city']),
      district: serializer.fromJson<String?>(json['district']),
      adcode: serializer.fromJson<String?>(json['adcode']),
      poiId: serializer.fromJson<String?>(json['poiId']),
      source: serializer.fromJson<String>(json['source']),
      capturedAt: serializer.fromJson<int>(json['capturedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'billId': serializer.toJson<String>(billId),
      'lat': serializer.toJson<double?>(lat),
      'lng': serializer.toJson<double?>(lng),
      'coordSystem': serializer.toJson<String>(coordSystem),
      'accuracy': serializer.toJson<double?>(accuracy),
      'name': serializer.toJson<String?>(name),
      'address': serializer.toJson<String?>(address),
      'province': serializer.toJson<String?>(province),
      'city': serializer.toJson<String?>(city),
      'district': serializer.toJson<String?>(district),
      'adcode': serializer.toJson<String?>(adcode),
      'poiId': serializer.toJson<String?>(poiId),
      'source': serializer.toJson<String>(source),
      'capturedAt': serializer.toJson<int>(capturedAt),
    };
  }

  BillLocation copyWith({
    String? billId,
    Value<double?> lat = const Value.absent(),
    Value<double?> lng = const Value.absent(),
    String? coordSystem,
    Value<double?> accuracy = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<String?> province = const Value.absent(),
    Value<String?> city = const Value.absent(),
    Value<String?> district = const Value.absent(),
    Value<String?> adcode = const Value.absent(),
    Value<String?> poiId = const Value.absent(),
    String? source,
    int? capturedAt,
  }) => BillLocation(
    billId: billId ?? this.billId,
    lat: lat.present ? lat.value : this.lat,
    lng: lng.present ? lng.value : this.lng,
    coordSystem: coordSystem ?? this.coordSystem,
    accuracy: accuracy.present ? accuracy.value : this.accuracy,
    name: name.present ? name.value : this.name,
    address: address.present ? address.value : this.address,
    province: province.present ? province.value : this.province,
    city: city.present ? city.value : this.city,
    district: district.present ? district.value : this.district,
    adcode: adcode.present ? adcode.value : this.adcode,
    poiId: poiId.present ? poiId.value : this.poiId,
    source: source ?? this.source,
    capturedAt: capturedAt ?? this.capturedAt,
  );
  BillLocation copyWithCompanion(BillLocationsCompanion data) {
    return BillLocation(
      billId: data.billId.present ? data.billId.value : this.billId,
      lat: data.lat.present ? data.lat.value : this.lat,
      lng: data.lng.present ? data.lng.value : this.lng,
      coordSystem: data.coordSystem.present
          ? data.coordSystem.value
          : this.coordSystem,
      accuracy: data.accuracy.present ? data.accuracy.value : this.accuracy,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      province: data.province.present ? data.province.value : this.province,
      city: data.city.present ? data.city.value : this.city,
      district: data.district.present ? data.district.value : this.district,
      adcode: data.adcode.present ? data.adcode.value : this.adcode,
      poiId: data.poiId.present ? data.poiId.value : this.poiId,
      source: data.source.present ? data.source.value : this.source,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillLocation(')
          ..write('billId: $billId, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('coordSystem: $coordSystem, ')
          ..write('accuracy: $accuracy, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('province: $province, ')
          ..write('city: $city, ')
          ..write('district: $district, ')
          ..write('adcode: $adcode, ')
          ..write('poiId: $poiId, ')
          ..write('source: $source, ')
          ..write('capturedAt: $capturedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    billId,
    lat,
    lng,
    coordSystem,
    accuracy,
    name,
    address,
    province,
    city,
    district,
    adcode,
    poiId,
    source,
    capturedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillLocation &&
          other.billId == this.billId &&
          other.lat == this.lat &&
          other.lng == this.lng &&
          other.coordSystem == this.coordSystem &&
          other.accuracy == this.accuracy &&
          other.name == this.name &&
          other.address == this.address &&
          other.province == this.province &&
          other.city == this.city &&
          other.district == this.district &&
          other.adcode == this.adcode &&
          other.poiId == this.poiId &&
          other.source == this.source &&
          other.capturedAt == this.capturedAt);
}

class BillLocationsCompanion extends UpdateCompanion<BillLocation> {
  final Value<String> billId;
  final Value<double?> lat;
  final Value<double?> lng;
  final Value<String> coordSystem;
  final Value<double?> accuracy;
  final Value<String?> name;
  final Value<String?> address;
  final Value<String?> province;
  final Value<String?> city;
  final Value<String?> district;
  final Value<String?> adcode;
  final Value<String?> poiId;
  final Value<String> source;
  final Value<int> capturedAt;
  final Value<int> rowid;
  const BillLocationsCompanion({
    this.billId = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.coordSystem = const Value.absent(),
    this.accuracy = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.province = const Value.absent(),
    this.city = const Value.absent(),
    this.district = const Value.absent(),
    this.adcode = const Value.absent(),
    this.poiId = const Value.absent(),
    this.source = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillLocationsCompanion.insert({
    required String billId,
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.coordSystem = const Value.absent(),
    this.accuracy = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.province = const Value.absent(),
    this.city = const Value.absent(),
    this.district = const Value.absent(),
    this.adcode = const Value.absent(),
    this.poiId = const Value.absent(),
    this.source = const Value.absent(),
    required int capturedAt,
    this.rowid = const Value.absent(),
  }) : billId = Value(billId),
       capturedAt = Value(capturedAt);
  static Insertable<BillLocation> custom({
    Expression<String>? billId,
    Expression<double>? lat,
    Expression<double>? lng,
    Expression<String>? coordSystem,
    Expression<double>? accuracy,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? province,
    Expression<String>? city,
    Expression<String>? district,
    Expression<String>? adcode,
    Expression<String>? poiId,
    Expression<String>? source,
    Expression<int>? capturedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (billId != null) 'bill_id': billId,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (coordSystem != null) 'coord_system': coordSystem,
      if (accuracy != null) 'accuracy': accuracy,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (province != null) 'province': province,
      if (city != null) 'city': city,
      if (district != null) 'district': district,
      if (adcode != null) 'adcode': adcode,
      if (poiId != null) 'poi_id': poiId,
      if (source != null) 'source': source,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillLocationsCompanion copyWith({
    Value<String>? billId,
    Value<double?>? lat,
    Value<double?>? lng,
    Value<String>? coordSystem,
    Value<double?>? accuracy,
    Value<String?>? name,
    Value<String?>? address,
    Value<String?>? province,
    Value<String?>? city,
    Value<String?>? district,
    Value<String?>? adcode,
    Value<String?>? poiId,
    Value<String>? source,
    Value<int>? capturedAt,
    Value<int>? rowid,
  }) {
    return BillLocationsCompanion(
      billId: billId ?? this.billId,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      coordSystem: coordSystem ?? this.coordSystem,
      accuracy: accuracy ?? this.accuracy,
      name: name ?? this.name,
      address: address ?? this.address,
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      adcode: adcode ?? this.adcode,
      poiId: poiId ?? this.poiId,
      source: source ?? this.source,
      capturedAt: capturedAt ?? this.capturedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lng.present) {
      map['lng'] = Variable<double>(lng.value);
    }
    if (coordSystem.present) {
      map['coord_system'] = Variable<String>(coordSystem.value);
    }
    if (accuracy.present) {
      map['accuracy'] = Variable<double>(accuracy.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (province.present) {
      map['province'] = Variable<String>(province.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (district.present) {
      map['district'] = Variable<String>(district.value);
    }
    if (adcode.present) {
      map['adcode'] = Variable<String>(adcode.value);
    }
    if (poiId.present) {
      map['poi_id'] = Variable<String>(poiId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillLocationsCompanion(')
          ..write('billId: $billId, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('coordSystem: $coordSystem, ')
          ..write('accuracy: $accuracy, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('province: $province, ')
          ..write('city: $city, ')
          ..write('district: $district, ')
          ..write('adcode: $adcode, ')
          ..write('poiId: $poiId, ')
          ..write('source: $source, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillListsTable extends BillLists
    with TableInfo<$BillListsTable, BillList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillListsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    color,
    note,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillList> instance, {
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
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BillList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillList(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BillListsTable createAlias(String alias) {
    return $BillListsTable(attachedDatabase, alias);
  }
}

class BillList extends DataClass implements Insertable<BillList> {
  final String id;
  final String name;
  final String? icon;
  final String? color;
  final String? note;
  final int createdAt;
  final int updatedAt;
  const BillList({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BillListsCompanion toCompanion(bool nullToAbsent) {
    return BillListsCompanion(
      id: Value(id),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BillList.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillList(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      color: serializer.fromJson<String?>(json['color']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'color': serializer.toJson<String?>(color),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BillList copyWith({
    String? id,
    String? name,
    Value<String?> icon = const Value.absent(),
    Value<String?> color = const Value.absent(),
    Value<String?> note = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => BillList(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    color: color.present ? color.value : this.color,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BillList copyWithCompanion(BillListsCompanion data) {
    return BillList(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillList(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, icon, color, note, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillList &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BillListsCompanion extends UpdateCompanion<BillList> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> icon;
  final Value<String?> color;
  final Value<String?> note;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BillListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillListsCompanion.insert({
    required String id,
    required String name,
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.note = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BillList> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? color,
    Expression<String>? note,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillListsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? icon,
    Value<String?>? color,
    Value<String?>? note,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BillListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      note: note ?? this.note,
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
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillListItemsTable extends BillListItems
    with TableInfo<$BillListItemsTable, BillListItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillListItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  @override
  late final GeneratedColumn<String> sectionId = GeneratedColumn<String>(
    'section_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [listId, billId, addedAt, sectionId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_list_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillListItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {listId, billId};
  @override
  BillListItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillListItem(
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}added_at'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}section_id'],
      ),
    );
  }

  @override
  $BillListItemsTable createAlias(String alias) {
    return $BillListItemsTable(attachedDatabase, alias);
  }
}

class BillListItem extends DataClass implements Insertable<BillListItem> {
  final String listId;
  final String billId;
  final int addedAt;

  /// 清单内分类 id；null = 未分类。
  final String? sectionId;
  const BillListItem({
    required this.listId,
    required this.billId,
    required this.addedAt,
    this.sectionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['list_id'] = Variable<String>(listId);
    map['bill_id'] = Variable<String>(billId);
    map['added_at'] = Variable<int>(addedAt);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<String>(sectionId);
    }
    return map;
  }

  BillListItemsCompanion toCompanion(bool nullToAbsent) {
    return BillListItemsCompanion(
      listId: Value(listId),
      billId: Value(billId),
      addedAt: Value(addedAt),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
    );
  }

  factory BillListItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillListItem(
      listId: serializer.fromJson<String>(json['listId']),
      billId: serializer.fromJson<String>(json['billId']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
      sectionId: serializer.fromJson<String?>(json['sectionId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'listId': serializer.toJson<String>(listId),
      'billId': serializer.toJson<String>(billId),
      'addedAt': serializer.toJson<int>(addedAt),
      'sectionId': serializer.toJson<String?>(sectionId),
    };
  }

  BillListItem copyWith({
    String? listId,
    String? billId,
    int? addedAt,
    Value<String?> sectionId = const Value.absent(),
  }) => BillListItem(
    listId: listId ?? this.listId,
    billId: billId ?? this.billId,
    addedAt: addedAt ?? this.addedAt,
    sectionId: sectionId.present ? sectionId.value : this.sectionId,
  );
  BillListItem copyWithCompanion(BillListItemsCompanion data) {
    return BillListItem(
      listId: data.listId.present ? data.listId.value : this.listId,
      billId: data.billId.present ? data.billId.value : this.billId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillListItem(')
          ..write('listId: $listId, ')
          ..write('billId: $billId, ')
          ..write('addedAt: $addedAt, ')
          ..write('sectionId: $sectionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(listId, billId, addedAt, sectionId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillListItem &&
          other.listId == this.listId &&
          other.billId == this.billId &&
          other.addedAt == this.addedAt &&
          other.sectionId == this.sectionId);
}

class BillListItemsCompanion extends UpdateCompanion<BillListItem> {
  final Value<String> listId;
  final Value<String> billId;
  final Value<int> addedAt;
  final Value<String?> sectionId;
  final Value<int> rowid;
  const BillListItemsCompanion({
    this.listId = const Value.absent(),
    this.billId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillListItemsCompanion.insert({
    required String listId,
    required String billId,
    required int addedAt,
    this.sectionId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : listId = Value(listId),
       billId = Value(billId),
       addedAt = Value(addedAt);
  static Insertable<BillListItem> custom({
    Expression<String>? listId,
    Expression<String>? billId,
    Expression<int>? addedAt,
    Expression<String>? sectionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (listId != null) 'list_id': listId,
      if (billId != null) 'bill_id': billId,
      if (addedAt != null) 'added_at': addedAt,
      if (sectionId != null) 'section_id': sectionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillListItemsCompanion copyWith({
    Value<String>? listId,
    Value<String>? billId,
    Value<int>? addedAt,
    Value<String?>? sectionId,
    Value<int>? rowid,
  }) {
    return BillListItemsCompanion(
      listId: listId ?? this.listId,
      billId: billId ?? this.billId,
      addedAt: addedAt ?? this.addedAt,
      sectionId: sectionId ?? this.sectionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<String>(sectionId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BillListItemsCompanion(')
          ..write('listId: $listId, ')
          ..write('billId: $billId, ')
          ..write('addedAt: $addedAt, ')
          ..write('sectionId: $sectionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BillListSectionsTable extends BillListSections
    with TableInfo<$BillListSectionsTable, BillListSection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BillListSectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
    'list_id',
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
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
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
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, listId, name, sort, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bill_list_sections';
  @override
  VerificationContext validateIntegrity(
    Insertable<BillListSection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sort')) {
      context.handle(
        _sortMeta,
        sort.isAcceptableOrUnknown(data['sort']!, _sortMeta),
      );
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
  BillListSection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BillListSection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BillListSectionsTable createAlias(String alias) {
    return $BillListSectionsTable(attachedDatabase, alias);
  }
}

class BillListSection extends DataClass implements Insertable<BillListSection> {
  final String id;
  final String listId;
  final String name;
  final int sort;
  final int createdAt;
  const BillListSection({
    required this.id,
    required this.listId,
    required this.name,
    required this.sort,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['list_id'] = Variable<String>(listId);
    map['name'] = Variable<String>(name);
    map['sort'] = Variable<int>(sort);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  BillListSectionsCompanion toCompanion(bool nullToAbsent) {
    return BillListSectionsCompanion(
      id: Value(id),
      listId: Value(listId),
      name: Value(name),
      sort: Value(sort),
      createdAt: Value(createdAt),
    );
  }

  factory BillListSection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BillListSection(
      id: serializer.fromJson<String>(json['id']),
      listId: serializer.fromJson<String>(json['listId']),
      name: serializer.fromJson<String>(json['name']),
      sort: serializer.fromJson<int>(json['sort']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'listId': serializer.toJson<String>(listId),
      'name': serializer.toJson<String>(name),
      'sort': serializer.toJson<int>(sort),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BillListSection copyWith({
    String? id,
    String? listId,
    String? name,
    int? sort,
    int? createdAt,
  }) => BillListSection(
    id: id ?? this.id,
    listId: listId ?? this.listId,
    name: name ?? this.name,
    sort: sort ?? this.sort,
    createdAt: createdAt ?? this.createdAt,
  );
  BillListSection copyWithCompanion(BillListSectionsCompanion data) {
    return BillListSection(
      id: data.id.present ? data.id.value : this.id,
      listId: data.listId.present ? data.listId.value : this.listId,
      name: data.name.present ? data.name.value : this.name,
      sort: data.sort.present ? data.sort.value : this.sort,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BillListSection(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('name: $name, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, listId, name, sort, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BillListSection &&
          other.id == this.id &&
          other.listId == this.listId &&
          other.name == this.name &&
          other.sort == this.sort &&
          other.createdAt == this.createdAt);
}

class BillListSectionsCompanion extends UpdateCompanion<BillListSection> {
  final Value<String> id;
  final Value<String> listId;
  final Value<String> name;
  final Value<int> sort;
  final Value<int> createdAt;
  final Value<int> rowid;
  const BillListSectionsCompanion({
    this.id = const Value.absent(),
    this.listId = const Value.absent(),
    this.name = const Value.absent(),
    this.sort = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BillListSectionsCompanion.insert({
    required String id,
    required String listId,
    required String name,
    this.sort = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       listId = Value(listId),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<BillListSection> custom({
    Expression<String>? id,
    Expression<String>? listId,
    Expression<String>? name,
    Expression<int>? sort,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (listId != null) 'list_id': listId,
      if (name != null) 'name': name,
      if (sort != null) 'sort': sort,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BillListSectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? listId,
    Value<String>? name,
    Value<int>? sort,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return BillListSectionsCompanion(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      name: name ?? this.name,
      sort: sort ?? this.sort,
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
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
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
    return (StringBuffer('BillListSectionsCompanion(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('name: $name, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BalanceSnapshotsTable extends BalanceSnapshots
    with TableInfo<$BalanceSnapshotsTable, BalanceSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BalanceSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _balanceMeta = const VerificationMeta(
    'balance',
  );
  @override
  late final GeneratedColumn<int> balance = GeneratedColumn<int>(
    'balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<int> timestamp = GeneratedColumn<int>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isValidMeta = const VerificationMeta(
    'isValid',
  );
  @override
  late final GeneratedColumn<bool> isValid = GeneratedColumn<bool>(
    'is_valid',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_valid" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<int> type = GeneratedColumn<int>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yimuAssetHistoryIdMeta =
      const VerificationMeta('yimuAssetHistoryId');
  @override
  late final GeneratedColumn<int> yimuAssetHistoryId = GeneratedColumn<int>(
    'yimu_asset_history_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    balance,
    timestamp,
    note,
    isValid,
    billId,
    type,
    yimuAssetHistoryId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'balance_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<BalanceSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('balance')) {
      context.handle(
        _balanceMeta,
        balance.isAcceptableOrUnknown(data['balance']!, _balanceMeta),
      );
    } else if (isInserting) {
      context.missing(_balanceMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('is_valid')) {
      context.handle(
        _isValidMeta,
        isValid.isAcceptableOrUnknown(data['is_valid']!, _isValidMeta),
      );
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('yimu_asset_history_id')) {
      context.handle(
        _yimuAssetHistoryIdMeta,
        yimuAssetHistoryId.isAcceptableOrUnknown(
          data['yimu_asset_history_id']!,
          _yimuAssetHistoryIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BalanceSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BalanceSnapshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      balance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timestamp'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      isValid: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_valid'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}type'],
      )!,
      yimuAssetHistoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_asset_history_id'],
      ),
    );
  }

  @override
  $BalanceSnapshotsTable createAlias(String alias) {
    return $BalanceSnapshotsTable(attachedDatabase, alias);
  }
}

class BalanceSnapshot extends DataClass implements Insertable<BalanceSnapshot> {
  final String id;
  final String accountId;
  final int balance;
  final int timestamp;
  final String? note;
  final bool isValid;
  final String? billId;
  final int type;
  final int? yimuAssetHistoryId;
  const BalanceSnapshot({
    required this.id,
    required this.accountId,
    required this.balance,
    required this.timestamp,
    this.note,
    required this.isValid,
    this.billId,
    required this.type,
    this.yimuAssetHistoryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['balance'] = Variable<int>(balance);
    map['timestamp'] = Variable<int>(timestamp);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['is_valid'] = Variable<bool>(isValid);
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<String>(billId);
    }
    map['type'] = Variable<int>(type);
    if (!nullToAbsent || yimuAssetHistoryId != null) {
      map['yimu_asset_history_id'] = Variable<int>(yimuAssetHistoryId);
    }
    return map;
  }

  BalanceSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return BalanceSnapshotsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      balance: Value(balance),
      timestamp: Value(timestamp),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      isValid: Value(isValid),
      billId: billId == null && nullToAbsent
          ? const Value.absent()
          : Value(billId),
      type: Value(type),
      yimuAssetHistoryId: yimuAssetHistoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuAssetHistoryId),
    );
  }

  factory BalanceSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BalanceSnapshot(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      balance: serializer.fromJson<int>(json['balance']),
      timestamp: serializer.fromJson<int>(json['timestamp']),
      note: serializer.fromJson<String?>(json['note']),
      isValid: serializer.fromJson<bool>(json['isValid']),
      billId: serializer.fromJson<String?>(json['billId']),
      type: serializer.fromJson<int>(json['type']),
      yimuAssetHistoryId: serializer.fromJson<int?>(json['yimuAssetHistoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'balance': serializer.toJson<int>(balance),
      'timestamp': serializer.toJson<int>(timestamp),
      'note': serializer.toJson<String?>(note),
      'isValid': serializer.toJson<bool>(isValid),
      'billId': serializer.toJson<String?>(billId),
      'type': serializer.toJson<int>(type),
      'yimuAssetHistoryId': serializer.toJson<int?>(yimuAssetHistoryId),
    };
  }

  BalanceSnapshot copyWith({
    String? id,
    String? accountId,
    int? balance,
    int? timestamp,
    Value<String?> note = const Value.absent(),
    bool? isValid,
    Value<String?> billId = const Value.absent(),
    int? type,
    Value<int?> yimuAssetHistoryId = const Value.absent(),
  }) => BalanceSnapshot(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    balance: balance ?? this.balance,
    timestamp: timestamp ?? this.timestamp,
    note: note.present ? note.value : this.note,
    isValid: isValid ?? this.isValid,
    billId: billId.present ? billId.value : this.billId,
    type: type ?? this.type,
    yimuAssetHistoryId: yimuAssetHistoryId.present
        ? yimuAssetHistoryId.value
        : this.yimuAssetHistoryId,
  );
  BalanceSnapshot copyWithCompanion(BalanceSnapshotsCompanion data) {
    return BalanceSnapshot(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      balance: data.balance.present ? data.balance.value : this.balance,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      note: data.note.present ? data.note.value : this.note,
      isValid: data.isValid.present ? data.isValid.value : this.isValid,
      billId: data.billId.present ? data.billId.value : this.billId,
      type: data.type.present ? data.type.value : this.type,
      yimuAssetHistoryId: data.yimuAssetHistoryId.present
          ? data.yimuAssetHistoryId.value
          : this.yimuAssetHistoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BalanceSnapshot(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('balance: $balance, ')
          ..write('timestamp: $timestamp, ')
          ..write('note: $note, ')
          ..write('isValid: $isValid, ')
          ..write('billId: $billId, ')
          ..write('type: $type, ')
          ..write('yimuAssetHistoryId: $yimuAssetHistoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    balance,
    timestamp,
    note,
    isValid,
    billId,
    type,
    yimuAssetHistoryId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BalanceSnapshot &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.balance == this.balance &&
          other.timestamp == this.timestamp &&
          other.note == this.note &&
          other.isValid == this.isValid &&
          other.billId == this.billId &&
          other.type == this.type &&
          other.yimuAssetHistoryId == this.yimuAssetHistoryId);
}

class BalanceSnapshotsCompanion extends UpdateCompanion<BalanceSnapshot> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<int> balance;
  final Value<int> timestamp;
  final Value<String?> note;
  final Value<bool> isValid;
  final Value<String?> billId;
  final Value<int> type;
  final Value<int?> yimuAssetHistoryId;
  final Value<int> rowid;
  const BalanceSnapshotsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.balance = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.note = const Value.absent(),
    this.isValid = const Value.absent(),
    this.billId = const Value.absent(),
    this.type = const Value.absent(),
    this.yimuAssetHistoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BalanceSnapshotsCompanion.insert({
    required String id,
    required String accountId,
    required int balance,
    required int timestamp,
    this.note = const Value.absent(),
    this.isValid = const Value.absent(),
    this.billId = const Value.absent(),
    required int type,
    this.yimuAssetHistoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       balance = Value(balance),
       timestamp = Value(timestamp),
       type = Value(type);
  static Insertable<BalanceSnapshot> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? balance,
    Expression<int>? timestamp,
    Expression<String>? note,
    Expression<bool>? isValid,
    Expression<String>? billId,
    Expression<int>? type,
    Expression<int>? yimuAssetHistoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (balance != null) 'balance': balance,
      if (timestamp != null) 'timestamp': timestamp,
      if (note != null) 'note': note,
      if (isValid != null) 'is_valid': isValid,
      if (billId != null) 'bill_id': billId,
      if (type != null) 'type': type,
      if (yimuAssetHistoryId != null)
        'yimu_asset_history_id': yimuAssetHistoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BalanceSnapshotsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<int>? balance,
    Value<int>? timestamp,
    Value<String?>? note,
    Value<bool>? isValid,
    Value<String?>? billId,
    Value<int>? type,
    Value<int?>? yimuAssetHistoryId,
    Value<int>? rowid,
  }) {
    return BalanceSnapshotsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      balance: balance ?? this.balance,
      timestamp: timestamp ?? this.timestamp,
      note: note ?? this.note,
      isValid: isValid ?? this.isValid,
      billId: billId ?? this.billId,
      type: type ?? this.type,
      yimuAssetHistoryId: yimuAssetHistoryId ?? this.yimuAssetHistoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (balance.present) {
      map['balance'] = Variable<int>(balance.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<int>(timestamp.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (isValid.present) {
      map['is_valid'] = Variable<bool>(isValid.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(type.value);
    }
    if (yimuAssetHistoryId.present) {
      map['yimu_asset_history_id'] = Variable<int>(yimuAssetHistoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BalanceSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('balance: $balance, ')
          ..write('timestamp: $timestamp, ')
          ..write('note: $note, ')
          ..write('isValid: $isValid, ')
          ..write('billId: $billId, ')
          ..write('type: $type, ')
          ..write('yimuAssetHistoryId: $yimuAssetHistoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransfersTable extends Transfers
    with TableInfo<$TransfersTable, Transfer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransfersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromAccountIdMeta = const VerificationMeta(
    'fromAccountId',
  );
  @override
  late final GeneratedColumn<String> fromAccountId = GeneratedColumn<String>(
    'from_account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAmountMeta = const VerificationMeta(
    'toAmount',
  );
  @override
  late final GeneratedColumn<int> toAmount = GeneratedColumn<int>(
    'to_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feeMeta = const VerificationMeta('fee');
  @override
  late final GeneratedColumn<int> fee = GeneratedColumn<int>(
    'fee',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yimuTransferIdMeta = const VerificationMeta(
    'yimuTransferId',
  );
  @override
  late final GeneratedColumn<int> yimuTransferId = GeneratedColumn<int>(
    'yimu_transfer_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    billId,
    fromAccountId,
    toAccountId,
    amount,
    toAmount,
    fee,
    time,
    comment,
    yimuTransferId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Transfer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('from_account_id')) {
      context.handle(
        _fromAccountIdMeta,
        fromAccountId.isAcceptableOrUnknown(
          data['from_account_id']!,
          _fromAccountIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fromAccountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_toAccountIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('to_amount')) {
      context.handle(
        _toAmountMeta,
        toAmount.isAcceptableOrUnknown(data['to_amount']!, _toAmountMeta),
      );
    }
    if (data.containsKey('fee')) {
      context.handle(
        _feeMeta,
        fee.isAcceptableOrUnknown(data['fee']!, _feeMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('yimu_transfer_id')) {
      context.handle(
        _yimuTransferIdMeta,
        yimuTransferId.isAcceptableOrUnknown(
          data['yimu_transfer_id']!,
          _yimuTransferIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Transfer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Transfer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      fromAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_account_id'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      toAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_amount'],
      ),
      fee: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fee'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      yimuTransferId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_transfer_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $TransfersTable createAlias(String alias) {
    return $TransfersTable(attachedDatabase, alias);
  }
}

class Transfer extends DataClass implements Insertable<Transfer> {
  final String id;
  final String billId;
  final String fromAccountId;
  final String toAccountId;
  final int amount;
  final int? toAmount;
  final int fee;
  final int time;
  final String? comment;
  final int? yimuTransferId;
  final int createdAt;
  final int updatedAt;
  const Transfer({
    required this.id,
    required this.billId,
    required this.fromAccountId,
    required this.toAccountId,
    required this.amount,
    this.toAmount,
    required this.fee,
    required this.time,
    this.comment,
    this.yimuTransferId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bill_id'] = Variable<String>(billId);
    map['from_account_id'] = Variable<String>(fromAccountId);
    map['to_account_id'] = Variable<String>(toAccountId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || toAmount != null) {
      map['to_amount'] = Variable<int>(toAmount);
    }
    map['fee'] = Variable<int>(fee);
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || yimuTransferId != null) {
      map['yimu_transfer_id'] = Variable<int>(yimuTransferId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  TransfersCompanion toCompanion(bool nullToAbsent) {
    return TransfersCompanion(
      id: Value(id),
      billId: Value(billId),
      fromAccountId: Value(fromAccountId),
      toAccountId: Value(toAccountId),
      amount: Value(amount),
      toAmount: toAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(toAmount),
      fee: Value(fee),
      time: Value(time),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      yimuTransferId: yimuTransferId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuTransferId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Transfer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Transfer(
      id: serializer.fromJson<String>(json['id']),
      billId: serializer.fromJson<String>(json['billId']),
      fromAccountId: serializer.fromJson<String>(json['fromAccountId']),
      toAccountId: serializer.fromJson<String>(json['toAccountId']),
      amount: serializer.fromJson<int>(json['amount']),
      toAmount: serializer.fromJson<int?>(json['toAmount']),
      fee: serializer.fromJson<int>(json['fee']),
      time: serializer.fromJson<int>(json['time']),
      comment: serializer.fromJson<String?>(json['comment']),
      yimuTransferId: serializer.fromJson<int?>(json['yimuTransferId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'billId': serializer.toJson<String>(billId),
      'fromAccountId': serializer.toJson<String>(fromAccountId),
      'toAccountId': serializer.toJson<String>(toAccountId),
      'amount': serializer.toJson<int>(amount),
      'toAmount': serializer.toJson<int?>(toAmount),
      'fee': serializer.toJson<int>(fee),
      'time': serializer.toJson<int>(time),
      'comment': serializer.toJson<String?>(comment),
      'yimuTransferId': serializer.toJson<int?>(yimuTransferId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Transfer copyWith({
    String? id,
    String? billId,
    String? fromAccountId,
    String? toAccountId,
    int? amount,
    Value<int?> toAmount = const Value.absent(),
    int? fee,
    int? time,
    Value<String?> comment = const Value.absent(),
    Value<int?> yimuTransferId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Transfer(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    fromAccountId: fromAccountId ?? this.fromAccountId,
    toAccountId: toAccountId ?? this.toAccountId,
    amount: amount ?? this.amount,
    toAmount: toAmount.present ? toAmount.value : this.toAmount,
    fee: fee ?? this.fee,
    time: time ?? this.time,
    comment: comment.present ? comment.value : this.comment,
    yimuTransferId: yimuTransferId.present
        ? yimuTransferId.value
        : this.yimuTransferId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Transfer copyWithCompanion(TransfersCompanion data) {
    return Transfer(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      fromAccountId: data.fromAccountId.present
          ? data.fromAccountId.value
          : this.fromAccountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      amount: data.amount.present ? data.amount.value : this.amount,
      toAmount: data.toAmount.present ? data.toAmount.value : this.toAmount,
      fee: data.fee.present ? data.fee.value : this.fee,
      time: data.time.present ? data.time.value : this.time,
      comment: data.comment.present ? data.comment.value : this.comment,
      yimuTransferId: data.yimuTransferId.present
          ? data.yimuTransferId.value
          : this.yimuTransferId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Transfer(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amount: $amount, ')
          ..write('toAmount: $toAmount, ')
          ..write('fee: $fee, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuTransferId: $yimuTransferId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    billId,
    fromAccountId,
    toAccountId,
    amount,
    toAmount,
    fee,
    time,
    comment,
    yimuTransferId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transfer &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.fromAccountId == this.fromAccountId &&
          other.toAccountId == this.toAccountId &&
          other.amount == this.amount &&
          other.toAmount == this.toAmount &&
          other.fee == this.fee &&
          other.time == this.time &&
          other.comment == this.comment &&
          other.yimuTransferId == this.yimuTransferId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class TransfersCompanion extends UpdateCompanion<Transfer> {
  final Value<String> id;
  final Value<String> billId;
  final Value<String> fromAccountId;
  final Value<String> toAccountId;
  final Value<int> amount;
  final Value<int?> toAmount;
  final Value<int> fee;
  final Value<int> time;
  final Value<String?> comment;
  final Value<int?> yimuTransferId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const TransfersCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.fromAccountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.amount = const Value.absent(),
    this.toAmount = const Value.absent(),
    this.fee = const Value.absent(),
    this.time = const Value.absent(),
    this.comment = const Value.absent(),
    this.yimuTransferId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransfersCompanion.insert({
    required String id,
    required String billId,
    required String fromAccountId,
    required String toAccountId,
    required int amount,
    this.toAmount = const Value.absent(),
    this.fee = const Value.absent(),
    required int time,
    this.comment = const Value.absent(),
    this.yimuTransferId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       billId = Value(billId),
       fromAccountId = Value(fromAccountId),
       toAccountId = Value(toAccountId),
       amount = Value(amount),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Transfer> custom({
    Expression<String>? id,
    Expression<String>? billId,
    Expression<String>? fromAccountId,
    Expression<String>? toAccountId,
    Expression<int>? amount,
    Expression<int>? toAmount,
    Expression<int>? fee,
    Expression<int>? time,
    Expression<String>? comment,
    Expression<int>? yimuTransferId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (fromAccountId != null) 'from_account_id': fromAccountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (amount != null) 'amount': amount,
      if (toAmount != null) 'to_amount': toAmount,
      if (fee != null) 'fee': fee,
      if (time != null) 'time': time,
      if (comment != null) 'comment': comment,
      if (yimuTransferId != null) 'yimu_transfer_id': yimuTransferId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransfersCompanion copyWith({
    Value<String>? id,
    Value<String>? billId,
    Value<String>? fromAccountId,
    Value<String>? toAccountId,
    Value<int>? amount,
    Value<int?>? toAmount,
    Value<int>? fee,
    Value<int>? time,
    Value<String?>? comment,
    Value<int?>? yimuTransferId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return TransfersCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      fromAccountId: fromAccountId ?? this.fromAccountId,
      toAccountId: toAccountId ?? this.toAccountId,
      amount: amount ?? this.amount,
      toAmount: toAmount ?? this.toAmount,
      fee: fee ?? this.fee,
      time: time ?? this.time,
      comment: comment ?? this.comment,
      yimuTransferId: yimuTransferId ?? this.yimuTransferId,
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
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (fromAccountId.present) {
      map['from_account_id'] = Variable<String>(fromAccountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (toAmount.present) {
      map['to_amount'] = Variable<int>(toAmount.value);
    }
    if (fee.present) {
      map['fee'] = Variable<int>(fee.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (yimuTransferId.present) {
      map['yimu_transfer_id'] = Variable<int>(yimuTransferId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransfersCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('fromAccountId: $fromAccountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('amount: $amount, ')
          ..write('toAmount: $toAmount, ')
          ..write('fee: $fee, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuTransferId: $yimuTransferId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LendsTable extends Lends with TableInfo<$LendsTable, Lend> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LendsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repaymentAccountIdMeta =
      const VerificationMeta('repaymentAccountId');
  @override
  late final GeneratedColumn<String> repaymentAccountId =
      GeneratedColumn<String>(
        'repayment_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _interestMeta = const VerificationMeta(
    'interest',
  );
  @override
  late final GeneratedColumn<int> interest = GeneratedColumn<int>(
    'interest',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _originalAmountMeta = const VerificationMeta(
    'originalAmount',
  );
  @override
  late final GeneratedColumn<int> originalAmount = GeneratedColumn<int>(
    'original_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yimuLendIdMeta = const VerificationMeta(
    'yimuLendId',
  );
  @override
  late final GeneratedColumn<int> yimuLendId = GeneratedColumn<int>(
    'yimu_lend_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    accountId,
    repaymentAccountId,
    amount,
    interest,
    originalAmount,
    billId,
    time,
    comment,
    yimuLendId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lends';
  @override
  VerificationContext validateIntegrity(
    Insertable<Lend> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('repayment_account_id')) {
      context.handle(
        _repaymentAccountIdMeta,
        repaymentAccountId.isAcceptableOrUnknown(
          data['repayment_account_id']!,
          _repaymentAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('interest')) {
      context.handle(
        _interestMeta,
        interest.isAcceptableOrUnknown(data['interest']!, _interestMeta),
      );
    }
    if (data.containsKey('original_amount')) {
      context.handle(
        _originalAmountMeta,
        originalAmount.isAcceptableOrUnknown(
          data['original_amount']!,
          _originalAmountMeta,
        ),
      );
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('yimu_lend_id')) {
      context.handle(
        _yimuLendIdMeta,
        yimuLendId.isAcceptableOrUnknown(
          data['yimu_lend_id']!,
          _yimuLendIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Lend map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Lend(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      repaymentAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repayment_account_id'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      interest: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interest'],
      )!,
      originalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_amount'],
      ),
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      yimuLendId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_lend_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LendsTable createAlias(String alias) {
    return $LendsTable(attachedDatabase, alias);
  }
}

class Lend extends DataClass implements Insertable<Lend> {
  final String id;
  final String type;
  final String accountId;
  final String? repaymentAccountId;
  final int amount;
  final int interest;
  final int? originalAmount;
  final String? billId;
  final int time;
  final String? comment;
  final int? yimuLendId;
  final int createdAt;
  final int updatedAt;
  const Lend({
    required this.id,
    required this.type,
    required this.accountId,
    this.repaymentAccountId,
    required this.amount,
    required this.interest,
    this.originalAmount,
    this.billId,
    required this.time,
    this.comment,
    this.yimuLendId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || repaymentAccountId != null) {
      map['repayment_account_id'] = Variable<String>(repaymentAccountId);
    }
    map['amount'] = Variable<int>(amount);
    map['interest'] = Variable<int>(interest);
    if (!nullToAbsent || originalAmount != null) {
      map['original_amount'] = Variable<int>(originalAmount);
    }
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<String>(billId);
    }
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || yimuLendId != null) {
      map['yimu_lend_id'] = Variable<int>(yimuLendId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  LendsCompanion toCompanion(bool nullToAbsent) {
    return LendsCompanion(
      id: Value(id),
      type: Value(type),
      accountId: Value(accountId),
      repaymentAccountId: repaymentAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(repaymentAccountId),
      amount: Value(amount),
      interest: Value(interest),
      originalAmount: originalAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAmount),
      billId: billId == null && nullToAbsent
          ? const Value.absent()
          : Value(billId),
      time: Value(time),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      yimuLendId: yimuLendId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuLendId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Lend.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Lend(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      accountId: serializer.fromJson<String>(json['accountId']),
      repaymentAccountId: serializer.fromJson<String?>(
        json['repaymentAccountId'],
      ),
      amount: serializer.fromJson<int>(json['amount']),
      interest: serializer.fromJson<int>(json['interest']),
      originalAmount: serializer.fromJson<int?>(json['originalAmount']),
      billId: serializer.fromJson<String?>(json['billId']),
      time: serializer.fromJson<int>(json['time']),
      comment: serializer.fromJson<String?>(json['comment']),
      yimuLendId: serializer.fromJson<int?>(json['yimuLendId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'accountId': serializer.toJson<String>(accountId),
      'repaymentAccountId': serializer.toJson<String?>(repaymentAccountId),
      'amount': serializer.toJson<int>(amount),
      'interest': serializer.toJson<int>(interest),
      'originalAmount': serializer.toJson<int?>(originalAmount),
      'billId': serializer.toJson<String?>(billId),
      'time': serializer.toJson<int>(time),
      'comment': serializer.toJson<String?>(comment),
      'yimuLendId': serializer.toJson<int?>(yimuLendId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Lend copyWith({
    String? id,
    String? type,
    String? accountId,
    Value<String?> repaymentAccountId = const Value.absent(),
    int? amount,
    int? interest,
    Value<int?> originalAmount = const Value.absent(),
    Value<String?> billId = const Value.absent(),
    int? time,
    Value<String?> comment = const Value.absent(),
    Value<int?> yimuLendId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Lend(
    id: id ?? this.id,
    type: type ?? this.type,
    accountId: accountId ?? this.accountId,
    repaymentAccountId: repaymentAccountId.present
        ? repaymentAccountId.value
        : this.repaymentAccountId,
    amount: amount ?? this.amount,
    interest: interest ?? this.interest,
    originalAmount: originalAmount.present
        ? originalAmount.value
        : this.originalAmount,
    billId: billId.present ? billId.value : this.billId,
    time: time ?? this.time,
    comment: comment.present ? comment.value : this.comment,
    yimuLendId: yimuLendId.present ? yimuLendId.value : this.yimuLendId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Lend copyWithCompanion(LendsCompanion data) {
    return Lend(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      repaymentAccountId: data.repaymentAccountId.present
          ? data.repaymentAccountId.value
          : this.repaymentAccountId,
      amount: data.amount.present ? data.amount.value : this.amount,
      interest: data.interest.present ? data.interest.value : this.interest,
      originalAmount: data.originalAmount.present
          ? data.originalAmount.value
          : this.originalAmount,
      billId: data.billId.present ? data.billId.value : this.billId,
      time: data.time.present ? data.time.value : this.time,
      comment: data.comment.present ? data.comment.value : this.comment,
      yimuLendId: data.yimuLendId.present
          ? data.yimuLendId.value
          : this.yimuLendId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Lend(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('repaymentAccountId: $repaymentAccountId, ')
          ..write('amount: $amount, ')
          ..write('interest: $interest, ')
          ..write('originalAmount: $originalAmount, ')
          ..write('billId: $billId, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuLendId: $yimuLendId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    accountId,
    repaymentAccountId,
    amount,
    interest,
    originalAmount,
    billId,
    time,
    comment,
    yimuLendId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Lend &&
          other.id == this.id &&
          other.type == this.type &&
          other.accountId == this.accountId &&
          other.repaymentAccountId == this.repaymentAccountId &&
          other.amount == this.amount &&
          other.interest == this.interest &&
          other.originalAmount == this.originalAmount &&
          other.billId == this.billId &&
          other.time == this.time &&
          other.comment == this.comment &&
          other.yimuLendId == this.yimuLendId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LendsCompanion extends UpdateCompanion<Lend> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> accountId;
  final Value<String?> repaymentAccountId;
  final Value<int> amount;
  final Value<int> interest;
  final Value<int?> originalAmount;
  final Value<String?> billId;
  final Value<int> time;
  final Value<String?> comment;
  final Value<int?> yimuLendId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const LendsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.accountId = const Value.absent(),
    this.repaymentAccountId = const Value.absent(),
    this.amount = const Value.absent(),
    this.interest = const Value.absent(),
    this.originalAmount = const Value.absent(),
    this.billId = const Value.absent(),
    this.time = const Value.absent(),
    this.comment = const Value.absent(),
    this.yimuLendId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LendsCompanion.insert({
    required String id,
    required String type,
    required String accountId,
    this.repaymentAccountId = const Value.absent(),
    required int amount,
    this.interest = const Value.absent(),
    this.originalAmount = const Value.absent(),
    this.billId = const Value.absent(),
    required int time,
    this.comment = const Value.absent(),
    this.yimuLendId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       accountId = Value(accountId),
       amount = Value(amount),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Lend> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? accountId,
    Expression<String>? repaymentAccountId,
    Expression<int>? amount,
    Expression<int>? interest,
    Expression<int>? originalAmount,
    Expression<String>? billId,
    Expression<int>? time,
    Expression<String>? comment,
    Expression<int>? yimuLendId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (accountId != null) 'account_id': accountId,
      if (repaymentAccountId != null)
        'repayment_account_id': repaymentAccountId,
      if (amount != null) 'amount': amount,
      if (interest != null) 'interest': interest,
      if (originalAmount != null) 'original_amount': originalAmount,
      if (billId != null) 'bill_id': billId,
      if (time != null) 'time': time,
      if (comment != null) 'comment': comment,
      if (yimuLendId != null) 'yimu_lend_id': yimuLendId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LendsCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? accountId,
    Value<String?>? repaymentAccountId,
    Value<int>? amount,
    Value<int>? interest,
    Value<int?>? originalAmount,
    Value<String?>? billId,
    Value<int>? time,
    Value<String?>? comment,
    Value<int?>? yimuLendId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return LendsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      accountId: accountId ?? this.accountId,
      repaymentAccountId: repaymentAccountId ?? this.repaymentAccountId,
      amount: amount ?? this.amount,
      interest: interest ?? this.interest,
      originalAmount: originalAmount ?? this.originalAmount,
      billId: billId ?? this.billId,
      time: time ?? this.time,
      comment: comment ?? this.comment,
      yimuLendId: yimuLendId ?? this.yimuLendId,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (repaymentAccountId.present) {
      map['repayment_account_id'] = Variable<String>(repaymentAccountId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (interest.present) {
      map['interest'] = Variable<int>(interest.value);
    }
    if (originalAmount.present) {
      map['original_amount'] = Variable<int>(originalAmount.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (yimuLendId.present) {
      map['yimu_lend_id'] = Variable<int>(yimuLendId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LendsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('accountId: $accountId, ')
          ..write('repaymentAccountId: $repaymentAccountId, ')
          ..write('amount: $amount, ')
          ..write('interest: $interest, ')
          ..write('originalAmount: $originalAmount, ')
          ..write('billId: $billId, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuLendId: $yimuLendId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RefundsTable extends Refunds with TableInfo<$RefundsTable, Refund> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RefundsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yimuRefundIdMeta = const VerificationMeta(
    'yimuRefundId',
  );
  @override
  late final GeneratedColumn<int> yimuRefundId = GeneratedColumn<int>(
    'yimu_refund_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    billId,
    amount,
    time,
    comment,
    yimuRefundId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'refunds';
  @override
  VerificationContext validateIntegrity(
    Insertable<Refund> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('yimu_refund_id')) {
      context.handle(
        _yimuRefundIdMeta,
        yimuRefundId.isAcceptableOrUnknown(
          data['yimu_refund_id']!,
          _yimuRefundIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Refund map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Refund(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      yimuRefundId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_refund_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RefundsTable createAlias(String alias) {
    return $RefundsTable(attachedDatabase, alias);
  }
}

class Refund extends DataClass implements Insertable<Refund> {
  final String id;
  final String billId;
  final int amount;
  final int time;
  final String? comment;
  final int? yimuRefundId;
  final int createdAt;
  final int updatedAt;
  const Refund({
    required this.id,
    required this.billId,
    required this.amount,
    required this.time,
    this.comment,
    this.yimuRefundId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bill_id'] = Variable<String>(billId);
    map['amount'] = Variable<int>(amount);
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || yimuRefundId != null) {
      map['yimu_refund_id'] = Variable<int>(yimuRefundId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  RefundsCompanion toCompanion(bool nullToAbsent) {
    return RefundsCompanion(
      id: Value(id),
      billId: Value(billId),
      amount: Value(amount),
      time: Value(time),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      yimuRefundId: yimuRefundId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuRefundId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Refund.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Refund(
      id: serializer.fromJson<String>(json['id']),
      billId: serializer.fromJson<String>(json['billId']),
      amount: serializer.fromJson<int>(json['amount']),
      time: serializer.fromJson<int>(json['time']),
      comment: serializer.fromJson<String?>(json['comment']),
      yimuRefundId: serializer.fromJson<int?>(json['yimuRefundId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'billId': serializer.toJson<String>(billId),
      'amount': serializer.toJson<int>(amount),
      'time': serializer.toJson<int>(time),
      'comment': serializer.toJson<String?>(comment),
      'yimuRefundId': serializer.toJson<int?>(yimuRefundId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Refund copyWith({
    String? id,
    String? billId,
    int? amount,
    int? time,
    Value<String?> comment = const Value.absent(),
    Value<int?> yimuRefundId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Refund(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    amount: amount ?? this.amount,
    time: time ?? this.time,
    comment: comment.present ? comment.value : this.comment,
    yimuRefundId: yimuRefundId.present ? yimuRefundId.value : this.yimuRefundId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Refund copyWithCompanion(RefundsCompanion data) {
    return Refund(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      amount: data.amount.present ? data.amount.value : this.amount,
      time: data.time.present ? data.time.value : this.time,
      comment: data.comment.present ? data.comment.value : this.comment,
      yimuRefundId: data.yimuRefundId.present
          ? data.yimuRefundId.value
          : this.yimuRefundId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Refund(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuRefundId: $yimuRefundId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    billId,
    amount,
    time,
    comment,
    yimuRefundId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Refund &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.amount == this.amount &&
          other.time == this.time &&
          other.comment == this.comment &&
          other.yimuRefundId == this.yimuRefundId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class RefundsCompanion extends UpdateCompanion<Refund> {
  final Value<String> id;
  final Value<String> billId;
  final Value<int> amount;
  final Value<int> time;
  final Value<String?> comment;
  final Value<int?> yimuRefundId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const RefundsCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.amount = const Value.absent(),
    this.time = const Value.absent(),
    this.comment = const Value.absent(),
    this.yimuRefundId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RefundsCompanion.insert({
    required String id,
    required String billId,
    required int amount,
    required int time,
    this.comment = const Value.absent(),
    this.yimuRefundId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       billId = Value(billId),
       amount = Value(amount),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Refund> custom({
    Expression<String>? id,
    Expression<String>? billId,
    Expression<int>? amount,
    Expression<int>? time,
    Expression<String>? comment,
    Expression<int>? yimuRefundId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (amount != null) 'amount': amount,
      if (time != null) 'time': time,
      if (comment != null) 'comment': comment,
      if (yimuRefundId != null) 'yimu_refund_id': yimuRefundId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RefundsCompanion copyWith({
    Value<String>? id,
    Value<String>? billId,
    Value<int>? amount,
    Value<int>? time,
    Value<String?>? comment,
    Value<int?>? yimuRefundId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return RefundsCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      amount: amount ?? this.amount,
      time: time ?? this.time,
      comment: comment ?? this.comment,
      yimuRefundId: yimuRefundId ?? this.yimuRefundId,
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
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (yimuRefundId.present) {
      map['yimu_refund_id'] = Variable<int>(yimuRefundId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RefundsCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuRefundId: $yimuRefundId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReimbursementsTable extends Reimbursements
    with TableInfo<$ReimbursementsTable, Reimbursement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReimbursementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reimbursementAccountIdMeta =
      const VerificationMeta('reimbursementAccountId');
  @override
  late final GeneratedColumn<String> reimbursementAccountId =
      GeneratedColumn<String>(
        'reimbursement_account_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _endedMeta = const VerificationMeta('ended');
  @override
  late final GeneratedColumn<bool> ended = GeneratedColumn<bool>(
    'ended',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ended" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yimuReimbursementIdMeta =
      const VerificationMeta('yimuReimbursementId');
  @override
  late final GeneratedColumn<int> yimuReimbursementId = GeneratedColumn<int>(
    'yimu_reimbursement_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    billId,
    amount,
    accountId,
    reimbursementAccountId,
    ended,
    time,
    comment,
    yimuReimbursementId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reimbursements';
  @override
  VerificationContext validateIntegrity(
    Insertable<Reimbursement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('reimbursement_account_id')) {
      context.handle(
        _reimbursementAccountIdMeta,
        reimbursementAccountId.isAcceptableOrUnknown(
          data['reimbursement_account_id']!,
          _reimbursementAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('ended')) {
      context.handle(
        _endedMeta,
        ended.isAcceptableOrUnknown(data['ended']!, _endedMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('yimu_reimbursement_id')) {
      context.handle(
        _yimuReimbursementIdMeta,
        yimuReimbursementId.isAcceptableOrUnknown(
          data['yimu_reimbursement_id']!,
          _yimuReimbursementIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Reimbursement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Reimbursement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      reimbursementAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reimbursement_account_id'],
      ),
      ended: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ended'],
      )!,
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      yimuReimbursementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_reimbursement_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ReimbursementsTable createAlias(String alias) {
    return $ReimbursementsTable(attachedDatabase, alias);
  }
}

class Reimbursement extends DataClass implements Insertable<Reimbursement> {
  final String id;
  final String billId;
  final int amount;
  final String? accountId;
  final String? reimbursementAccountId;
  final bool ended;
  final int time;
  final String? comment;
  final int? yimuReimbursementId;
  final int createdAt;
  final int updatedAt;
  const Reimbursement({
    required this.id,
    required this.billId,
    required this.amount,
    this.accountId,
    this.reimbursementAccountId,
    required this.ended,
    required this.time,
    this.comment,
    this.yimuReimbursementId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bill_id'] = Variable<String>(billId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    if (!nullToAbsent || reimbursementAccountId != null) {
      map['reimbursement_account_id'] = Variable<String>(
        reimbursementAccountId,
      );
    }
    map['ended'] = Variable<bool>(ended);
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    if (!nullToAbsent || yimuReimbursementId != null) {
      map['yimu_reimbursement_id'] = Variable<int>(yimuReimbursementId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReimbursementsCompanion toCompanion(bool nullToAbsent) {
    return ReimbursementsCompanion(
      id: Value(id),
      billId: Value(billId),
      amount: Value(amount),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      reimbursementAccountId: reimbursementAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(reimbursementAccountId),
      ended: Value(ended),
      time: Value(time),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      yimuReimbursementId: yimuReimbursementId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuReimbursementId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Reimbursement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Reimbursement(
      id: serializer.fromJson<String>(json['id']),
      billId: serializer.fromJson<String>(json['billId']),
      amount: serializer.fromJson<int>(json['amount']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      reimbursementAccountId: serializer.fromJson<String?>(
        json['reimbursementAccountId'],
      ),
      ended: serializer.fromJson<bool>(json['ended']),
      time: serializer.fromJson<int>(json['time']),
      comment: serializer.fromJson<String?>(json['comment']),
      yimuReimbursementId: serializer.fromJson<int?>(
        json['yimuReimbursementId'],
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'billId': serializer.toJson<String>(billId),
      'amount': serializer.toJson<int>(amount),
      'accountId': serializer.toJson<String?>(accountId),
      'reimbursementAccountId': serializer.toJson<String?>(
        reimbursementAccountId,
      ),
      'ended': serializer.toJson<bool>(ended),
      'time': serializer.toJson<int>(time),
      'comment': serializer.toJson<String?>(comment),
      'yimuReimbursementId': serializer.toJson<int?>(yimuReimbursementId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Reimbursement copyWith({
    String? id,
    String? billId,
    int? amount,
    Value<String?> accountId = const Value.absent(),
    Value<String?> reimbursementAccountId = const Value.absent(),
    bool? ended,
    int? time,
    Value<String?> comment = const Value.absent(),
    Value<int?> yimuReimbursementId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Reimbursement(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    amount: amount ?? this.amount,
    accountId: accountId.present ? accountId.value : this.accountId,
    reimbursementAccountId: reimbursementAccountId.present
        ? reimbursementAccountId.value
        : this.reimbursementAccountId,
    ended: ended ?? this.ended,
    time: time ?? this.time,
    comment: comment.present ? comment.value : this.comment,
    yimuReimbursementId: yimuReimbursementId.present
        ? yimuReimbursementId.value
        : this.yimuReimbursementId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Reimbursement copyWithCompanion(ReimbursementsCompanion data) {
    return Reimbursement(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      amount: data.amount.present ? data.amount.value : this.amount,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      reimbursementAccountId: data.reimbursementAccountId.present
          ? data.reimbursementAccountId.value
          : this.reimbursementAccountId,
      ended: data.ended.present ? data.ended.value : this.ended,
      time: data.time.present ? data.time.value : this.time,
      comment: data.comment.present ? data.comment.value : this.comment,
      yimuReimbursementId: data.yimuReimbursementId.present
          ? data.yimuReimbursementId.value
          : this.yimuReimbursementId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Reimbursement(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('reimbursementAccountId: $reimbursementAccountId, ')
          ..write('ended: $ended, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuReimbursementId: $yimuReimbursementId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    billId,
    amount,
    accountId,
    reimbursementAccountId,
    ended,
    time,
    comment,
    yimuReimbursementId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Reimbursement &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.amount == this.amount &&
          other.accountId == this.accountId &&
          other.reimbursementAccountId == this.reimbursementAccountId &&
          other.ended == this.ended &&
          other.time == this.time &&
          other.comment == this.comment &&
          other.yimuReimbursementId == this.yimuReimbursementId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ReimbursementsCompanion extends UpdateCompanion<Reimbursement> {
  final Value<String> id;
  final Value<String> billId;
  final Value<int> amount;
  final Value<String?> accountId;
  final Value<String?> reimbursementAccountId;
  final Value<bool> ended;
  final Value<int> time;
  final Value<String?> comment;
  final Value<int?> yimuReimbursementId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReimbursementsCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.amount = const Value.absent(),
    this.accountId = const Value.absent(),
    this.reimbursementAccountId = const Value.absent(),
    this.ended = const Value.absent(),
    this.time = const Value.absent(),
    this.comment = const Value.absent(),
    this.yimuReimbursementId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReimbursementsCompanion.insert({
    required String id,
    required String billId,
    required int amount,
    this.accountId = const Value.absent(),
    this.reimbursementAccountId = const Value.absent(),
    this.ended = const Value.absent(),
    required int time,
    this.comment = const Value.absent(),
    this.yimuReimbursementId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       billId = Value(billId),
       amount = Value(amount),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Reimbursement> custom({
    Expression<String>? id,
    Expression<String>? billId,
    Expression<int>? amount,
    Expression<String>? accountId,
    Expression<String>? reimbursementAccountId,
    Expression<bool>? ended,
    Expression<int>? time,
    Expression<String>? comment,
    Expression<int>? yimuReimbursementId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (amount != null) 'amount': amount,
      if (accountId != null) 'account_id': accountId,
      if (reimbursementAccountId != null)
        'reimbursement_account_id': reimbursementAccountId,
      if (ended != null) 'ended': ended,
      if (time != null) 'time': time,
      if (comment != null) 'comment': comment,
      if (yimuReimbursementId != null)
        'yimu_reimbursement_id': yimuReimbursementId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReimbursementsCompanion copyWith({
    Value<String>? id,
    Value<String>? billId,
    Value<int>? amount,
    Value<String?>? accountId,
    Value<String?>? reimbursementAccountId,
    Value<bool>? ended,
    Value<int>? time,
    Value<String?>? comment,
    Value<int?>? yimuReimbursementId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ReimbursementsCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      reimbursementAccountId:
          reimbursementAccountId ?? this.reimbursementAccountId,
      ended: ended ?? this.ended,
      time: time ?? this.time,
      comment: comment ?? this.comment,
      yimuReimbursementId: yimuReimbursementId ?? this.yimuReimbursementId,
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
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (reimbursementAccountId.present) {
      map['reimbursement_account_id'] = Variable<String>(
        reimbursementAccountId.value,
      );
    }
    if (ended.present) {
      map['ended'] = Variable<bool>(ended.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (yimuReimbursementId.present) {
      map['yimu_reimbursement_id'] = Variable<int>(yimuReimbursementId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReimbursementsCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('amount: $amount, ')
          ..write('accountId: $accountId, ')
          ..write('reimbursementAccountId: $reimbursementAccountId, ')
          ..write('ended: $ended, ')
          ..write('time: $time, ')
          ..write('comment: $comment, ')
          ..write('yimuReimbursementId: $yimuReimbursementId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstalmentsTable extends Instalments
    with TableInfo<$InstalmentsTable, Instalment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstalmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalAmountMeta = const VerificationMeta(
    'totalAmount',
  );
  @override
  late final GeneratedColumn<int> totalAmount = GeneratedColumn<int>(
    'total_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serviceFeeMeta = const VerificationMeta(
    'serviceFee',
  );
  @override
  late final GeneratedColumn<int> serviceFee = GeneratedColumn<int>(
    'service_fee',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _periodsMeta = const VerificationMeta(
    'periods',
  );
  @override
  late final GeneratedColumn<int> periods = GeneratedColumn<int>(
    'periods',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountMonthMeta = const VerificationMeta(
    'accountMonth',
  );
  @override
  late final GeneratedColumn<String> accountMonth = GeneratedColumn<String>(
    'account_month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yimuInstalmentIdMeta = const VerificationMeta(
    'yimuInstalmentId',
  );
  @override
  late final GeneratedColumn<int> yimuInstalmentId = GeneratedColumn<int>(
    'yimu_instalment_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    billId,
    accountId,
    totalAmount,
    serviceFee,
    periods,
    accountMonth,
    time,
    yimuInstalmentId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'instalments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Instalment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    } else if (isInserting) {
      context.missing(_billIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('total_amount')) {
      context.handle(
        _totalAmountMeta,
        totalAmount.isAcceptableOrUnknown(
          data['total_amount']!,
          _totalAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalAmountMeta);
    }
    if (data.containsKey('service_fee')) {
      context.handle(
        _serviceFeeMeta,
        serviceFee.isAcceptableOrUnknown(data['service_fee']!, _serviceFeeMeta),
      );
    }
    if (data.containsKey('periods')) {
      context.handle(
        _periodsMeta,
        periods.isAcceptableOrUnknown(data['periods']!, _periodsMeta),
      );
    } else if (isInserting) {
      context.missing(_periodsMeta);
    }
    if (data.containsKey('account_month')) {
      context.handle(
        _accountMonthMeta,
        accountMonth.isAcceptableOrUnknown(
          data['account_month']!,
          _accountMonthMeta,
        ),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    } else if (isInserting) {
      context.missing(_timeMeta);
    }
    if (data.containsKey('yimu_instalment_id')) {
      context.handle(
        _yimuInstalmentIdMeta,
        yimuInstalmentId.isAcceptableOrUnknown(
          data['yimu_instalment_id']!,
          _yimuInstalmentIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Instalment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Instalment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      totalAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_amount'],
      )!,
      serviceFee: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}service_fee'],
      )!,
      periods: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}periods'],
      )!,
      accountMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_month'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      )!,
      yimuInstalmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_instalment_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InstalmentsTable createAlias(String alias) {
    return $InstalmentsTable(attachedDatabase, alias);
  }
}

class Instalment extends DataClass implements Insertable<Instalment> {
  final String id;
  final String billId;
  final String accountId;
  final int totalAmount;
  final int serviceFee;
  final int periods;
  final String? accountMonth;
  final int time;
  final int? yimuInstalmentId;
  final int createdAt;
  final int updatedAt;
  const Instalment({
    required this.id,
    required this.billId,
    required this.accountId,
    required this.totalAmount,
    required this.serviceFee,
    required this.periods,
    this.accountMonth,
    required this.time,
    this.yimuInstalmentId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bill_id'] = Variable<String>(billId);
    map['account_id'] = Variable<String>(accountId);
    map['total_amount'] = Variable<int>(totalAmount);
    map['service_fee'] = Variable<int>(serviceFee);
    map['periods'] = Variable<int>(periods);
    if (!nullToAbsent || accountMonth != null) {
      map['account_month'] = Variable<String>(accountMonth);
    }
    map['time'] = Variable<int>(time);
    if (!nullToAbsent || yimuInstalmentId != null) {
      map['yimu_instalment_id'] = Variable<int>(yimuInstalmentId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  InstalmentsCompanion toCompanion(bool nullToAbsent) {
    return InstalmentsCompanion(
      id: Value(id),
      billId: Value(billId),
      accountId: Value(accountId),
      totalAmount: Value(totalAmount),
      serviceFee: Value(serviceFee),
      periods: Value(periods),
      accountMonth: accountMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(accountMonth),
      time: Value(time),
      yimuInstalmentId: yimuInstalmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuInstalmentId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Instalment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Instalment(
      id: serializer.fromJson<String>(json['id']),
      billId: serializer.fromJson<String>(json['billId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      totalAmount: serializer.fromJson<int>(json['totalAmount']),
      serviceFee: serializer.fromJson<int>(json['serviceFee']),
      periods: serializer.fromJson<int>(json['periods']),
      accountMonth: serializer.fromJson<String?>(json['accountMonth']),
      time: serializer.fromJson<int>(json['time']),
      yimuInstalmentId: serializer.fromJson<int?>(json['yimuInstalmentId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'billId': serializer.toJson<String>(billId),
      'accountId': serializer.toJson<String>(accountId),
      'totalAmount': serializer.toJson<int>(totalAmount),
      'serviceFee': serializer.toJson<int>(serviceFee),
      'periods': serializer.toJson<int>(periods),
      'accountMonth': serializer.toJson<String?>(accountMonth),
      'time': serializer.toJson<int>(time),
      'yimuInstalmentId': serializer.toJson<int?>(yimuInstalmentId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Instalment copyWith({
    String? id,
    String? billId,
    String? accountId,
    int? totalAmount,
    int? serviceFee,
    int? periods,
    Value<String?> accountMonth = const Value.absent(),
    int? time,
    Value<int?> yimuInstalmentId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Instalment(
    id: id ?? this.id,
    billId: billId ?? this.billId,
    accountId: accountId ?? this.accountId,
    totalAmount: totalAmount ?? this.totalAmount,
    serviceFee: serviceFee ?? this.serviceFee,
    periods: periods ?? this.periods,
    accountMonth: accountMonth.present ? accountMonth.value : this.accountMonth,
    time: time ?? this.time,
    yimuInstalmentId: yimuInstalmentId.present
        ? yimuInstalmentId.value
        : this.yimuInstalmentId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Instalment copyWithCompanion(InstalmentsCompanion data) {
    return Instalment(
      id: data.id.present ? data.id.value : this.id,
      billId: data.billId.present ? data.billId.value : this.billId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      totalAmount: data.totalAmount.present
          ? data.totalAmount.value
          : this.totalAmount,
      serviceFee: data.serviceFee.present
          ? data.serviceFee.value
          : this.serviceFee,
      periods: data.periods.present ? data.periods.value : this.periods,
      accountMonth: data.accountMonth.present
          ? data.accountMonth.value
          : this.accountMonth,
      time: data.time.present ? data.time.value : this.time,
      yimuInstalmentId: data.yimuInstalmentId.present
          ? data.yimuInstalmentId.value
          : this.yimuInstalmentId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Instalment(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('accountId: $accountId, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('serviceFee: $serviceFee, ')
          ..write('periods: $periods, ')
          ..write('accountMonth: $accountMonth, ')
          ..write('time: $time, ')
          ..write('yimuInstalmentId: $yimuInstalmentId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    billId,
    accountId,
    totalAmount,
    serviceFee,
    periods,
    accountMonth,
    time,
    yimuInstalmentId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Instalment &&
          other.id == this.id &&
          other.billId == this.billId &&
          other.accountId == this.accountId &&
          other.totalAmount == this.totalAmount &&
          other.serviceFee == this.serviceFee &&
          other.periods == this.periods &&
          other.accountMonth == this.accountMonth &&
          other.time == this.time &&
          other.yimuInstalmentId == this.yimuInstalmentId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class InstalmentsCompanion extends UpdateCompanion<Instalment> {
  final Value<String> id;
  final Value<String> billId;
  final Value<String> accountId;
  final Value<int> totalAmount;
  final Value<int> serviceFee;
  final Value<int> periods;
  final Value<String?> accountMonth;
  final Value<int> time;
  final Value<int?> yimuInstalmentId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const InstalmentsCompanion({
    this.id = const Value.absent(),
    this.billId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.totalAmount = const Value.absent(),
    this.serviceFee = const Value.absent(),
    this.periods = const Value.absent(),
    this.accountMonth = const Value.absent(),
    this.time = const Value.absent(),
    this.yimuInstalmentId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstalmentsCompanion.insert({
    required String id,
    required String billId,
    required String accountId,
    required int totalAmount,
    this.serviceFee = const Value.absent(),
    required int periods,
    this.accountMonth = const Value.absent(),
    required int time,
    this.yimuInstalmentId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       billId = Value(billId),
       accountId = Value(accountId),
       totalAmount = Value(totalAmount),
       periods = Value(periods),
       time = Value(time),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Instalment> custom({
    Expression<String>? id,
    Expression<String>? billId,
    Expression<String>? accountId,
    Expression<int>? totalAmount,
    Expression<int>? serviceFee,
    Expression<int>? periods,
    Expression<String>? accountMonth,
    Expression<int>? time,
    Expression<int>? yimuInstalmentId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (billId != null) 'bill_id': billId,
      if (accountId != null) 'account_id': accountId,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (serviceFee != null) 'service_fee': serviceFee,
      if (periods != null) 'periods': periods,
      if (accountMonth != null) 'account_month': accountMonth,
      if (time != null) 'time': time,
      if (yimuInstalmentId != null) 'yimu_instalment_id': yimuInstalmentId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstalmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? billId,
    Value<String>? accountId,
    Value<int>? totalAmount,
    Value<int>? serviceFee,
    Value<int>? periods,
    Value<String?>? accountMonth,
    Value<int>? time,
    Value<int?>? yimuInstalmentId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return InstalmentsCompanion(
      id: id ?? this.id,
      billId: billId ?? this.billId,
      accountId: accountId ?? this.accountId,
      totalAmount: totalAmount ?? this.totalAmount,
      serviceFee: serviceFee ?? this.serviceFee,
      periods: periods ?? this.periods,
      accountMonth: accountMonth ?? this.accountMonth,
      time: time ?? this.time,
      yimuInstalmentId: yimuInstalmentId ?? this.yimuInstalmentId,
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
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (totalAmount.present) {
      map['total_amount'] = Variable<int>(totalAmount.value);
    }
    if (serviceFee.present) {
      map['service_fee'] = Variable<int>(serviceFee.value);
    }
    if (periods.present) {
      map['periods'] = Variable<int>(periods.value);
    }
    if (accountMonth.present) {
      map['account_month'] = Variable<String>(accountMonth.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (yimuInstalmentId.present) {
      map['yimu_instalment_id'] = Variable<int>(yimuInstalmentId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstalmentsCompanion(')
          ..write('id: $id, ')
          ..write('billId: $billId, ')
          ..write('accountId: $accountId, ')
          ..write('totalAmount: $totalAmount, ')
          ..write('serviceFee: $serviceFee, ')
          ..write('periods: $periods, ')
          ..write('accountMonth: $accountMonth, ')
          ..write('time: $time, ')
          ..write('yimuInstalmentId: $yimuInstalmentId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetsTable extends Budgets with TableInfo<$BudgetsTable, Budget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodTypeMeta = const VerificationMeta(
    'periodType',
  );
  @override
  late final GeneratedColumn<String> periodType = GeneratedColumn<String>(
    'period_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<int> startTime = GeneratedColumn<int>(
    'start_time',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<int> endTime = GeneratedColumn<int>(
    'end_time',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _yimuBudgetIdMeta = const VerificationMeta(
    'yimuBudgetId',
  );
  @override
  late final GeneratedColumn<int> yimuBudgetId = GeneratedColumn<int>(
    'yimu_budget_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    type,
    periodType,
    amount,
    startTime,
    endTime,
    enabled,
    yimuBudgetId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budgets';
  @override
  VerificationContext validateIntegrity(
    Insertable<Budget> instance, {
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
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('period_type')) {
      context.handle(
        _periodTypeMeta,
        periodType.isAcceptableOrUnknown(data['period_type']!, _periodTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_periodTypeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('yimu_budget_id')) {
      context.handle(
        _yimuBudgetIdMeta,
        yimuBudgetId.isAcceptableOrUnknown(
          data['yimu_budget_id']!,
          _yimuBudgetIdMeta,
        ),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Budget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Budget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      periodType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_time'],
      ),
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_time'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      yimuBudgetId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yimu_budget_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetsTable createAlias(String alias) {
    return $BudgetsTable(attachedDatabase, alias);
  }
}

class Budget extends DataClass implements Insertable<Budget> {
  final String id;
  final String name;
  final String? categoryId;
  final String type;
  final String periodType;
  final int amount;
  final int? startTime;
  final int? endTime;
  final bool enabled;
  final int? yimuBudgetId;
  final int createdAt;
  final int updatedAt;
  const Budget({
    required this.id,
    required this.name,
    this.categoryId,
    required this.type,
    required this.periodType,
    required this.amount,
    this.startTime,
    this.endTime,
    required this.enabled,
    this.yimuBudgetId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['type'] = Variable<String>(type);
    map['period_type'] = Variable<String>(periodType);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || startTime != null) {
      map['start_time'] = Variable<int>(startTime);
    }
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<int>(endTime);
    }
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || yimuBudgetId != null) {
      map['yimu_budget_id'] = Variable<int>(yimuBudgetId);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetsCompanion toCompanion(bool nullToAbsent) {
    return BudgetsCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      type: Value(type),
      periodType: Value(periodType),
      amount: Value(amount),
      startTime: startTime == null && nullToAbsent
          ? const Value.absent()
          : Value(startTime),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      enabled: Value(enabled),
      yimuBudgetId: yimuBudgetId == null && nullToAbsent
          ? const Value.absent()
          : Value(yimuBudgetId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Budget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Budget(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      type: serializer.fromJson<String>(json['type']),
      periodType: serializer.fromJson<String>(json['periodType']),
      amount: serializer.fromJson<int>(json['amount']),
      startTime: serializer.fromJson<int?>(json['startTime']),
      endTime: serializer.fromJson<int?>(json['endTime']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      yimuBudgetId: serializer.fromJson<int?>(json['yimuBudgetId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'type': serializer.toJson<String>(type),
      'periodType': serializer.toJson<String>(periodType),
      'amount': serializer.toJson<int>(amount),
      'startTime': serializer.toJson<int?>(startTime),
      'endTime': serializer.toJson<int?>(endTime),
      'enabled': serializer.toJson<bool>(enabled),
      'yimuBudgetId': serializer.toJson<int?>(yimuBudgetId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Budget copyWith({
    String? id,
    String? name,
    Value<String?> categoryId = const Value.absent(),
    String? type,
    String? periodType,
    int? amount,
    Value<int?> startTime = const Value.absent(),
    Value<int?> endTime = const Value.absent(),
    bool? enabled,
    Value<int?> yimuBudgetId = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => Budget(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    type: type ?? this.type,
    periodType: periodType ?? this.periodType,
    amount: amount ?? this.amount,
    startTime: startTime.present ? startTime.value : this.startTime,
    endTime: endTime.present ? endTime.value : this.endTime,
    enabled: enabled ?? this.enabled,
    yimuBudgetId: yimuBudgetId.present ? yimuBudgetId.value : this.yimuBudgetId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Budget copyWithCompanion(BudgetsCompanion data) {
    return Budget(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      type: data.type.present ? data.type.value : this.type,
      periodType: data.periodType.present
          ? data.periodType.value
          : this.periodType,
      amount: data.amount.present ? data.amount.value : this.amount,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      yimuBudgetId: data.yimuBudgetId.present
          ? data.yimuBudgetId.value
          : this.yimuBudgetId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Budget(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('periodType: $periodType, ')
          ..write('amount: $amount, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('enabled: $enabled, ')
          ..write('yimuBudgetId: $yimuBudgetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    categoryId,
    type,
    periodType,
    amount,
    startTime,
    endTime,
    enabled,
    yimuBudgetId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Budget &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.type == this.type &&
          other.periodType == this.periodType &&
          other.amount == this.amount &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.enabled == this.enabled &&
          other.yimuBudgetId == this.yimuBudgetId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BudgetsCompanion extends UpdateCompanion<Budget> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> categoryId;
  final Value<String> type;
  final Value<String> periodType;
  final Value<int> amount;
  final Value<int?> startTime;
  final Value<int?> endTime;
  final Value<bool> enabled;
  final Value<int?> yimuBudgetId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.type = const Value.absent(),
    this.periodType = const Value.absent(),
    this.amount = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.enabled = const Value.absent(),
    this.yimuBudgetId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetsCompanion.insert({
    required String id,
    required String name,
    this.categoryId = const Value.absent(),
    required String type,
    required String periodType,
    required int amount,
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.enabled = const Value.absent(),
    this.yimuBudgetId = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       periodType = Value(periodType),
       amount = Value(amount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Budget> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? type,
    Expression<String>? periodType,
    Expression<int>? amount,
    Expression<int>? startTime,
    Expression<int>? endTime,
    Expression<bool>? enabled,
    Expression<int>? yimuBudgetId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (type != null) 'type': type,
      if (periodType != null) 'period_type': periodType,
      if (amount != null) 'amount': amount,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (enabled != null) 'enabled': enabled,
      if (yimuBudgetId != null) 'yimu_budget_id': yimuBudgetId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? categoryId,
    Value<String>? type,
    Value<String>? periodType,
    Value<int>? amount,
    Value<int?>? startTime,
    Value<int?>? endTime,
    Value<bool>? enabled,
    Value<int?>? yimuBudgetId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      periodType: periodType ?? this.periodType,
      amount: amount ?? this.amount,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      enabled: enabled ?? this.enabled,
      yimuBudgetId: yimuBudgetId ?? this.yimuBudgetId,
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
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (periodType.present) {
      map['period_type'] = Variable<String>(periodType.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<int>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<int>(endTime.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (yimuBudgetId.present) {
      map['yimu_budget_id'] = Variable<int>(yimuBudgetId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('type: $type, ')
          ..write('periodType: $periodType, ')
          ..write('amount: $amount, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('enabled: $enabled, ')
          ..write('yimuBudgetId: $yimuBudgetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportMappingsTable extends ImportMappings
    with TableInfo<$ImportMappingsTable, ImportMapping> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportMappingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    provider,
    entityType,
    sourceId,
    targetId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_mappings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportMapping> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {provider, entityType, sourceId},
  ];
  @override
  ImportMapping map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportMapping(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ImportMappingsTable createAlias(String alias) {
    return $ImportMappingsTable(attachedDatabase, alias);
  }
}

class ImportMapping extends DataClass implements Insertable<ImportMapping> {
  final String id;
  final String provider;
  final String entityType;
  final String sourceId;
  final String targetId;
  final int createdAt;
  final int updatedAt;
  const ImportMapping({
    required this.id,
    required this.provider,
    required this.entityType,
    required this.sourceId,
    required this.targetId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['provider'] = Variable<String>(provider);
    map['entity_type'] = Variable<String>(entityType);
    map['source_id'] = Variable<String>(sourceId);
    map['target_id'] = Variable<String>(targetId);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ImportMappingsCompanion toCompanion(bool nullToAbsent) {
    return ImportMappingsCompanion(
      id: Value(id),
      provider: Value(provider),
      entityType: Value(entityType),
      sourceId: Value(sourceId),
      targetId: Value(targetId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ImportMapping.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportMapping(
      id: serializer.fromJson<String>(json['id']),
      provider: serializer.fromJson<String>(json['provider']),
      entityType: serializer.fromJson<String>(json['entityType']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      targetId: serializer.fromJson<String>(json['targetId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'provider': serializer.toJson<String>(provider),
      'entityType': serializer.toJson<String>(entityType),
      'sourceId': serializer.toJson<String>(sourceId),
      'targetId': serializer.toJson<String>(targetId),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ImportMapping copyWith({
    String? id,
    String? provider,
    String? entityType,
    String? sourceId,
    String? targetId,
    int? createdAt,
    int? updatedAt,
  }) => ImportMapping(
    id: id ?? this.id,
    provider: provider ?? this.provider,
    entityType: entityType ?? this.entityType,
    sourceId: sourceId ?? this.sourceId,
    targetId: targetId ?? this.targetId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ImportMapping copyWithCompanion(ImportMappingsCompanion data) {
    return ImportMapping(
      id: data.id.present ? data.id.value : this.id,
      provider: data.provider.present ? data.provider.value : this.provider,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportMapping(')
          ..write('id: $id, ')
          ..write('provider: $provider, ')
          ..write('entityType: $entityType, ')
          ..write('sourceId: $sourceId, ')
          ..write('targetId: $targetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    provider,
    entityType,
    sourceId,
    targetId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportMapping &&
          other.id == this.id &&
          other.provider == this.provider &&
          other.entityType == this.entityType &&
          other.sourceId == this.sourceId &&
          other.targetId == this.targetId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ImportMappingsCompanion extends UpdateCompanion<ImportMapping> {
  final Value<String> id;
  final Value<String> provider;
  final Value<String> entityType;
  final Value<String> sourceId;
  final Value<String> targetId;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ImportMappingsCompanion({
    this.id = const Value.absent(),
    this.provider = const Value.absent(),
    this.entityType = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.targetId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportMappingsCompanion.insert({
    required String id,
    required String provider,
    required String entityType,
    required String sourceId,
    required String targetId,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       provider = Value(provider),
       entityType = Value(entityType),
       sourceId = Value(sourceId),
       targetId = Value(targetId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ImportMapping> custom({
    Expression<String>? id,
    Expression<String>? provider,
    Expression<String>? entityType,
    Expression<String>? sourceId,
    Expression<String>? targetId,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (provider != null) 'provider': provider,
      if (entityType != null) 'entity_type': entityType,
      if (sourceId != null) 'source_id': sourceId,
      if (targetId != null) 'target_id': targetId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportMappingsCompanion copyWith({
    Value<String>? id,
    Value<String>? provider,
    Value<String>? entityType,
    Value<String>? sourceId,
    Value<String>? targetId,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ImportMappingsCompanion(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      entityType: entityType ?? this.entityType,
      sourceId: sourceId ?? this.sourceId,
      targetId: targetId ?? this.targetId,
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
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportMappingsCompanion(')
          ..write('id: $id, ')
          ..write('provider: $provider, ')
          ..write('entityType: $entityType, ')
          ..write('sourceId: $sourceId, ')
          ..write('targetId: $targetId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $YearReportsTable extends YearReports
    with TableInfo<$YearReportsTable, YearReport> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $YearReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _incomeMeta = const VerificationMeta('income');
  @override
  late final GeneratedColumn<int> income = GeneratedColumn<int>(
    'income',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expenseMeta = const VerificationMeta(
    'expense',
  );
  @override
  late final GeneratedColumn<int> expense = GeneratedColumn<int>(
    'expense',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adjustNetMeta = const VerificationMeta(
    'adjustNet',
  );
  @override
  late final GeneratedColumn<int> adjustNet = GeneratedColumn<int>(
    'adjust_net',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startAssetsMeta = const VerificationMeta(
    'startAssets',
  );
  @override
  late final GeneratedColumn<int> startAssets = GeneratedColumn<int>(
    'start_assets',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAssetsMeta = const VerificationMeta(
    'endAssets',
  );
  @override
  late final GeneratedColumn<int> endAssets = GeneratedColumn<int>(
    'end_assets',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billCountMeta = const VerificationMeta(
    'billCount',
  );
  @override
  late final GeneratedColumn<int> billCount = GeneratedColumn<int>(
    'bill_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adjustCountMeta = const VerificationMeta(
    'adjustCount',
  );
  @override
  late final GeneratedColumn<int> adjustCount = GeneratedColumn<int>(
    'adjust_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasAssetBaselineMeta = const VerificationMeta(
    'hasAssetBaseline',
  );
  @override
  late final GeneratedColumn<bool> hasAssetBaseline = GeneratedColumn<bool>(
    'has_asset_baseline',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_asset_baseline" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sourceSigMeta = const VerificationMeta(
    'sourceSig',
  );
  @override
  late final GeneratedColumn<String> sourceSig = GeneratedColumn<String>(
    'source_sig',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _computedAtMeta = const VerificationMeta(
    'computedAt',
  );
  @override
  late final GeneratedColumn<int> computedAt = GeneratedColumn<int>(
    'computed_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    year,
    income,
    expense,
    adjustNet,
    startAssets,
    endAssets,
    billCount,
    adjustCount,
    hasAssetBaseline,
    sourceSig,
    computedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'year_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<YearReport> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('income')) {
      context.handle(
        _incomeMeta,
        income.isAcceptableOrUnknown(data['income']!, _incomeMeta),
      );
    } else if (isInserting) {
      context.missing(_incomeMeta);
    }
    if (data.containsKey('expense')) {
      context.handle(
        _expenseMeta,
        expense.isAcceptableOrUnknown(data['expense']!, _expenseMeta),
      );
    } else if (isInserting) {
      context.missing(_expenseMeta);
    }
    if (data.containsKey('adjust_net')) {
      context.handle(
        _adjustNetMeta,
        adjustNet.isAcceptableOrUnknown(data['adjust_net']!, _adjustNetMeta),
      );
    } else if (isInserting) {
      context.missing(_adjustNetMeta);
    }
    if (data.containsKey('start_assets')) {
      context.handle(
        _startAssetsMeta,
        startAssets.isAcceptableOrUnknown(
          data['start_assets']!,
          _startAssetsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startAssetsMeta);
    }
    if (data.containsKey('end_assets')) {
      context.handle(
        _endAssetsMeta,
        endAssets.isAcceptableOrUnknown(data['end_assets']!, _endAssetsMeta),
      );
    } else if (isInserting) {
      context.missing(_endAssetsMeta);
    }
    if (data.containsKey('bill_count')) {
      context.handle(
        _billCountMeta,
        billCount.isAcceptableOrUnknown(data['bill_count']!, _billCountMeta),
      );
    } else if (isInserting) {
      context.missing(_billCountMeta);
    }
    if (data.containsKey('adjust_count')) {
      context.handle(
        _adjustCountMeta,
        adjustCount.isAcceptableOrUnknown(
          data['adjust_count']!,
          _adjustCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_adjustCountMeta);
    }
    if (data.containsKey('has_asset_baseline')) {
      context.handle(
        _hasAssetBaselineMeta,
        hasAssetBaseline.isAcceptableOrUnknown(
          data['has_asset_baseline']!,
          _hasAssetBaselineMeta,
        ),
      );
    }
    if (data.containsKey('source_sig')) {
      context.handle(
        _sourceSigMeta,
        sourceSig.isAcceptableOrUnknown(data['source_sig']!, _sourceSigMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceSigMeta);
    }
    if (data.containsKey('computed_at')) {
      context.handle(
        _computedAtMeta,
        computedAt.isAcceptableOrUnknown(data['computed_at']!, _computedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_computedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {year};
  @override
  YearReport map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return YearReport(
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      income: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}income'],
      )!,
      expense: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expense'],
      )!,
      adjustNet: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}adjust_net'],
      )!,
      startAssets: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_assets'],
      )!,
      endAssets: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_assets'],
      )!,
      billCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bill_count'],
      )!,
      adjustCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}adjust_count'],
      )!,
      hasAssetBaseline: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_asset_baseline'],
      )!,
      sourceSig: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_sig'],
      )!,
      computedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}computed_at'],
      )!,
    );
  }

  @override
  $YearReportsTable createAlias(String alias) {
    return $YearReportsTable(attachedDatabase, alias);
  }
}

class YearReport extends DataClass implements Insertable<YearReport> {
  /// 公历年（本地时区）
  final int year;

  /// 记录收入（不含调账、不含「不计入收支」账单）
  final int income;

  /// 记录支出（同上口径）
  final int expense;

  /// 调账净额（收入调账 − 支出调账；负值表示手动调低）
  final int adjustNet;

  /// 年初资产（上年 12/31 24:00 = 本年 1/1 00:00 时点；无基准时为 0）
  final int startAssets;

  /// 年末资产
  final int endAssets;

  /// 该年常规记账条数
  final int billCount;

  /// 该年调账次数
  final int adjustCount;

  /// 期初/期末是否都有可用快照基准；false 时资产变动分区降级展示
  final bool hasAssetBaseline;

  /// 重算时的全库账单指纹 `"count:maxUpdatedAt"`，与当前不一致则整年重算
  final String sourceSig;
  final int computedAt;
  const YearReport({
    required this.year,
    required this.income,
    required this.expense,
    required this.adjustNet,
    required this.startAssets,
    required this.endAssets,
    required this.billCount,
    required this.adjustCount,
    required this.hasAssetBaseline,
    required this.sourceSig,
    required this.computedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['year'] = Variable<int>(year);
    map['income'] = Variable<int>(income);
    map['expense'] = Variable<int>(expense);
    map['adjust_net'] = Variable<int>(adjustNet);
    map['start_assets'] = Variable<int>(startAssets);
    map['end_assets'] = Variable<int>(endAssets);
    map['bill_count'] = Variable<int>(billCount);
    map['adjust_count'] = Variable<int>(adjustCount);
    map['has_asset_baseline'] = Variable<bool>(hasAssetBaseline);
    map['source_sig'] = Variable<String>(sourceSig);
    map['computed_at'] = Variable<int>(computedAt);
    return map;
  }

  YearReportsCompanion toCompanion(bool nullToAbsent) {
    return YearReportsCompanion(
      year: Value(year),
      income: Value(income),
      expense: Value(expense),
      adjustNet: Value(adjustNet),
      startAssets: Value(startAssets),
      endAssets: Value(endAssets),
      billCount: Value(billCount),
      adjustCount: Value(adjustCount),
      hasAssetBaseline: Value(hasAssetBaseline),
      sourceSig: Value(sourceSig),
      computedAt: Value(computedAt),
    );
  }

  factory YearReport.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return YearReport(
      year: serializer.fromJson<int>(json['year']),
      income: serializer.fromJson<int>(json['income']),
      expense: serializer.fromJson<int>(json['expense']),
      adjustNet: serializer.fromJson<int>(json['adjustNet']),
      startAssets: serializer.fromJson<int>(json['startAssets']),
      endAssets: serializer.fromJson<int>(json['endAssets']),
      billCount: serializer.fromJson<int>(json['billCount']),
      adjustCount: serializer.fromJson<int>(json['adjustCount']),
      hasAssetBaseline: serializer.fromJson<bool>(json['hasAssetBaseline']),
      sourceSig: serializer.fromJson<String>(json['sourceSig']),
      computedAt: serializer.fromJson<int>(json['computedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'year': serializer.toJson<int>(year),
      'income': serializer.toJson<int>(income),
      'expense': serializer.toJson<int>(expense),
      'adjustNet': serializer.toJson<int>(adjustNet),
      'startAssets': serializer.toJson<int>(startAssets),
      'endAssets': serializer.toJson<int>(endAssets),
      'billCount': serializer.toJson<int>(billCount),
      'adjustCount': serializer.toJson<int>(adjustCount),
      'hasAssetBaseline': serializer.toJson<bool>(hasAssetBaseline),
      'sourceSig': serializer.toJson<String>(sourceSig),
      'computedAt': serializer.toJson<int>(computedAt),
    };
  }

  YearReport copyWith({
    int? year,
    int? income,
    int? expense,
    int? adjustNet,
    int? startAssets,
    int? endAssets,
    int? billCount,
    int? adjustCount,
    bool? hasAssetBaseline,
    String? sourceSig,
    int? computedAt,
  }) => YearReport(
    year: year ?? this.year,
    income: income ?? this.income,
    expense: expense ?? this.expense,
    adjustNet: adjustNet ?? this.adjustNet,
    startAssets: startAssets ?? this.startAssets,
    endAssets: endAssets ?? this.endAssets,
    billCount: billCount ?? this.billCount,
    adjustCount: adjustCount ?? this.adjustCount,
    hasAssetBaseline: hasAssetBaseline ?? this.hasAssetBaseline,
    sourceSig: sourceSig ?? this.sourceSig,
    computedAt: computedAt ?? this.computedAt,
  );
  YearReport copyWithCompanion(YearReportsCompanion data) {
    return YearReport(
      year: data.year.present ? data.year.value : this.year,
      income: data.income.present ? data.income.value : this.income,
      expense: data.expense.present ? data.expense.value : this.expense,
      adjustNet: data.adjustNet.present ? data.adjustNet.value : this.adjustNet,
      startAssets: data.startAssets.present
          ? data.startAssets.value
          : this.startAssets,
      endAssets: data.endAssets.present ? data.endAssets.value : this.endAssets,
      billCount: data.billCount.present ? data.billCount.value : this.billCount,
      adjustCount: data.adjustCount.present
          ? data.adjustCount.value
          : this.adjustCount,
      hasAssetBaseline: data.hasAssetBaseline.present
          ? data.hasAssetBaseline.value
          : this.hasAssetBaseline,
      sourceSig: data.sourceSig.present ? data.sourceSig.value : this.sourceSig,
      computedAt: data.computedAt.present
          ? data.computedAt.value
          : this.computedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('YearReport(')
          ..write('year: $year, ')
          ..write('income: $income, ')
          ..write('expense: $expense, ')
          ..write('adjustNet: $adjustNet, ')
          ..write('startAssets: $startAssets, ')
          ..write('endAssets: $endAssets, ')
          ..write('billCount: $billCount, ')
          ..write('adjustCount: $adjustCount, ')
          ..write('hasAssetBaseline: $hasAssetBaseline, ')
          ..write('sourceSig: $sourceSig, ')
          ..write('computedAt: $computedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    year,
    income,
    expense,
    adjustNet,
    startAssets,
    endAssets,
    billCount,
    adjustCount,
    hasAssetBaseline,
    sourceSig,
    computedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is YearReport &&
          other.year == this.year &&
          other.income == this.income &&
          other.expense == this.expense &&
          other.adjustNet == this.adjustNet &&
          other.startAssets == this.startAssets &&
          other.endAssets == this.endAssets &&
          other.billCount == this.billCount &&
          other.adjustCount == this.adjustCount &&
          other.hasAssetBaseline == this.hasAssetBaseline &&
          other.sourceSig == this.sourceSig &&
          other.computedAt == this.computedAt);
}

class YearReportsCompanion extends UpdateCompanion<YearReport> {
  final Value<int> year;
  final Value<int> income;
  final Value<int> expense;
  final Value<int> adjustNet;
  final Value<int> startAssets;
  final Value<int> endAssets;
  final Value<int> billCount;
  final Value<int> adjustCount;
  final Value<bool> hasAssetBaseline;
  final Value<String> sourceSig;
  final Value<int> computedAt;
  const YearReportsCompanion({
    this.year = const Value.absent(),
    this.income = const Value.absent(),
    this.expense = const Value.absent(),
    this.adjustNet = const Value.absent(),
    this.startAssets = const Value.absent(),
    this.endAssets = const Value.absent(),
    this.billCount = const Value.absent(),
    this.adjustCount = const Value.absent(),
    this.hasAssetBaseline = const Value.absent(),
    this.sourceSig = const Value.absent(),
    this.computedAt = const Value.absent(),
  });
  YearReportsCompanion.insert({
    this.year = const Value.absent(),
    required int income,
    required int expense,
    required int adjustNet,
    required int startAssets,
    required int endAssets,
    required int billCount,
    required int adjustCount,
    this.hasAssetBaseline = const Value.absent(),
    required String sourceSig,
    required int computedAt,
  }) : income = Value(income),
       expense = Value(expense),
       adjustNet = Value(adjustNet),
       startAssets = Value(startAssets),
       endAssets = Value(endAssets),
       billCount = Value(billCount),
       adjustCount = Value(adjustCount),
       sourceSig = Value(sourceSig),
       computedAt = Value(computedAt);
  static Insertable<YearReport> custom({
    Expression<int>? year,
    Expression<int>? income,
    Expression<int>? expense,
    Expression<int>? adjustNet,
    Expression<int>? startAssets,
    Expression<int>? endAssets,
    Expression<int>? billCount,
    Expression<int>? adjustCount,
    Expression<bool>? hasAssetBaseline,
    Expression<String>? sourceSig,
    Expression<int>? computedAt,
  }) {
    return RawValuesInsertable({
      if (year != null) 'year': year,
      if (income != null) 'income': income,
      if (expense != null) 'expense': expense,
      if (adjustNet != null) 'adjust_net': adjustNet,
      if (startAssets != null) 'start_assets': startAssets,
      if (endAssets != null) 'end_assets': endAssets,
      if (billCount != null) 'bill_count': billCount,
      if (adjustCount != null) 'adjust_count': adjustCount,
      if (hasAssetBaseline != null) 'has_asset_baseline': hasAssetBaseline,
      if (sourceSig != null) 'source_sig': sourceSig,
      if (computedAt != null) 'computed_at': computedAt,
    });
  }

  YearReportsCompanion copyWith({
    Value<int>? year,
    Value<int>? income,
    Value<int>? expense,
    Value<int>? adjustNet,
    Value<int>? startAssets,
    Value<int>? endAssets,
    Value<int>? billCount,
    Value<int>? adjustCount,
    Value<bool>? hasAssetBaseline,
    Value<String>? sourceSig,
    Value<int>? computedAt,
  }) {
    return YearReportsCompanion(
      year: year ?? this.year,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      adjustNet: adjustNet ?? this.adjustNet,
      startAssets: startAssets ?? this.startAssets,
      endAssets: endAssets ?? this.endAssets,
      billCount: billCount ?? this.billCount,
      adjustCount: adjustCount ?? this.adjustCount,
      hasAssetBaseline: hasAssetBaseline ?? this.hasAssetBaseline,
      sourceSig: sourceSig ?? this.sourceSig,
      computedAt: computedAt ?? this.computedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (income.present) {
      map['income'] = Variable<int>(income.value);
    }
    if (expense.present) {
      map['expense'] = Variable<int>(expense.value);
    }
    if (adjustNet.present) {
      map['adjust_net'] = Variable<int>(adjustNet.value);
    }
    if (startAssets.present) {
      map['start_assets'] = Variable<int>(startAssets.value);
    }
    if (endAssets.present) {
      map['end_assets'] = Variable<int>(endAssets.value);
    }
    if (billCount.present) {
      map['bill_count'] = Variable<int>(billCount.value);
    }
    if (adjustCount.present) {
      map['adjust_count'] = Variable<int>(adjustCount.value);
    }
    if (hasAssetBaseline.present) {
      map['has_asset_baseline'] = Variable<bool>(hasAssetBaseline.value);
    }
    if (sourceSig.present) {
      map['source_sig'] = Variable<String>(sourceSig.value);
    }
    if (computedAt.present) {
      map['computed_at'] = Variable<int>(computedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('YearReportsCompanion(')
          ..write('year: $year, ')
          ..write('income: $income, ')
          ..write('expense: $expense, ')
          ..write('adjustNet: $adjustNet, ')
          ..write('startAssets: $startAssets, ')
          ..write('endAssets: $endAssets, ')
          ..write('billCount: $billCount, ')
          ..write('adjustCount: $adjustCount, ')
          ..write('hasAssetBaseline: $hasAssetBaseline, ')
          ..write('sourceSig: $sourceSig, ')
          ..write('computedAt: $computedAt')
          ..write(')'))
        .toString();
  }
}

class $AutoCaptureDraftsTable extends AutoCaptureDrafts
    with TableInfo<$AutoCaptureDraftsTable, AutoCaptureDraft> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AutoCaptureDraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAppMeta = const VerificationMeta(
    'sourceApp',
  );
  @override
  late final GeneratedColumn<String> sourceApp = GeneratedColumn<String>(
    'source_app',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appLabelMeta = const VerificationMeta(
    'appLabel',
  );
  @override
  late final GeneratedColumn<String> appLabel = GeneratedColumn<String>(
    'app_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<int> time = GeneratedColumn<int>(
    'time',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _txIdMeta = const VerificationMeta('txId');
  @override
  late final GeneratedColumn<String> txId = GeneratedColumn<String>(
    'tx_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _suggestedCategoryNameMeta =
      const VerificationMeta('suggestedCategoryName');
  @override
  late final GeneratedColumn<String> suggestedCategoryName =
      GeneratedColumn<String>(
        'suggested_category_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _suggestedCategoryScoreMeta =
      const VerificationMeta('suggestedCategoryScore');
  @override
  late final GeneratedColumn<int> suggestedCategoryScore = GeneratedColumn<int>(
    'suggested_category_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _paymentHintMeta = const VerificationMeta(
    'paymentHint',
  );
  @override
  late final GeneratedColumn<String> paymentHint = GeneratedColumn<String>(
    'payment_hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawTextMeta = const VerificationMeta(
    'rawText',
  );
  @override
  late final GeneratedColumn<String> rawText = GeneratedColumn<String>(
    'raw_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<int> confidence = GeneratedColumn<int>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _missingFieldsMeta = const VerificationMeta(
    'missingFields',
  );
  @override
  late final GeneratedColumn<String> missingFields = GeneratedColumn<String>(
    'missing_fields',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureStatusMeta = const VerificationMeta(
    'captureStatus',
  );
  @override
  late final GeneratedColumn<String> captureStatus = GeneratedColumn<String>(
    'capture_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ok'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mergedFromMeta = const VerificationMeta(
    'mergedFrom',
  );
  @override
  late final GeneratedColumn<String> mergedFrom = GeneratedColumn<String>(
    'merged_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    fingerprint,
    sourceType,
    sourceApp,
    appLabel,
    amount,
    merchant,
    time,
    type,
    txId,
    note,
    suggestedCategoryName,
    suggestedCategoryScore,
    paymentHint,
    rawText,
    confidence,
    missingFields,
    captureStatus,
    status,
    billId,
    capturedAt,
    mergedFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'auto_capture_drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AutoCaptureDraft> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('source_app')) {
      context.handle(
        _sourceAppMeta,
        sourceApp.isAcceptableOrUnknown(data['source_app']!, _sourceAppMeta),
      );
    }
    if (data.containsKey('app_label')) {
      context.handle(
        _appLabelMeta,
        appLabel.isAcceptableOrUnknown(data['app_label']!, _appLabelMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('time')) {
      context.handle(
        _timeMeta,
        time.isAcceptableOrUnknown(data['time']!, _timeMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    if (data.containsKey('tx_id')) {
      context.handle(
        _txIdMeta,
        txId.isAcceptableOrUnknown(data['tx_id']!, _txIdMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('suggested_category_name')) {
      context.handle(
        _suggestedCategoryNameMeta,
        suggestedCategoryName.isAcceptableOrUnknown(
          data['suggested_category_name']!,
          _suggestedCategoryNameMeta,
        ),
      );
    }
    if (data.containsKey('suggested_category_score')) {
      context.handle(
        _suggestedCategoryScoreMeta,
        suggestedCategoryScore.isAcceptableOrUnknown(
          data['suggested_category_score']!,
          _suggestedCategoryScoreMeta,
        ),
      );
    }
    if (data.containsKey('payment_hint')) {
      context.handle(
        _paymentHintMeta,
        paymentHint.isAcceptableOrUnknown(
          data['payment_hint']!,
          _paymentHintMeta,
        ),
      );
    }
    if (data.containsKey('raw_text')) {
      context.handle(
        _rawTextMeta,
        rawText.isAcceptableOrUnknown(data['raw_text']!, _rawTextMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('missing_fields')) {
      context.handle(
        _missingFieldsMeta,
        missingFields.isAcceptableOrUnknown(
          data['missing_fields']!,
          _missingFieldsMeta,
        ),
      );
    }
    if (data.containsKey('capture_status')) {
      context.handle(
        _captureStatusMeta,
        captureStatus.isAcceptableOrUnknown(
          data['capture_status']!,
          _captureStatusMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('merged_from')) {
      context.handle(
        _mergedFromMeta,
        mergedFrom.isAcceptableOrUnknown(data['merged_from']!, _mergedFromMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {fingerprint},
  ];
  @override
  AutoCaptureDraft map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AutoCaptureDraft(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      sourceApp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_app'],
      ),
      appLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_label'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      ),
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      ),
      time: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      txId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tx_id'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      suggestedCategoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggested_category_name'],
      ),
      suggestedCategoryScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}suggested_category_score'],
      )!,
      paymentHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_hint'],
      ),
      rawText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_text'],
      ),
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confidence'],
      )!,
      missingFields: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}missing_fields'],
      ),
      captureStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_status'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      ),
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
      )!,
      mergedFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merged_from'],
      ),
    );
  }

  @override
  $AutoCaptureDraftsTable createAlias(String alias) {
    return $AutoCaptureDraftsTable(attachedDatabase, alias);
  }
}

class AutoCaptureDraft extends DataClass
    implements Insertable<AutoCaptureDraft> {
  final String id;

  /// 去重指纹：有单号 `tx:<app>:<单号>`，否则 `fp:<app>:<金额>:<商户>:<分钟>:<类型>`。
  final String fingerprint;

  /// 采集来源：accessibility / notification / ocr / manual。
  final String sourceType;

  /// 来源应用包名（如 com.tencent.mm）。
  final String? sourceApp;

  /// 来源应用展示名（微信 / 支付宝）。
  final String? appLabel;
  final int? amount;
  final String? merchant;
  final int? time;

  /// expense / income / refund / unknown
  final String type;

  /// 交易单号（有则去重优先级最高）。
  final String? txId;

  /// 页面备注/转账附言（如「转账」或用户识别的订单备注）。
  final String? note;

  /// 规则近似匹配的建议分类名（只是建议，不自动入账）。
  final String? suggestedCategoryName;

  /// 建议分数 0-100，低置信度则不写入建议名。
  final int suggestedCategoryScore;

  /// 推断出的付款方式（支付宝 / 微信 / 花呗 / 余额宝 / XX银行）。
  /// null = 没识别出来，确认入账时回落到用户默认付款账户。
  final String? paymentHint;

  /// 原始识别文本（用于人工核对；截断存储，可关）。
  final String? rawText;

  /// 识别置信度 0-100。
  final int confidence;

  /// 缺失字段 JSON 数组，如 ["merchant","time"]。
  final String? missingFields;

  /// 采集状态（见 AutoCaptureStatus）：ok / nodes_unreadable / secure_window /
  /// ocr_skipped 等，用于状态页与命中率统计。
  final String captureStatus;

  /// pending / confirmed / ignored / duplicate
  final String status;

  /// 确认入账后的账单 id。
  final String? billId;
  final int capturedAt;

  /// 参与合并的来源 JSON（如 ["accessibility","notification"]）。
  final String? mergedFrom;
  const AutoCaptureDraft({
    required this.id,
    required this.fingerprint,
    required this.sourceType,
    this.sourceApp,
    this.appLabel,
    this.amount,
    this.merchant,
    this.time,
    required this.type,
    this.txId,
    this.note,
    this.suggestedCategoryName,
    required this.suggestedCategoryScore,
    this.paymentHint,
    this.rawText,
    required this.confidence,
    this.missingFields,
    required this.captureStatus,
    required this.status,
    this.billId,
    required this.capturedAt,
    this.mergedFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['fingerprint'] = Variable<String>(fingerprint);
    map['source_type'] = Variable<String>(sourceType);
    if (!nullToAbsent || sourceApp != null) {
      map['source_app'] = Variable<String>(sourceApp);
    }
    if (!nullToAbsent || appLabel != null) {
      map['app_label'] = Variable<String>(appLabel);
    }
    if (!nullToAbsent || amount != null) {
      map['amount'] = Variable<int>(amount);
    }
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<int>(time);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || txId != null) {
      map['tx_id'] = Variable<String>(txId);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || suggestedCategoryName != null) {
      map['suggested_category_name'] = Variable<String>(suggestedCategoryName);
    }
    map['suggested_category_score'] = Variable<int>(suggestedCategoryScore);
    if (!nullToAbsent || paymentHint != null) {
      map['payment_hint'] = Variable<String>(paymentHint);
    }
    if (!nullToAbsent || rawText != null) {
      map['raw_text'] = Variable<String>(rawText);
    }
    map['confidence'] = Variable<int>(confidence);
    if (!nullToAbsent || missingFields != null) {
      map['missing_fields'] = Variable<String>(missingFields);
    }
    map['capture_status'] = Variable<String>(captureStatus);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<String>(billId);
    }
    map['captured_at'] = Variable<int>(capturedAt);
    if (!nullToAbsent || mergedFrom != null) {
      map['merged_from'] = Variable<String>(mergedFrom);
    }
    return map;
  }

  AutoCaptureDraftsCompanion toCompanion(bool nullToAbsent) {
    return AutoCaptureDraftsCompanion(
      id: Value(id),
      fingerprint: Value(fingerprint),
      sourceType: Value(sourceType),
      sourceApp: sourceApp == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceApp),
      appLabel: appLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(appLabel),
      amount: amount == null && nullToAbsent
          ? const Value.absent()
          : Value(amount),
      merchant: merchant == null && nullToAbsent
          ? const Value.absent()
          : Value(merchant),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      type: Value(type),
      txId: txId == null && nullToAbsent ? const Value.absent() : Value(txId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      suggestedCategoryName: suggestedCategoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(suggestedCategoryName),
      suggestedCategoryScore: Value(suggestedCategoryScore),
      paymentHint: paymentHint == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentHint),
      rawText: rawText == null && nullToAbsent
          ? const Value.absent()
          : Value(rawText),
      confidence: Value(confidence),
      missingFields: missingFields == null && nullToAbsent
          ? const Value.absent()
          : Value(missingFields),
      captureStatus: Value(captureStatus),
      status: Value(status),
      billId: billId == null && nullToAbsent
          ? const Value.absent()
          : Value(billId),
      capturedAt: Value(capturedAt),
      mergedFrom: mergedFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(mergedFrom),
    );
  }

  factory AutoCaptureDraft.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AutoCaptureDraft(
      id: serializer.fromJson<String>(json['id']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      sourceApp: serializer.fromJson<String?>(json['sourceApp']),
      appLabel: serializer.fromJson<String?>(json['appLabel']),
      amount: serializer.fromJson<int?>(json['amount']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      time: serializer.fromJson<int?>(json['time']),
      type: serializer.fromJson<String>(json['type']),
      txId: serializer.fromJson<String?>(json['txId']),
      note: serializer.fromJson<String?>(json['note']),
      suggestedCategoryName: serializer.fromJson<String?>(
        json['suggestedCategoryName'],
      ),
      suggestedCategoryScore: serializer.fromJson<int>(
        json['suggestedCategoryScore'],
      ),
      paymentHint: serializer.fromJson<String?>(json['paymentHint']),
      rawText: serializer.fromJson<String?>(json['rawText']),
      confidence: serializer.fromJson<int>(json['confidence']),
      missingFields: serializer.fromJson<String?>(json['missingFields']),
      captureStatus: serializer.fromJson<String>(json['captureStatus']),
      status: serializer.fromJson<String>(json['status']),
      billId: serializer.fromJson<String?>(json['billId']),
      capturedAt: serializer.fromJson<int>(json['capturedAt']),
      mergedFrom: serializer.fromJson<String?>(json['mergedFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'sourceType': serializer.toJson<String>(sourceType),
      'sourceApp': serializer.toJson<String?>(sourceApp),
      'appLabel': serializer.toJson<String?>(appLabel),
      'amount': serializer.toJson<int?>(amount),
      'merchant': serializer.toJson<String?>(merchant),
      'time': serializer.toJson<int?>(time),
      'type': serializer.toJson<String>(type),
      'txId': serializer.toJson<String?>(txId),
      'note': serializer.toJson<String?>(note),
      'suggestedCategoryName': serializer.toJson<String?>(
        suggestedCategoryName,
      ),
      'suggestedCategoryScore': serializer.toJson<int>(suggestedCategoryScore),
      'paymentHint': serializer.toJson<String?>(paymentHint),
      'rawText': serializer.toJson<String?>(rawText),
      'confidence': serializer.toJson<int>(confidence),
      'missingFields': serializer.toJson<String?>(missingFields),
      'captureStatus': serializer.toJson<String>(captureStatus),
      'status': serializer.toJson<String>(status),
      'billId': serializer.toJson<String?>(billId),
      'capturedAt': serializer.toJson<int>(capturedAt),
      'mergedFrom': serializer.toJson<String?>(mergedFrom),
    };
  }

  AutoCaptureDraft copyWith({
    String? id,
    String? fingerprint,
    String? sourceType,
    Value<String?> sourceApp = const Value.absent(),
    Value<String?> appLabel = const Value.absent(),
    Value<int?> amount = const Value.absent(),
    Value<String?> merchant = const Value.absent(),
    Value<int?> time = const Value.absent(),
    String? type,
    Value<String?> txId = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> suggestedCategoryName = const Value.absent(),
    int? suggestedCategoryScore,
    Value<String?> paymentHint = const Value.absent(),
    Value<String?> rawText = const Value.absent(),
    int? confidence,
    Value<String?> missingFields = const Value.absent(),
    String? captureStatus,
    String? status,
    Value<String?> billId = const Value.absent(),
    int? capturedAt,
    Value<String?> mergedFrom = const Value.absent(),
  }) => AutoCaptureDraft(
    id: id ?? this.id,
    fingerprint: fingerprint ?? this.fingerprint,
    sourceType: sourceType ?? this.sourceType,
    sourceApp: sourceApp.present ? sourceApp.value : this.sourceApp,
    appLabel: appLabel.present ? appLabel.value : this.appLabel,
    amount: amount.present ? amount.value : this.amount,
    merchant: merchant.present ? merchant.value : this.merchant,
    time: time.present ? time.value : this.time,
    type: type ?? this.type,
    txId: txId.present ? txId.value : this.txId,
    note: note.present ? note.value : this.note,
    suggestedCategoryName: suggestedCategoryName.present
        ? suggestedCategoryName.value
        : this.suggestedCategoryName,
    suggestedCategoryScore:
        suggestedCategoryScore ?? this.suggestedCategoryScore,
    paymentHint: paymentHint.present ? paymentHint.value : this.paymentHint,
    rawText: rawText.present ? rawText.value : this.rawText,
    confidence: confidence ?? this.confidence,
    missingFields: missingFields.present
        ? missingFields.value
        : this.missingFields,
    captureStatus: captureStatus ?? this.captureStatus,
    status: status ?? this.status,
    billId: billId.present ? billId.value : this.billId,
    capturedAt: capturedAt ?? this.capturedAt,
    mergedFrom: mergedFrom.present ? mergedFrom.value : this.mergedFrom,
  );
  AutoCaptureDraft copyWithCompanion(AutoCaptureDraftsCompanion data) {
    return AutoCaptureDraft(
      id: data.id.present ? data.id.value : this.id,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      sourceApp: data.sourceApp.present ? data.sourceApp.value : this.sourceApp,
      appLabel: data.appLabel.present ? data.appLabel.value : this.appLabel,
      amount: data.amount.present ? data.amount.value : this.amount,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      time: data.time.present ? data.time.value : this.time,
      type: data.type.present ? data.type.value : this.type,
      txId: data.txId.present ? data.txId.value : this.txId,
      note: data.note.present ? data.note.value : this.note,
      suggestedCategoryName: data.suggestedCategoryName.present
          ? data.suggestedCategoryName.value
          : this.suggestedCategoryName,
      suggestedCategoryScore: data.suggestedCategoryScore.present
          ? data.suggestedCategoryScore.value
          : this.suggestedCategoryScore,
      paymentHint: data.paymentHint.present
          ? data.paymentHint.value
          : this.paymentHint,
      rawText: data.rawText.present ? data.rawText.value : this.rawText,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      missingFields: data.missingFields.present
          ? data.missingFields.value
          : this.missingFields,
      captureStatus: data.captureStatus.present
          ? data.captureStatus.value
          : this.captureStatus,
      status: data.status.present ? data.status.value : this.status,
      billId: data.billId.present ? data.billId.value : this.billId,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      mergedFrom: data.mergedFrom.present
          ? data.mergedFrom.value
          : this.mergedFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AutoCaptureDraft(')
          ..write('id: $id, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceApp: $sourceApp, ')
          ..write('appLabel: $appLabel, ')
          ..write('amount: $amount, ')
          ..write('merchant: $merchant, ')
          ..write('time: $time, ')
          ..write('type: $type, ')
          ..write('txId: $txId, ')
          ..write('note: $note, ')
          ..write('suggestedCategoryName: $suggestedCategoryName, ')
          ..write('suggestedCategoryScore: $suggestedCategoryScore, ')
          ..write('paymentHint: $paymentHint, ')
          ..write('rawText: $rawText, ')
          ..write('confidence: $confidence, ')
          ..write('missingFields: $missingFields, ')
          ..write('captureStatus: $captureStatus, ')
          ..write('status: $status, ')
          ..write('billId: $billId, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('mergedFrom: $mergedFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    fingerprint,
    sourceType,
    sourceApp,
    appLabel,
    amount,
    merchant,
    time,
    type,
    txId,
    note,
    suggestedCategoryName,
    suggestedCategoryScore,
    paymentHint,
    rawText,
    confidence,
    missingFields,
    captureStatus,
    status,
    billId,
    capturedAt,
    mergedFrom,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AutoCaptureDraft &&
          other.id == this.id &&
          other.fingerprint == this.fingerprint &&
          other.sourceType == this.sourceType &&
          other.sourceApp == this.sourceApp &&
          other.appLabel == this.appLabel &&
          other.amount == this.amount &&
          other.merchant == this.merchant &&
          other.time == this.time &&
          other.type == this.type &&
          other.txId == this.txId &&
          other.note == this.note &&
          other.suggestedCategoryName == this.suggestedCategoryName &&
          other.suggestedCategoryScore == this.suggestedCategoryScore &&
          other.paymentHint == this.paymentHint &&
          other.rawText == this.rawText &&
          other.confidence == this.confidence &&
          other.missingFields == this.missingFields &&
          other.captureStatus == this.captureStatus &&
          other.status == this.status &&
          other.billId == this.billId &&
          other.capturedAt == this.capturedAt &&
          other.mergedFrom == this.mergedFrom);
}

class AutoCaptureDraftsCompanion extends UpdateCompanion<AutoCaptureDraft> {
  final Value<String> id;
  final Value<String> fingerprint;
  final Value<String> sourceType;
  final Value<String?> sourceApp;
  final Value<String?> appLabel;
  final Value<int?> amount;
  final Value<String?> merchant;
  final Value<int?> time;
  final Value<String> type;
  final Value<String?> txId;
  final Value<String?> note;
  final Value<String?> suggestedCategoryName;
  final Value<int> suggestedCategoryScore;
  final Value<String?> paymentHint;
  final Value<String?> rawText;
  final Value<int> confidence;
  final Value<String?> missingFields;
  final Value<String> captureStatus;
  final Value<String> status;
  final Value<String?> billId;
  final Value<int> capturedAt;
  final Value<String?> mergedFrom;
  final Value<int> rowid;
  const AutoCaptureDraftsCompanion({
    this.id = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.sourceApp = const Value.absent(),
    this.appLabel = const Value.absent(),
    this.amount = const Value.absent(),
    this.merchant = const Value.absent(),
    this.time = const Value.absent(),
    this.type = const Value.absent(),
    this.txId = const Value.absent(),
    this.note = const Value.absent(),
    this.suggestedCategoryName = const Value.absent(),
    this.suggestedCategoryScore = const Value.absent(),
    this.paymentHint = const Value.absent(),
    this.rawText = const Value.absent(),
    this.confidence = const Value.absent(),
    this.missingFields = const Value.absent(),
    this.captureStatus = const Value.absent(),
    this.status = const Value.absent(),
    this.billId = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.mergedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AutoCaptureDraftsCompanion.insert({
    required String id,
    required String fingerprint,
    required String sourceType,
    this.sourceApp = const Value.absent(),
    this.appLabel = const Value.absent(),
    this.amount = const Value.absent(),
    this.merchant = const Value.absent(),
    this.time = const Value.absent(),
    this.type = const Value.absent(),
    this.txId = const Value.absent(),
    this.note = const Value.absent(),
    this.suggestedCategoryName = const Value.absent(),
    this.suggestedCategoryScore = const Value.absent(),
    this.paymentHint = const Value.absent(),
    this.rawText = const Value.absent(),
    this.confidence = const Value.absent(),
    this.missingFields = const Value.absent(),
    this.captureStatus = const Value.absent(),
    this.status = const Value.absent(),
    this.billId = const Value.absent(),
    required int capturedAt,
    this.mergedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fingerprint = Value(fingerprint),
       sourceType = Value(sourceType),
       capturedAt = Value(capturedAt);
  static Insertable<AutoCaptureDraft> custom({
    Expression<String>? id,
    Expression<String>? fingerprint,
    Expression<String>? sourceType,
    Expression<String>? sourceApp,
    Expression<String>? appLabel,
    Expression<int>? amount,
    Expression<String>? merchant,
    Expression<int>? time,
    Expression<String>? type,
    Expression<String>? txId,
    Expression<String>? note,
    Expression<String>? suggestedCategoryName,
    Expression<int>? suggestedCategoryScore,
    Expression<String>? paymentHint,
    Expression<String>? rawText,
    Expression<int>? confidence,
    Expression<String>? missingFields,
    Expression<String>? captureStatus,
    Expression<String>? status,
    Expression<String>? billId,
    Expression<int>? capturedAt,
    Expression<String>? mergedFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (sourceType != null) 'source_type': sourceType,
      if (sourceApp != null) 'source_app': sourceApp,
      if (appLabel != null) 'app_label': appLabel,
      if (amount != null) 'amount': amount,
      if (merchant != null) 'merchant': merchant,
      if (time != null) 'time': time,
      if (type != null) 'type': type,
      if (txId != null) 'tx_id': txId,
      if (note != null) 'note': note,
      if (suggestedCategoryName != null)
        'suggested_category_name': suggestedCategoryName,
      if (suggestedCategoryScore != null)
        'suggested_category_score': suggestedCategoryScore,
      if (paymentHint != null) 'payment_hint': paymentHint,
      if (rawText != null) 'raw_text': rawText,
      if (confidence != null) 'confidence': confidence,
      if (missingFields != null) 'missing_fields': missingFields,
      if (captureStatus != null) 'capture_status': captureStatus,
      if (status != null) 'status': status,
      if (billId != null) 'bill_id': billId,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (mergedFrom != null) 'merged_from': mergedFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AutoCaptureDraftsCompanion copyWith({
    Value<String>? id,
    Value<String>? fingerprint,
    Value<String>? sourceType,
    Value<String?>? sourceApp,
    Value<String?>? appLabel,
    Value<int?>? amount,
    Value<String?>? merchant,
    Value<int?>? time,
    Value<String>? type,
    Value<String?>? txId,
    Value<String?>? note,
    Value<String?>? suggestedCategoryName,
    Value<int>? suggestedCategoryScore,
    Value<String?>? paymentHint,
    Value<String?>? rawText,
    Value<int>? confidence,
    Value<String?>? missingFields,
    Value<String>? captureStatus,
    Value<String>? status,
    Value<String?>? billId,
    Value<int>? capturedAt,
    Value<String?>? mergedFrom,
    Value<int>? rowid,
  }) {
    return AutoCaptureDraftsCompanion(
      id: id ?? this.id,
      fingerprint: fingerprint ?? this.fingerprint,
      sourceType: sourceType ?? this.sourceType,
      sourceApp: sourceApp ?? this.sourceApp,
      appLabel: appLabel ?? this.appLabel,
      amount: amount ?? this.amount,
      merchant: merchant ?? this.merchant,
      time: time ?? this.time,
      type: type ?? this.type,
      txId: txId ?? this.txId,
      note: note ?? this.note,
      suggestedCategoryName:
          suggestedCategoryName ?? this.suggestedCategoryName,
      suggestedCategoryScore:
          suggestedCategoryScore ?? this.suggestedCategoryScore,
      paymentHint: paymentHint ?? this.paymentHint,
      rawText: rawText ?? this.rawText,
      confidence: confidence ?? this.confidence,
      missingFields: missingFields ?? this.missingFields,
      captureStatus: captureStatus ?? this.captureStatus,
      status: status ?? this.status,
      billId: billId ?? this.billId,
      capturedAt: capturedAt ?? this.capturedAt,
      mergedFrom: mergedFrom ?? this.mergedFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (sourceApp.present) {
      map['source_app'] = Variable<String>(sourceApp.value);
    }
    if (appLabel.present) {
      map['app_label'] = Variable<String>(appLabel.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (time.present) {
      map['time'] = Variable<int>(time.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (txId.present) {
      map['tx_id'] = Variable<String>(txId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (suggestedCategoryName.present) {
      map['suggested_category_name'] = Variable<String>(
        suggestedCategoryName.value,
      );
    }
    if (suggestedCategoryScore.present) {
      map['suggested_category_score'] = Variable<int>(
        suggestedCategoryScore.value,
      );
    }
    if (paymentHint.present) {
      map['payment_hint'] = Variable<String>(paymentHint.value);
    }
    if (rawText.present) {
      map['raw_text'] = Variable<String>(rawText.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<int>(confidence.value);
    }
    if (missingFields.present) {
      map['missing_fields'] = Variable<String>(missingFields.value);
    }
    if (captureStatus.present) {
      map['capture_status'] = Variable<String>(captureStatus.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
    }
    if (mergedFrom.present) {
      map['merged_from'] = Variable<String>(mergedFrom.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AutoCaptureDraftsCompanion(')
          ..write('id: $id, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceApp: $sourceApp, ')
          ..write('appLabel: $appLabel, ')
          ..write('amount: $amount, ')
          ..write('merchant: $merchant, ')
          ..write('time: $time, ')
          ..write('type: $type, ')
          ..write('txId: $txId, ')
          ..write('note: $note, ')
          ..write('suggestedCategoryName: $suggestedCategoryName, ')
          ..write('suggestedCategoryScore: $suggestedCategoryScore, ')
          ..write('paymentHint: $paymentHint, ')
          ..write('rawText: $rawText, ')
          ..write('confidence: $confidence, ')
          ..write('missingFields: $missingFields, ')
          ..write('captureStatus: $captureStatus, ')
          ..write('status: $status, ')
          ..write('billId: $billId, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('mergedFrom: $mergedFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringRulesTable extends RecurringRules
    with TableInfo<$RecurringRulesTable, RecurringRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _freqMeta = const VerificationMeta('freq');
  @override
  late final GeneratedColumn<String> freq = GeneratedColumn<String>(
    'freq',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _weekdaysMeta = const VerificationMeta(
    'weekdays',
  );
  @override
  late final GeneratedColumn<String> weekdays = GeneratedColumn<String>(
    'weekdays',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayOfMonthMeta = const VerificationMeta(
    'dayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
    'day_of_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthOfYearMeta = const VerificationMeta(
    'monthOfYear',
  );
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
    'month_of_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeOfDayMeta = const VerificationMeta(
    'timeOfDay',
  );
  @override
  late final GeneratedColumn<int> timeOfDay = GeneratedColumn<int>(
    'time_of_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(540),
  );
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<int> startAt = GeneratedColumn<int>(
    'start_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<int> endAt = GeneratedColumn<int>(
    'end_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextRunAtMeta = const VerificationMeta(
    'nextRunAt',
  );
  @override
  late final GeneratedColumn<int> nextRunAt = GeneratedColumn<int>(
    'next_run_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRunAtMeta = const VerificationMeta(
    'lastRunAt',
  );
  @override
  late final GeneratedColumn<int> lastRunAt = GeneratedColumn<int>(
    'last_run_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  static const VerificationMeta _failCountMeta = const VerificationMeta(
    'failCount',
  );
  @override
  late final GeneratedColumn<int> failCount = GeneratedColumn<int>(
    'fail_count',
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    amount,
    currencyCode,
    categoryId,
    accountId,
    toAccountId,
    comment,
    freq,
    intervalDays,
    weekdays,
    dayOfMonth,
    monthOfYear,
    timeOfDay,
    startAt,
    endAt,
    nextRunAt,
    lastRunAt,
    status,
    failCount,
    lastError,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    if (data.containsKey('freq')) {
      context.handle(
        _freqMeta,
        freq.isAcceptableOrUnknown(data['freq']!, _freqMeta),
      );
    } else if (isInserting) {
      context.missing(_freqMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('weekdays')) {
      context.handle(
        _weekdaysMeta,
        weekdays.isAcceptableOrUnknown(data['weekdays']!, _weekdaysMeta),
      );
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
        _dayOfMonthMeta,
        dayOfMonth.isAcceptableOrUnknown(
          data['day_of_month']!,
          _dayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
        _monthOfYearMeta,
        monthOfYear.isAcceptableOrUnknown(
          data['month_of_year']!,
          _monthOfYearMeta,
        ),
      );
    }
    if (data.containsKey('time_of_day')) {
      context.handle(
        _timeOfDayMeta,
        timeOfDay.isAcceptableOrUnknown(data['time_of_day']!, _timeOfDayMeta),
      );
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startAtMeta);
    }
    if (data.containsKey('end_at')) {
      context.handle(
        _endAtMeta,
        endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta),
      );
    }
    if (data.containsKey('next_run_at')) {
      context.handle(
        _nextRunAtMeta,
        nextRunAt.isAcceptableOrUnknown(data['next_run_at']!, _nextRunAtMeta),
      );
    }
    if (data.containsKey('last_run_at')) {
      context.handle(
        _lastRunAtMeta,
        lastRunAt.isAcceptableOrUnknown(data['last_run_at']!, _lastRunAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('fail_count')) {
      context.handle(
        _failCountMeta,
        failCount.isAcceptableOrUnknown(data['fail_count']!, _failCountMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringRule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      freq: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}freq'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      weekdays: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weekdays'],
      ),
      dayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_month'],
      ),
      monthOfYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_of_year'],
      ),
      timeOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_of_day'],
      )!,
      startAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_at'],
      )!,
      endAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_at'],
      ),
      nextRunAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_run_at'],
      ),
      lastRunAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_run_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      failCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fail_count'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $RecurringRulesTable createAlias(String alias) {
    return $RecurringRulesTable(attachedDatabase, alias);
  }
}

class RecurringRule extends DataClass implements Insertable<RecurringRule> {
  final String id;

  /// expense / income / transfer
  final String type;

  /// 规则币种金额（万分之元）
  final int amount;

  /// 规则币种（ISO 代码）
  final String currencyCode;

  /// 支出/收入分类；转账为空（执行时取转账一级分类）
  final String? categoryId;

  /// 支出/收入账户；转账 = 转出账户
  final String accountId;

  /// 转账转入账户
  final String? toAccountId;

  /// 备注（写进生成的账单）
  final String? comment;

  /// daily / weekly / monthly / yearly
  final String freq;

  /// daily：每 N 天
  final int intervalDays;

  /// weekly：`1,3,5`（1=周一…7=周日）
  final String? weekdays;

  /// monthly / yearly：1..31（短月自动取月末）
  final int? dayOfMonth;

  /// yearly：1..12
  final int? monthOfYear;

  /// 执行时刻（分钟数，0..1439；默认 09:00）
  final int timeOfDay;

  /// 开始日期（本地 00:00）
  final int startAt;

  /// 结束日期（本地 00:00，含当天；空 = 不结束）
  final int? endAt;

  /// 下次计划执行时刻（毫秒，游标）
  final int? nextRunAt;

  /// 上次成功执行时刻（计划时刻，不是实际生成时刻）
  final int? lastRunAt;

  /// active / paused / ended
  final String status;

  /// 连续失败次数（3 次后跳过该日期并进待处理）
  final int failCount;
  final String? lastError;
  final int createdAt;
  final int updatedAt;
  const RecurringRule({
    required this.id,
    required this.type,
    required this.amount,
    required this.currencyCode,
    this.categoryId,
    required this.accountId,
    this.toAccountId,
    this.comment,
    required this.freq,
    required this.intervalDays,
    this.weekdays,
    this.dayOfMonth,
    this.monthOfYear,
    required this.timeOfDay,
    required this.startAt,
    this.endAt,
    this.nextRunAt,
    this.lastRunAt,
    required this.status,
    required this.failCount,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<int>(amount);
    map['currency_code'] = Variable<String>(currencyCode);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    map['freq'] = Variable<String>(freq);
    map['interval_days'] = Variable<int>(intervalDays);
    if (!nullToAbsent || weekdays != null) {
      map['weekdays'] = Variable<String>(weekdays);
    }
    if (!nullToAbsent || dayOfMonth != null) {
      map['day_of_month'] = Variable<int>(dayOfMonth);
    }
    if (!nullToAbsent || monthOfYear != null) {
      map['month_of_year'] = Variable<int>(monthOfYear);
    }
    map['time_of_day'] = Variable<int>(timeOfDay);
    map['start_at'] = Variable<int>(startAt);
    if (!nullToAbsent || endAt != null) {
      map['end_at'] = Variable<int>(endAt);
    }
    if (!nullToAbsent || nextRunAt != null) {
      map['next_run_at'] = Variable<int>(nextRunAt);
    }
    if (!nullToAbsent || lastRunAt != null) {
      map['last_run_at'] = Variable<int>(lastRunAt);
    }
    map['status'] = Variable<String>(status);
    map['fail_count'] = Variable<int>(failCount);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  RecurringRulesCompanion toCompanion(bool nullToAbsent) {
    return RecurringRulesCompanion(
      id: Value(id),
      type: Value(type),
      amount: Value(amount),
      currencyCode: Value(currencyCode),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      accountId: Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      freq: Value(freq),
      intervalDays: Value(intervalDays),
      weekdays: weekdays == null && nullToAbsent
          ? const Value.absent()
          : Value(weekdays),
      dayOfMonth: dayOfMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(dayOfMonth),
      monthOfYear: monthOfYear == null && nullToAbsent
          ? const Value.absent()
          : Value(monthOfYear),
      timeOfDay: Value(timeOfDay),
      startAt: Value(startAt),
      endAt: endAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endAt),
      nextRunAt: nextRunAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRunAt),
      lastRunAt: lastRunAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRunAt),
      status: Value(status),
      failCount: Value(failCount),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory RecurringRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringRule(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<int>(json['amount']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      comment: serializer.fromJson<String?>(json['comment']),
      freq: serializer.fromJson<String>(json['freq']),
      intervalDays: serializer.fromJson<int>(json['intervalDays']),
      weekdays: serializer.fromJson<String?>(json['weekdays']),
      dayOfMonth: serializer.fromJson<int?>(json['dayOfMonth']),
      monthOfYear: serializer.fromJson<int?>(json['monthOfYear']),
      timeOfDay: serializer.fromJson<int>(json['timeOfDay']),
      startAt: serializer.fromJson<int>(json['startAt']),
      endAt: serializer.fromJson<int?>(json['endAt']),
      nextRunAt: serializer.fromJson<int?>(json['nextRunAt']),
      lastRunAt: serializer.fromJson<int?>(json['lastRunAt']),
      status: serializer.fromJson<String>(json['status']),
      failCount: serializer.fromJson<int>(json['failCount']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<int>(amount),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'categoryId': serializer.toJson<String?>(categoryId),
      'accountId': serializer.toJson<String>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'comment': serializer.toJson<String?>(comment),
      'freq': serializer.toJson<String>(freq),
      'intervalDays': serializer.toJson<int>(intervalDays),
      'weekdays': serializer.toJson<String?>(weekdays),
      'dayOfMonth': serializer.toJson<int?>(dayOfMonth),
      'monthOfYear': serializer.toJson<int?>(monthOfYear),
      'timeOfDay': serializer.toJson<int>(timeOfDay),
      'startAt': serializer.toJson<int>(startAt),
      'endAt': serializer.toJson<int?>(endAt),
      'nextRunAt': serializer.toJson<int?>(nextRunAt),
      'lastRunAt': serializer.toJson<int?>(lastRunAt),
      'status': serializer.toJson<String>(status),
      'failCount': serializer.toJson<int>(failCount),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  RecurringRule copyWith({
    String? id,
    String? type,
    int? amount,
    String? currencyCode,
    Value<String?> categoryId = const Value.absent(),
    String? accountId,
    Value<String?> toAccountId = const Value.absent(),
    Value<String?> comment = const Value.absent(),
    String? freq,
    int? intervalDays,
    Value<String?> weekdays = const Value.absent(),
    Value<int?> dayOfMonth = const Value.absent(),
    Value<int?> monthOfYear = const Value.absent(),
    int? timeOfDay,
    int? startAt,
    Value<int?> endAt = const Value.absent(),
    Value<int?> nextRunAt = const Value.absent(),
    Value<int?> lastRunAt = const Value.absent(),
    String? status,
    int? failCount,
    Value<String?> lastError = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => RecurringRule(
    id: id ?? this.id,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    currencyCode: currencyCode ?? this.currencyCode,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    comment: comment.present ? comment.value : this.comment,
    freq: freq ?? this.freq,
    intervalDays: intervalDays ?? this.intervalDays,
    weekdays: weekdays.present ? weekdays.value : this.weekdays,
    dayOfMonth: dayOfMonth.present ? dayOfMonth.value : this.dayOfMonth,
    monthOfYear: monthOfYear.present ? monthOfYear.value : this.monthOfYear,
    timeOfDay: timeOfDay ?? this.timeOfDay,
    startAt: startAt ?? this.startAt,
    endAt: endAt.present ? endAt.value : this.endAt,
    nextRunAt: nextRunAt.present ? nextRunAt.value : this.nextRunAt,
    lastRunAt: lastRunAt.present ? lastRunAt.value : this.lastRunAt,
    status: status ?? this.status,
    failCount: failCount ?? this.failCount,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  RecurringRule copyWithCompanion(RecurringRulesCompanion data) {
    return RecurringRule(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      comment: data.comment.present ? data.comment.value : this.comment,
      freq: data.freq.present ? data.freq.value : this.freq,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      weekdays: data.weekdays.present ? data.weekdays.value : this.weekdays,
      dayOfMonth: data.dayOfMonth.present
          ? data.dayOfMonth.value
          : this.dayOfMonth,
      monthOfYear: data.monthOfYear.present
          ? data.monthOfYear.value
          : this.monthOfYear,
      timeOfDay: data.timeOfDay.present ? data.timeOfDay.value : this.timeOfDay,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      nextRunAt: data.nextRunAt.present ? data.nextRunAt.value : this.nextRunAt,
      lastRunAt: data.lastRunAt.present ? data.lastRunAt.value : this.lastRunAt,
      status: data.status.present ? data.status.value : this.status,
      failCount: data.failCount.present ? data.failCount.value : this.failCount,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRule(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('categoryId: $categoryId, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('comment: $comment, ')
          ..write('freq: $freq, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('weekdays: $weekdays, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('lastRunAt: $lastRunAt, ')
          ..write('status: $status, ')
          ..write('failCount: $failCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    amount,
    currencyCode,
    categoryId,
    accountId,
    toAccountId,
    comment,
    freq,
    intervalDays,
    weekdays,
    dayOfMonth,
    monthOfYear,
    timeOfDay,
    startAt,
    endAt,
    nextRunAt,
    lastRunAt,
    status,
    failCount,
    lastError,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringRule &&
          other.id == this.id &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.currencyCode == this.currencyCode &&
          other.categoryId == this.categoryId &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.comment == this.comment &&
          other.freq == this.freq &&
          other.intervalDays == this.intervalDays &&
          other.weekdays == this.weekdays &&
          other.dayOfMonth == this.dayOfMonth &&
          other.monthOfYear == this.monthOfYear &&
          other.timeOfDay == this.timeOfDay &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt &&
          other.nextRunAt == this.nextRunAt &&
          other.lastRunAt == this.lastRunAt &&
          other.status == this.status &&
          other.failCount == this.failCount &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class RecurringRulesCompanion extends UpdateCompanion<RecurringRule> {
  final Value<String> id;
  final Value<String> type;
  final Value<int> amount;
  final Value<String> currencyCode;
  final Value<String?> categoryId;
  final Value<String> accountId;
  final Value<String?> toAccountId;
  final Value<String?> comment;
  final Value<String> freq;
  final Value<int> intervalDays;
  final Value<String?> weekdays;
  final Value<int?> dayOfMonth;
  final Value<int?> monthOfYear;
  final Value<int> timeOfDay;
  final Value<int> startAt;
  final Value<int?> endAt;
  final Value<int?> nextRunAt;
  final Value<int?> lastRunAt;
  final Value<String> status;
  final Value<int> failCount;
  final Value<String?> lastError;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const RecurringRulesCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.comment = const Value.absent(),
    this.freq = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.timeOfDay = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.nextRunAt = const Value.absent(),
    this.lastRunAt = const Value.absent(),
    this.status = const Value.absent(),
    this.failCount = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringRulesCompanion.insert({
    required String id,
    required String type,
    required int amount,
    required String currencyCode,
    this.categoryId = const Value.absent(),
    required String accountId,
    this.toAccountId = const Value.absent(),
    this.comment = const Value.absent(),
    required String freq,
    this.intervalDays = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.timeOfDay = const Value.absent(),
    required int startAt,
    this.endAt = const Value.absent(),
    this.nextRunAt = const Value.absent(),
    this.lastRunAt = const Value.absent(),
    this.status = const Value.absent(),
    this.failCount = const Value.absent(),
    this.lastError = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       amount = Value(amount),
       currencyCode = Value(currencyCode),
       accountId = Value(accountId),
       freq = Value(freq),
       startAt = Value(startAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<RecurringRule> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<String>? currencyCode,
    Expression<String>? categoryId,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<String>? comment,
    Expression<String>? freq,
    Expression<int>? intervalDays,
    Expression<String>? weekdays,
    Expression<int>? dayOfMonth,
    Expression<int>? monthOfYear,
    Expression<int>? timeOfDay,
    Expression<int>? startAt,
    Expression<int>? endAt,
    Expression<int>? nextRunAt,
    Expression<int>? lastRunAt,
    Expression<String>? status,
    Expression<int>? failCount,
    Expression<String>? lastError,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (categoryId != null) 'category_id': categoryId,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (comment != null) 'comment': comment,
      if (freq != null) 'freq': freq,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (weekdays != null) 'weekdays': weekdays,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (timeOfDay != null) 'time_of_day': timeOfDay,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (nextRunAt != null) 'next_run_at': nextRunAt,
      if (lastRunAt != null) 'last_run_at': lastRunAt,
      if (status != null) 'status': status,
      if (failCount != null) 'fail_count': failCount,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringRulesCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<int>? amount,
    Value<String>? currencyCode,
    Value<String?>? categoryId,
    Value<String>? accountId,
    Value<String?>? toAccountId,
    Value<String?>? comment,
    Value<String>? freq,
    Value<int>? intervalDays,
    Value<String?>? weekdays,
    Value<int?>? dayOfMonth,
    Value<int?>? monthOfYear,
    Value<int>? timeOfDay,
    Value<int>? startAt,
    Value<int?>? endAt,
    Value<int?>? nextRunAt,
    Value<int?>? lastRunAt,
    Value<String>? status,
    Value<int>? failCount,
    Value<String?>? lastError,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return RecurringRulesCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      comment: comment ?? this.comment,
      freq: freq ?? this.freq,
      intervalDays: intervalDays ?? this.intervalDays,
      weekdays: weekdays ?? this.weekdays,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      nextRunAt: nextRunAt ?? this.nextRunAt,
      lastRunAt: lastRunAt ?? this.lastRunAt,
      status: status ?? this.status,
      failCount: failCount ?? this.failCount,
      lastError: lastError ?? this.lastError,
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
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (freq.present) {
      map['freq'] = Variable<String>(freq.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(weekdays.value);
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (timeOfDay.present) {
      map['time_of_day'] = Variable<int>(timeOfDay.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<int>(startAt.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<int>(endAt.value);
    }
    if (nextRunAt.present) {
      map['next_run_at'] = Variable<int>(nextRunAt.value);
    }
    if (lastRunAt.present) {
      map['last_run_at'] = Variable<int>(lastRunAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (failCount.present) {
      map['fail_count'] = Variable<int>(failCount.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRulesCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('categoryId: $categoryId, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('comment: $comment, ')
          ..write('freq: $freq, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('weekdays: $weekdays, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('timeOfDay: $timeOfDay, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('nextRunAt: $nextRunAt, ')
          ..write('lastRunAt: $lastRunAt, ')
          ..write('status: $status, ')
          ..write('failCount: $failCount, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringExecutionsTable extends RecurringExecutions
    with TableInfo<$RecurringExecutionsTable, RecurringExecution> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringExecutionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ruleIdMeta = const VerificationMeta('ruleId');
  @override
  late final GeneratedColumn<String> ruleId = GeneratedColumn<String>(
    'rule_id',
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
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settledAmountMeta = const VerificationMeta(
    'settledAmount',
  );
  @override
  late final GeneratedColumn<int> settledAmount = GeneratedColumn<int>(
    'settled_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _settledCurrencyCodeMeta =
      const VerificationMeta('settledCurrencyCode');
  @override
  late final GeneratedColumn<String> settledCurrencyCode =
      GeneratedColumn<String>(
        'settled_currency_code',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _accountNameMeta = const VerificationMeta(
    'accountName',
  );
  @override
  late final GeneratedColumn<String> accountName = GeneratedColumn<String>(
    'account_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledDayMeta = const VerificationMeta(
    'scheduledDay',
  );
  @override
  late final GeneratedColumn<int> scheduledDay = GeneratedColumn<int>(
    'scheduled_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<int> scheduledAt = GeneratedColumn<int>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generatedAtMeta = const VerificationMeta(
    'generatedAt',
  );
  @override
  late final GeneratedColumn<int> generatedAt = GeneratedColumn<int>(
    'generated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billIdMeta = const VerificationMeta('billId');
  @override
  late final GeneratedColumn<String> billId = GeneratedColumn<String>(
    'bill_id',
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
    defaultValue: const Constant('ok'),
  );
  static const VerificationMeta _isBackfillMeta = const VerificationMeta(
    'isBackfill',
  );
  @override
  late final GeneratedColumn<bool> isBackfill = GeneratedColumn<bool>(
    'is_backfill',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_backfill" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ruleId,
    title,
    type,
    amount,
    currencyCode,
    settledAmount,
    settledCurrencyCode,
    accountName,
    scheduledDay,
    scheduledAt,
    generatedAt,
    billId,
    status,
    isBackfill,
    error,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_executions';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringExecution> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('rule_id')) {
      context.handle(
        _ruleIdMeta,
        ruleId.isAcceptableOrUnknown(data['rule_id']!, _ruleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ruleIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('settled_amount')) {
      context.handle(
        _settledAmountMeta,
        settledAmount.isAcceptableOrUnknown(
          data['settled_amount']!,
          _settledAmountMeta,
        ),
      );
    }
    if (data.containsKey('settled_currency_code')) {
      context.handle(
        _settledCurrencyCodeMeta,
        settledCurrencyCode.isAcceptableOrUnknown(
          data['settled_currency_code']!,
          _settledCurrencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('account_name')) {
      context.handle(
        _accountNameMeta,
        accountName.isAcceptableOrUnknown(
          data['account_name']!,
          _accountNameMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_day')) {
      context.handle(
        _scheduledDayMeta,
        scheduledDay.isAcceptableOrUnknown(
          data['scheduled_day']!,
          _scheduledDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledDayMeta);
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
    if (data.containsKey('generated_at')) {
      context.handle(
        _generatedAtMeta,
        generatedAt.isAcceptableOrUnknown(
          data['generated_at']!,
          _generatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_generatedAtMeta);
    }
    if (data.containsKey('bill_id')) {
      context.handle(
        _billIdMeta,
        billId.isAcceptableOrUnknown(data['bill_id']!, _billIdMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('is_backfill')) {
      context.handle(
        _isBackfillMeta,
        isBackfill.isAcceptableOrUnknown(data['is_backfill']!, _isBackfillMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ruleId, scheduledDay},
  ];
  @override
  RecurringExecution map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringExecution(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ruleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      settledAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settled_amount'],
      )!,
      settledCurrencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settled_currency_code'],
      ),
      accountName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_name'],
      ),
      scheduledDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_day'],
      )!,
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_at'],
      )!,
      generatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}generated_at'],
      )!,
      billId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bill_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isBackfill: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_backfill'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
    );
  }

  @override
  $RecurringExecutionsTable createAlias(String alias) {
    return $RecurringExecutionsTable(attachedDatabase, alias);
  }
}

class RecurringExecution extends DataClass
    implements Insertable<RecurringExecution> {
  final String id;

  /// 规则 ID（规则删除后保留，历史仍可追溯）
  final String ruleId;

  /// 生成时的快照字段：账单被删/规则被改后仍能如实展示当时发生了什么
  final String title;
  final String type;

  /// 规则币种金额（来源口径）
  final int amount;
  final String currencyCode;

  /// 实际扣款金额（账户币种口径；跨币种时与 [amount] 不同）
  final int settledAmount;
  final String? settledCurrencyCode;
  final String? accountName;

  /// 本地日期 `yyyyMMdd`（幂等键之一）
  final int scheduledDay;

  /// 计划执行时刻（生成的账单 time）
  final int scheduledAt;

  /// 实际生成时间
  final int generatedAt;

  /// 生成的账单 id
  final String? billId;

  /// ok / reverted / failed
  final String status;

  /// 是否历史补记
  final bool isBackfill;
  final String? error;
  const RecurringExecution({
    required this.id,
    required this.ruleId,
    required this.title,
    required this.type,
    required this.amount,
    required this.currencyCode,
    required this.settledAmount,
    this.settledCurrencyCode,
    this.accountName,
    required this.scheduledDay,
    required this.scheduledAt,
    required this.generatedAt,
    this.billId,
    required this.status,
    required this.isBackfill,
    this.error,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['rule_id'] = Variable<String>(ruleId);
    map['title'] = Variable<String>(title);
    map['type'] = Variable<String>(type);
    map['amount'] = Variable<int>(amount);
    map['currency_code'] = Variable<String>(currencyCode);
    map['settled_amount'] = Variable<int>(settledAmount);
    if (!nullToAbsent || settledCurrencyCode != null) {
      map['settled_currency_code'] = Variable<String>(settledCurrencyCode);
    }
    if (!nullToAbsent || accountName != null) {
      map['account_name'] = Variable<String>(accountName);
    }
    map['scheduled_day'] = Variable<int>(scheduledDay);
    map['scheduled_at'] = Variable<int>(scheduledAt);
    map['generated_at'] = Variable<int>(generatedAt);
    if (!nullToAbsent || billId != null) {
      map['bill_id'] = Variable<String>(billId);
    }
    map['status'] = Variable<String>(status);
    map['is_backfill'] = Variable<bool>(isBackfill);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  RecurringExecutionsCompanion toCompanion(bool nullToAbsent) {
    return RecurringExecutionsCompanion(
      id: Value(id),
      ruleId: Value(ruleId),
      title: Value(title),
      type: Value(type),
      amount: Value(amount),
      currencyCode: Value(currencyCode),
      settledAmount: Value(settledAmount),
      settledCurrencyCode: settledCurrencyCode == null && nullToAbsent
          ? const Value.absent()
          : Value(settledCurrencyCode),
      accountName: accountName == null && nullToAbsent
          ? const Value.absent()
          : Value(accountName),
      scheduledDay: Value(scheduledDay),
      scheduledAt: Value(scheduledAt),
      generatedAt: Value(generatedAt),
      billId: billId == null && nullToAbsent
          ? const Value.absent()
          : Value(billId),
      status: Value(status),
      isBackfill: Value(isBackfill),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
    );
  }

  factory RecurringExecution.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringExecution(
      id: serializer.fromJson<String>(json['id']),
      ruleId: serializer.fromJson<String>(json['ruleId']),
      title: serializer.fromJson<String>(json['title']),
      type: serializer.fromJson<String>(json['type']),
      amount: serializer.fromJson<int>(json['amount']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      settledAmount: serializer.fromJson<int>(json['settledAmount']),
      settledCurrencyCode: serializer.fromJson<String?>(
        json['settledCurrencyCode'],
      ),
      accountName: serializer.fromJson<String?>(json['accountName']),
      scheduledDay: serializer.fromJson<int>(json['scheduledDay']),
      scheduledAt: serializer.fromJson<int>(json['scheduledAt']),
      generatedAt: serializer.fromJson<int>(json['generatedAt']),
      billId: serializer.fromJson<String?>(json['billId']),
      status: serializer.fromJson<String>(json['status']),
      isBackfill: serializer.fromJson<bool>(json['isBackfill']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ruleId': serializer.toJson<String>(ruleId),
      'title': serializer.toJson<String>(title),
      'type': serializer.toJson<String>(type),
      'amount': serializer.toJson<int>(amount),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'settledAmount': serializer.toJson<int>(settledAmount),
      'settledCurrencyCode': serializer.toJson<String?>(settledCurrencyCode),
      'accountName': serializer.toJson<String?>(accountName),
      'scheduledDay': serializer.toJson<int>(scheduledDay),
      'scheduledAt': serializer.toJson<int>(scheduledAt),
      'generatedAt': serializer.toJson<int>(generatedAt),
      'billId': serializer.toJson<String?>(billId),
      'status': serializer.toJson<String>(status),
      'isBackfill': serializer.toJson<bool>(isBackfill),
      'error': serializer.toJson<String?>(error),
    };
  }

  RecurringExecution copyWith({
    String? id,
    String? ruleId,
    String? title,
    String? type,
    int? amount,
    String? currencyCode,
    int? settledAmount,
    Value<String?> settledCurrencyCode = const Value.absent(),
    Value<String?> accountName = const Value.absent(),
    int? scheduledDay,
    int? scheduledAt,
    int? generatedAt,
    Value<String?> billId = const Value.absent(),
    String? status,
    bool? isBackfill,
    Value<String?> error = const Value.absent(),
  }) => RecurringExecution(
    id: id ?? this.id,
    ruleId: ruleId ?? this.ruleId,
    title: title ?? this.title,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    currencyCode: currencyCode ?? this.currencyCode,
    settledAmount: settledAmount ?? this.settledAmount,
    settledCurrencyCode: settledCurrencyCode.present
        ? settledCurrencyCode.value
        : this.settledCurrencyCode,
    accountName: accountName.present ? accountName.value : this.accountName,
    scheduledDay: scheduledDay ?? this.scheduledDay,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    generatedAt: generatedAt ?? this.generatedAt,
    billId: billId.present ? billId.value : this.billId,
    status: status ?? this.status,
    isBackfill: isBackfill ?? this.isBackfill,
    error: error.present ? error.value : this.error,
  );
  RecurringExecution copyWithCompanion(RecurringExecutionsCompanion data) {
    return RecurringExecution(
      id: data.id.present ? data.id.value : this.id,
      ruleId: data.ruleId.present ? data.ruleId.value : this.ruleId,
      title: data.title.present ? data.title.value : this.title,
      type: data.type.present ? data.type.value : this.type,
      amount: data.amount.present ? data.amount.value : this.amount,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      settledAmount: data.settledAmount.present
          ? data.settledAmount.value
          : this.settledAmount,
      settledCurrencyCode: data.settledCurrencyCode.present
          ? data.settledCurrencyCode.value
          : this.settledCurrencyCode,
      accountName: data.accountName.present
          ? data.accountName.value
          : this.accountName,
      scheduledDay: data.scheduledDay.present
          ? data.scheduledDay.value
          : this.scheduledDay,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
      generatedAt: data.generatedAt.present
          ? data.generatedAt.value
          : this.generatedAt,
      billId: data.billId.present ? data.billId.value : this.billId,
      status: data.status.present ? data.status.value : this.status,
      isBackfill: data.isBackfill.present
          ? data.isBackfill.value
          : this.isBackfill,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringExecution(')
          ..write('id: $id, ')
          ..write('ruleId: $ruleId, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('settledAmount: $settledAmount, ')
          ..write('settledCurrencyCode: $settledCurrencyCode, ')
          ..write('accountName: $accountName, ')
          ..write('scheduledDay: $scheduledDay, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('billId: $billId, ')
          ..write('status: $status, ')
          ..write('isBackfill: $isBackfill, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    ruleId,
    title,
    type,
    amount,
    currencyCode,
    settledAmount,
    settledCurrencyCode,
    accountName,
    scheduledDay,
    scheduledAt,
    generatedAt,
    billId,
    status,
    isBackfill,
    error,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringExecution &&
          other.id == this.id &&
          other.ruleId == this.ruleId &&
          other.title == this.title &&
          other.type == this.type &&
          other.amount == this.amount &&
          other.currencyCode == this.currencyCode &&
          other.settledAmount == this.settledAmount &&
          other.settledCurrencyCode == this.settledCurrencyCode &&
          other.accountName == this.accountName &&
          other.scheduledDay == this.scheduledDay &&
          other.scheduledAt == this.scheduledAt &&
          other.generatedAt == this.generatedAt &&
          other.billId == this.billId &&
          other.status == this.status &&
          other.isBackfill == this.isBackfill &&
          other.error == this.error);
}

class RecurringExecutionsCompanion extends UpdateCompanion<RecurringExecution> {
  final Value<String> id;
  final Value<String> ruleId;
  final Value<String> title;
  final Value<String> type;
  final Value<int> amount;
  final Value<String> currencyCode;
  final Value<int> settledAmount;
  final Value<String?> settledCurrencyCode;
  final Value<String?> accountName;
  final Value<int> scheduledDay;
  final Value<int> scheduledAt;
  final Value<int> generatedAt;
  final Value<String?> billId;
  final Value<String> status;
  final Value<bool> isBackfill;
  final Value<String?> error;
  final Value<int> rowid;
  const RecurringExecutionsCompanion({
    this.id = const Value.absent(),
    this.ruleId = const Value.absent(),
    this.title = const Value.absent(),
    this.type = const Value.absent(),
    this.amount = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.settledAmount = const Value.absent(),
    this.settledCurrencyCode = const Value.absent(),
    this.accountName = const Value.absent(),
    this.scheduledDay = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.generatedAt = const Value.absent(),
    this.billId = const Value.absent(),
    this.status = const Value.absent(),
    this.isBackfill = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringExecutionsCompanion.insert({
    required String id,
    required String ruleId,
    required String title,
    required String type,
    required int amount,
    required String currencyCode,
    this.settledAmount = const Value.absent(),
    this.settledCurrencyCode = const Value.absent(),
    this.accountName = const Value.absent(),
    required int scheduledDay,
    required int scheduledAt,
    required int generatedAt,
    this.billId = const Value.absent(),
    this.status = const Value.absent(),
    this.isBackfill = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ruleId = Value(ruleId),
       title = Value(title),
       type = Value(type),
       amount = Value(amount),
       currencyCode = Value(currencyCode),
       scheduledDay = Value(scheduledDay),
       scheduledAt = Value(scheduledAt),
       generatedAt = Value(generatedAt);
  static Insertable<RecurringExecution> custom({
    Expression<String>? id,
    Expression<String>? ruleId,
    Expression<String>? title,
    Expression<String>? type,
    Expression<int>? amount,
    Expression<String>? currencyCode,
    Expression<int>? settledAmount,
    Expression<String>? settledCurrencyCode,
    Expression<String>? accountName,
    Expression<int>? scheduledDay,
    Expression<int>? scheduledAt,
    Expression<int>? generatedAt,
    Expression<String>? billId,
    Expression<String>? status,
    Expression<bool>? isBackfill,
    Expression<String>? error,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ruleId != null) 'rule_id': ruleId,
      if (title != null) 'title': title,
      if (type != null) 'type': type,
      if (amount != null) 'amount': amount,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (settledAmount != null) 'settled_amount': settledAmount,
      if (settledCurrencyCode != null)
        'settled_currency_code': settledCurrencyCode,
      if (accountName != null) 'account_name': accountName,
      if (scheduledDay != null) 'scheduled_day': scheduledDay,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (generatedAt != null) 'generated_at': generatedAt,
      if (billId != null) 'bill_id': billId,
      if (status != null) 'status': status,
      if (isBackfill != null) 'is_backfill': isBackfill,
      if (error != null) 'error': error,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringExecutionsCompanion copyWith({
    Value<String>? id,
    Value<String>? ruleId,
    Value<String>? title,
    Value<String>? type,
    Value<int>? amount,
    Value<String>? currencyCode,
    Value<int>? settledAmount,
    Value<String?>? settledCurrencyCode,
    Value<String?>? accountName,
    Value<int>? scheduledDay,
    Value<int>? scheduledAt,
    Value<int>? generatedAt,
    Value<String?>? billId,
    Value<String>? status,
    Value<bool>? isBackfill,
    Value<String?>? error,
    Value<int>? rowid,
  }) {
    return RecurringExecutionsCompanion(
      id: id ?? this.id,
      ruleId: ruleId ?? this.ruleId,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      settledAmount: settledAmount ?? this.settledAmount,
      settledCurrencyCode: settledCurrencyCode ?? this.settledCurrencyCode,
      accountName: accountName ?? this.accountName,
      scheduledDay: scheduledDay ?? this.scheduledDay,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      generatedAt: generatedAt ?? this.generatedAt,
      billId: billId ?? this.billId,
      status: status ?? this.status,
      isBackfill: isBackfill ?? this.isBackfill,
      error: error ?? this.error,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ruleId.present) {
      map['rule_id'] = Variable<String>(ruleId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (settledAmount.present) {
      map['settled_amount'] = Variable<int>(settledAmount.value);
    }
    if (settledCurrencyCode.present) {
      map['settled_currency_code'] = Variable<String>(
        settledCurrencyCode.value,
      );
    }
    if (accountName.present) {
      map['account_name'] = Variable<String>(accountName.value);
    }
    if (scheduledDay.present) {
      map['scheduled_day'] = Variable<int>(scheduledDay.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<int>(scheduledAt.value);
    }
    if (generatedAt.present) {
      map['generated_at'] = Variable<int>(generatedAt.value);
    }
    if (billId.present) {
      map['bill_id'] = Variable<String>(billId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isBackfill.present) {
      map['is_backfill'] = Variable<bool>(isBackfill.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringExecutionsCompanion(')
          ..write('id: $id, ')
          ..write('ruleId: $ruleId, ')
          ..write('title: $title, ')
          ..write('type: $type, ')
          ..write('amount: $amount, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('settledAmount: $settledAmount, ')
          ..write('settledCurrencyCode: $settledCurrencyCode, ')
          ..write('accountName: $accountName, ')
          ..write('scheduledDay: $scheduledDay, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('billId: $billId, ')
          ..write('status: $status, ')
          ..write('isBackfill: $isBackfill, ')
          ..write('error: $error, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WishesTable extends Wishes with TableInfo<$WishesTable, Wish> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta(
    'currencyCode',
  );
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('CNY'),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _viewCountMeta = const VerificationMeta(
    'viewCount',
  );
  @override
  late final GeneratedColumn<int> viewCount = GeneratedColumn<int>(
    'view_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastViewedAtMeta = const VerificationMeta(
    'lastViewedAt',
  );
  @override
  late final GeneratedColumn<int> lastViewedAt = GeneratedColumn<int>(
    'last_viewed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reportJsonMeta = const VerificationMeta(
    'reportJson',
  );
  @override
  late final GeneratedColumn<String> reportJson = GeneratedColumn<String>(
    'report_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    imagePath,
    note,
    currencyCode,
    status,
    createdAt,
    updatedAt,
    completedAt,
    viewCount,
    lastViewedAt,
    reportJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wishes';
  @override
  VerificationContext validateIntegrity(
    Insertable<Wish> instance, {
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
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(
          data['currency_code']!,
          _currencyCodeMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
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
    if (data.containsKey('view_count')) {
      context.handle(
        _viewCountMeta,
        viewCount.isAcceptableOrUnknown(data['view_count']!, _viewCountMeta),
      );
    }
    if (data.containsKey('last_viewed_at')) {
      context.handle(
        _lastViewedAtMeta,
        lastViewedAt.isAcceptableOrUnknown(
          data['last_viewed_at']!,
          _lastViewedAtMeta,
        ),
      );
    }
    if (data.containsKey('report_json')) {
      context.handle(
        _reportJsonMeta,
        reportJson.isAcceptableOrUnknown(data['report_json']!, _reportJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Wish map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Wish(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      ),
      viewCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}view_count'],
      )!,
      lastViewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_viewed_at'],
      ),
      reportJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_json'],
      ),
    );
  }

  @override
  $WishesTable createAlias(String alias) {
    return $WishesTable(attachedDatabase, alias);
  }
}

class Wish extends DataClass implements Insertable<Wish> {
  final String id;
  final String title;
  final String? imagePath;
  final String? note;

  /// 愿望金额使用的币种（创建时取当前账本本位币；金额仍存万分之元整数）。
  final String currencyCode;

  /// active / completed / archived
  final String status;
  final int createdAt;
  final int updatedAt;
  final int? completedAt;

  /// 主动打开详情页的次数与最近一次时间（不记录后台/重建等技术行为）。
  final int viewCount;
  final int? lastViewedAt;

  /// 标记已实现时生成的报告快照 JSON；完成后不随历史记录修改而变化。
  final String? reportJson;
  const Wish({
    required this.id,
    required this.title,
    this.imagePath,
    this.note,
    required this.currencyCode,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    required this.viewCount,
    this.lastViewedAt,
    this.reportJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    map['view_count'] = Variable<int>(viewCount);
    if (!nullToAbsent || lastViewedAt != null) {
      map['last_viewed_at'] = Variable<int>(lastViewedAt);
    }
    if (!nullToAbsent || reportJson != null) {
      map['report_json'] = Variable<String>(reportJson);
    }
    return map;
  }

  WishesCompanion toCompanion(bool nullToAbsent) {
    return WishesCompanion(
      id: Value(id),
      title: Value(title),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      currencyCode: Value(currencyCode),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      viewCount: Value(viewCount),
      lastViewedAt: lastViewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastViewedAt),
      reportJson: reportJson == null && nullToAbsent
          ? const Value.absent()
          : Value(reportJson),
    );
  }

  factory Wish.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Wish(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      note: serializer.fromJson<String?>(json['note']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
      viewCount: serializer.fromJson<int>(json['viewCount']),
      lastViewedAt: serializer.fromJson<int?>(json['lastViewedAt']),
      reportJson: serializer.fromJson<String?>(json['reportJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'imagePath': serializer.toJson<String?>(imagePath),
      'note': serializer.toJson<String?>(note),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'completedAt': serializer.toJson<int?>(completedAt),
      'viewCount': serializer.toJson<int>(viewCount),
      'lastViewedAt': serializer.toJson<int?>(lastViewedAt),
      'reportJson': serializer.toJson<String?>(reportJson),
    };
  }

  Wish copyWith({
    String? id,
    String? title,
    Value<String?> imagePath = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? currencyCode,
    String? status,
    int? createdAt,
    int? updatedAt,
    Value<int?> completedAt = const Value.absent(),
    int? viewCount,
    Value<int?> lastViewedAt = const Value.absent(),
    Value<String?> reportJson = const Value.absent(),
  }) => Wish(
    id: id ?? this.id,
    title: title ?? this.title,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    note: note.present ? note.value : this.note,
    currencyCode: currencyCode ?? this.currencyCode,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    viewCount: viewCount ?? this.viewCount,
    lastViewedAt: lastViewedAt.present ? lastViewedAt.value : this.lastViewedAt,
    reportJson: reportJson.present ? reportJson.value : this.reportJson,
  );
  Wish copyWithCompanion(WishesCompanion data) {
    return Wish(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      note: data.note.present ? data.note.value : this.note,
      currencyCode: data.currencyCode.present
          ? data.currencyCode.value
          : this.currencyCode,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      viewCount: data.viewCount.present ? data.viewCount.value : this.viewCount,
      lastViewedAt: data.lastViewedAt.present
          ? data.lastViewedAt.value
          : this.lastViewedAt,
      reportJson: data.reportJson.present
          ? data.reportJson.value
          : this.reportJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Wish(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('imagePath: $imagePath, ')
          ..write('note: $note, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('viewCount: $viewCount, ')
          ..write('lastViewedAt: $lastViewedAt, ')
          ..write('reportJson: $reportJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    imagePath,
    note,
    currencyCode,
    status,
    createdAt,
    updatedAt,
    completedAt,
    viewCount,
    lastViewedAt,
    reportJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Wish &&
          other.id == this.id &&
          other.title == this.title &&
          other.imagePath == this.imagePath &&
          other.note == this.note &&
          other.currencyCode == this.currencyCode &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.completedAt == this.completedAt &&
          other.viewCount == this.viewCount &&
          other.lastViewedAt == this.lastViewedAt &&
          other.reportJson == this.reportJson);
}

class WishesCompanion extends UpdateCompanion<Wish> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> imagePath;
  final Value<String?> note;
  final Value<String> currencyCode;
  final Value<String> status;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> completedAt;
  final Value<int> viewCount;
  final Value<int?> lastViewedAt;
  final Value<String?> reportJson;
  final Value<int> rowid;
  const WishesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.note = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.viewCount = const Value.absent(),
    this.lastViewedAt = const Value.absent(),
    this.reportJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WishesCompanion.insert({
    required String id,
    required String title,
    this.imagePath = const Value.absent(),
    this.note = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.status = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.completedAt = const Value.absent(),
    this.viewCount = const Value.absent(),
    this.lastViewedAt = const Value.absent(),
    this.reportJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Wish> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? imagePath,
    Expression<String>? note,
    Expression<String>? currencyCode,
    Expression<String>? status,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? completedAt,
    Expression<int>? viewCount,
    Expression<int>? lastViewedAt,
    Expression<String>? reportJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (imagePath != null) 'image_path': imagePath,
      if (note != null) 'note': note,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (viewCount != null) 'view_count': viewCount,
      if (lastViewedAt != null) 'last_viewed_at': lastViewedAt,
      if (reportJson != null) 'report_json': reportJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WishesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? imagePath,
    Value<String?>? note,
    Value<String>? currencyCode,
    Value<String>? status,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? completedAt,
    Value<int>? viewCount,
    Value<int?>? lastViewedAt,
    Value<String?>? reportJson,
    Value<int>? rowid,
  }) {
    return WishesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      imagePath: imagePath ?? this.imagePath,
      note: note ?? this.note,
      currencyCode: currencyCode ?? this.currencyCode,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      viewCount: viewCount ?? this.viewCount,
      lastViewedAt: lastViewedAt ?? this.lastViewedAt,
      reportJson: reportJson ?? this.reportJson,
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
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (viewCount.present) {
      map['view_count'] = Variable<int>(viewCount.value);
    }
    if (lastViewedAt.present) {
      map['last_viewed_at'] = Variable<int>(lastViewedAt.value);
    }
    if (reportJson.present) {
      map['report_json'] = Variable<String>(reportJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('imagePath: $imagePath, ')
          ..write('note: $note, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('viewCount: $viewCount, ')
          ..write('lastViewedAt: $lastViewedAt, ')
          ..write('reportJson: $reportJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WishSavingsTable extends WishSavings
    with TableInfo<$WishSavingsTable, WishSavingRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishSavingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wishIdMeta = const VerificationMeta('wishId');
  @override
  late final GeneratedColumn<String> wishId = GeneratedColumn<String>(
    'wish_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkedBillIdMeta = const VerificationMeta(
    'linkedBillId',
  );
  @override
  late final GeneratedColumn<String> linkedBillId = GeneratedColumn<String>(
    'linked_bill_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    wishId,
    amount,
    createdAt,
    updatedAt,
    note,
    linkedBillId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wish_savings';
  @override
  VerificationContext validateIntegrity(
    Insertable<WishSavingRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('wish_id')) {
      context.handle(
        _wishIdMeta,
        wishId.isAcceptableOrUnknown(data['wish_id']!, _wishIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wishIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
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
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('linked_bill_id')) {
      context.handle(
        _linkedBillIdMeta,
        linkedBillId.isAcceptableOrUnknown(
          data['linked_bill_id']!,
          _linkedBillIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WishSavingRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WishSavingRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      wishId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wish_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      linkedBillId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_bill_id'],
      ),
    );
  }

  @override
  $WishSavingsTable createAlias(String alias) {
    return $WishSavingsTable(attachedDatabase, alias);
  }
}

class WishSavingRecord extends DataClass
    implements Insertable<WishSavingRecord> {
  final String id;
  final String wishId;
  final int amount;
  final int createdAt;
  final int updatedAt;
  final String? note;
  final String? linkedBillId;
  const WishSavingRecord({
    required this.id,
    required this.wishId,
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.linkedBillId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['wish_id'] = Variable<String>(wishId);
    map['amount'] = Variable<int>(amount);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || linkedBillId != null) {
      map['linked_bill_id'] = Variable<String>(linkedBillId);
    }
    return map;
  }

  WishSavingsCompanion toCompanion(bool nullToAbsent) {
    return WishSavingsCompanion(
      id: Value(id),
      wishId: Value(wishId),
      amount: Value(amount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      linkedBillId: linkedBillId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedBillId),
    );
  }

  factory WishSavingRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WishSavingRecord(
      id: serializer.fromJson<String>(json['id']),
      wishId: serializer.fromJson<String>(json['wishId']),
      amount: serializer.fromJson<int>(json['amount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      note: serializer.fromJson<String?>(json['note']),
      linkedBillId: serializer.fromJson<String?>(json['linkedBillId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'wishId': serializer.toJson<String>(wishId),
      'amount': serializer.toJson<int>(amount),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'note': serializer.toJson<String?>(note),
      'linkedBillId': serializer.toJson<String?>(linkedBillId),
    };
  }

  WishSavingRecord copyWith({
    String? id,
    String? wishId,
    int? amount,
    int? createdAt,
    int? updatedAt,
    Value<String?> note = const Value.absent(),
    Value<String?> linkedBillId = const Value.absent(),
  }) => WishSavingRecord(
    id: id ?? this.id,
    wishId: wishId ?? this.wishId,
    amount: amount ?? this.amount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    note: note.present ? note.value : this.note,
    linkedBillId: linkedBillId.present ? linkedBillId.value : this.linkedBillId,
  );
  WishSavingRecord copyWithCompanion(WishSavingsCompanion data) {
    return WishSavingRecord(
      id: data.id.present ? data.id.value : this.id,
      wishId: data.wishId.present ? data.wishId.value : this.wishId,
      amount: data.amount.present ? data.amount.value : this.amount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      note: data.note.present ? data.note.value : this.note,
      linkedBillId: data.linkedBillId.present
          ? data.linkedBillId.value
          : this.linkedBillId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WishSavingRecord(')
          ..write('id: $id, ')
          ..write('wishId: $wishId, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('note: $note, ')
          ..write('linkedBillId: $linkedBillId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, wishId, amount, createdAt, updatedAt, note, linkedBillId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WishSavingRecord &&
          other.id == this.id &&
          other.wishId == this.wishId &&
          other.amount == this.amount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.note == this.note &&
          other.linkedBillId == this.linkedBillId);
}

class WishSavingsCompanion extends UpdateCompanion<WishSavingRecord> {
  final Value<String> id;
  final Value<String> wishId;
  final Value<int> amount;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<String?> note;
  final Value<String?> linkedBillId;
  final Value<int> rowid;
  const WishSavingsCompanion({
    this.id = const Value.absent(),
    this.wishId = const Value.absent(),
    this.amount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.note = const Value.absent(),
    this.linkedBillId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WishSavingsCompanion.insert({
    required String id,
    required String wishId,
    required int amount,
    required int createdAt,
    required int updatedAt,
    this.note = const Value.absent(),
    this.linkedBillId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       wishId = Value(wishId),
       amount = Value(amount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WishSavingRecord> custom({
    Expression<String>? id,
    Expression<String>? wishId,
    Expression<int>? amount,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<String>? note,
    Expression<String>? linkedBillId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wishId != null) 'wish_id': wishId,
      if (amount != null) 'amount': amount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (note != null) 'note': note,
      if (linkedBillId != null) 'linked_bill_id': linkedBillId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WishSavingsCompanion copyWith({
    Value<String>? id,
    Value<String>? wishId,
    Value<int>? amount,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<String?>? note,
    Value<String?>? linkedBillId,
    Value<int>? rowid,
  }) {
    return WishSavingsCompanion(
      id: id ?? this.id,
      wishId: wishId ?? this.wishId,
      amount: amount ?? this.amount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      note: note ?? this.note,
      linkedBillId: linkedBillId ?? this.linkedBillId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wishId.present) {
      map['wish_id'] = Variable<String>(wishId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (linkedBillId.present) {
      map['linked_bill_id'] = Variable<String>(linkedBillId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishSavingsCompanion(')
          ..write('id: $id, ')
          ..write('wishId: $wishId, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('note: $note, ')
          ..write('linkedBillId: $linkedBillId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WishPricesTable extends WishPrices
    with TableInfo<$WishPricesTable, WishPriceRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishPricesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wishIdMeta = const VerificationMeta('wishId');
  @override
  late final GeneratedColumn<String> wishId = GeneratedColumn<String>(
    'wish_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<int> price = GeneratedColumn<int>(
    'price',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    wishId,
    price,
    createdAt,
    note,
    source,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wish_prices';
  @override
  VerificationContext validateIntegrity(
    Insertable<WishPriceRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('wish_id')) {
      context.handle(
        _wishIdMeta,
        wishId.isAcceptableOrUnknown(data['wish_id']!, _wishIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wishIdMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
        _priceMeta,
        price.isAcceptableOrUnknown(data['price']!, _priceMeta),
      );
    } else if (isInserting) {
      context.missing(_priceMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WishPriceRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WishPriceRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      wishId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wish_id'],
      )!,
      price: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      ),
    );
  }

  @override
  $WishPricesTable createAlias(String alias) {
    return $WishPricesTable(attachedDatabase, alias);
  }
}

class WishPriceRecord extends DataClass implements Insertable<WishPriceRecord> {
  final String id;
  final String wishId;
  final int price;
  final int createdAt;
  final String? note;
  final String? source;
  const WishPriceRecord({
    required this.id,
    required this.wishId,
    required this.price,
    required this.createdAt,
    this.note,
    this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['wish_id'] = Variable<String>(wishId);
    map['price'] = Variable<int>(price);
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || source != null) {
      map['source'] = Variable<String>(source);
    }
    return map;
  }

  WishPricesCompanion toCompanion(bool nullToAbsent) {
    return WishPricesCompanion(
      id: Value(id),
      wishId: Value(wishId),
      price: Value(price),
      createdAt: Value(createdAt),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      source: source == null && nullToAbsent
          ? const Value.absent()
          : Value(source),
    );
  }

  factory WishPriceRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WishPriceRecord(
      id: serializer.fromJson<String>(json['id']),
      wishId: serializer.fromJson<String>(json['wishId']),
      price: serializer.fromJson<int>(json['price']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      note: serializer.fromJson<String?>(json['note']),
      source: serializer.fromJson<String?>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'wishId': serializer.toJson<String>(wishId),
      'price': serializer.toJson<int>(price),
      'createdAt': serializer.toJson<int>(createdAt),
      'note': serializer.toJson<String?>(note),
      'source': serializer.toJson<String?>(source),
    };
  }

  WishPriceRecord copyWith({
    String? id,
    String? wishId,
    int? price,
    int? createdAt,
    Value<String?> note = const Value.absent(),
    Value<String?> source = const Value.absent(),
  }) => WishPriceRecord(
    id: id ?? this.id,
    wishId: wishId ?? this.wishId,
    price: price ?? this.price,
    createdAt: createdAt ?? this.createdAt,
    note: note.present ? note.value : this.note,
    source: source.present ? source.value : this.source,
  );
  WishPriceRecord copyWithCompanion(WishPricesCompanion data) {
    return WishPriceRecord(
      id: data.id.present ? data.id.value : this.id,
      wishId: data.wishId.present ? data.wishId.value : this.wishId,
      price: data.price.present ? data.price.value : this.price,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      note: data.note.present ? data.note.value : this.note,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WishPriceRecord(')
          ..write('id: $id, ')
          ..write('wishId: $wishId, ')
          ..write('price: $price, ')
          ..write('createdAt: $createdAt, ')
          ..write('note: $note, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wishId, price, createdAt, note, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WishPriceRecord &&
          other.id == this.id &&
          other.wishId == this.wishId &&
          other.price == this.price &&
          other.createdAt == this.createdAt &&
          other.note == this.note &&
          other.source == this.source);
}

class WishPricesCompanion extends UpdateCompanion<WishPriceRecord> {
  final Value<String> id;
  final Value<String> wishId;
  final Value<int> price;
  final Value<int> createdAt;
  final Value<String?> note;
  final Value<String?> source;
  final Value<int> rowid;
  const WishPricesCompanion({
    this.id = const Value.absent(),
    this.wishId = const Value.absent(),
    this.price = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.note = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WishPricesCompanion.insert({
    required String id,
    required String wishId,
    required int price,
    required int createdAt,
    this.note = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       wishId = Value(wishId),
       price = Value(price),
       createdAt = Value(createdAt);
  static Insertable<WishPriceRecord> custom({
    Expression<String>? id,
    Expression<String>? wishId,
    Expression<int>? price,
    Expression<int>? createdAt,
    Expression<String>? note,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wishId != null) 'wish_id': wishId,
      if (price != null) 'price': price,
      if (createdAt != null) 'created_at': createdAt,
      if (note != null) 'note': note,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WishPricesCompanion copyWith({
    Value<String>? id,
    Value<String>? wishId,
    Value<int>? price,
    Value<int>? createdAt,
    Value<String?>? note,
    Value<String?>? source,
    Value<int>? rowid,
  }) {
    return WishPricesCompanion(
      id: id ?? this.id,
      wishId: wishId ?? this.wishId,
      price: price ?? this.price,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (wishId.present) {
      map['wish_id'] = Variable<String>(wishId.value);
    }
    if (price.present) {
      map['price'] = Variable<int>(price.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishPricesCompanion(')
          ..write('id: $id, ')
          ..write('wishId: $wishId, ')
          ..write('price: $price, ')
          ..write('createdAt: $createdAt, ')
          ..write('note: $note, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WishMilestonesTable extends WishMilestones
    with TableInfo<$WishMilestonesTable, WishMilestone> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WishMilestonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wishIdMeta = const VerificationMeta('wishId');
  @override
  late final GeneratedColumn<String> wishId = GeneratedColumn<String>(
    'wish_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thresholdMeta = const VerificationMeta(
    'threshold',
  );
  @override
  late final GeneratedColumn<int> threshold = GeneratedColumn<int>(
    'threshold',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reachedAtMeta = const VerificationMeta(
    'reachedAt',
  );
  @override
  late final GeneratedColumn<int> reachedAt = GeneratedColumn<int>(
    'reached_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [wishId, threshold, reachedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wish_milestones';
  @override
  VerificationContext validateIntegrity(
    Insertable<WishMilestone> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('wish_id')) {
      context.handle(
        _wishIdMeta,
        wishId.isAcceptableOrUnknown(data['wish_id']!, _wishIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wishIdMeta);
    }
    if (data.containsKey('threshold')) {
      context.handle(
        _thresholdMeta,
        threshold.isAcceptableOrUnknown(data['threshold']!, _thresholdMeta),
      );
    } else if (isInserting) {
      context.missing(_thresholdMeta);
    }
    if (data.containsKey('reached_at')) {
      context.handle(
        _reachedAtMeta,
        reachedAt.isAcceptableOrUnknown(data['reached_at']!, _reachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_reachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wishId, threshold};
  @override
  WishMilestone map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WishMilestone(
      wishId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wish_id'],
      )!,
      threshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}threshold'],
      )!,
      reachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reached_at'],
      )!,
    );
  }

  @override
  $WishMilestonesTable createAlias(String alias) {
    return $WishMilestonesTable(attachedDatabase, alias);
  }
}

class WishMilestone extends DataClass implements Insertable<WishMilestone> {
  final String wishId;
  final int threshold;
  final int reachedAt;
  const WishMilestone({
    required this.wishId,
    required this.threshold,
    required this.reachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['wish_id'] = Variable<String>(wishId);
    map['threshold'] = Variable<int>(threshold);
    map['reached_at'] = Variable<int>(reachedAt);
    return map;
  }

  WishMilestonesCompanion toCompanion(bool nullToAbsent) {
    return WishMilestonesCompanion(
      wishId: Value(wishId),
      threshold: Value(threshold),
      reachedAt: Value(reachedAt),
    );
  }

  factory WishMilestone.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WishMilestone(
      wishId: serializer.fromJson<String>(json['wishId']),
      threshold: serializer.fromJson<int>(json['threshold']),
      reachedAt: serializer.fromJson<int>(json['reachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'wishId': serializer.toJson<String>(wishId),
      'threshold': serializer.toJson<int>(threshold),
      'reachedAt': serializer.toJson<int>(reachedAt),
    };
  }

  WishMilestone copyWith({String? wishId, int? threshold, int? reachedAt}) =>
      WishMilestone(
        wishId: wishId ?? this.wishId,
        threshold: threshold ?? this.threshold,
        reachedAt: reachedAt ?? this.reachedAt,
      );
  WishMilestone copyWithCompanion(WishMilestonesCompanion data) {
    return WishMilestone(
      wishId: data.wishId.present ? data.wishId.value : this.wishId,
      threshold: data.threshold.present ? data.threshold.value : this.threshold,
      reachedAt: data.reachedAt.present ? data.reachedAt.value : this.reachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WishMilestone(')
          ..write('wishId: $wishId, ')
          ..write('threshold: $threshold, ')
          ..write('reachedAt: $reachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(wishId, threshold, reachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WishMilestone &&
          other.wishId == this.wishId &&
          other.threshold == this.threshold &&
          other.reachedAt == this.reachedAt);
}

class WishMilestonesCompanion extends UpdateCompanion<WishMilestone> {
  final Value<String> wishId;
  final Value<int> threshold;
  final Value<int> reachedAt;
  final Value<int> rowid;
  const WishMilestonesCompanion({
    this.wishId = const Value.absent(),
    this.threshold = const Value.absent(),
    this.reachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WishMilestonesCompanion.insert({
    required String wishId,
    required int threshold,
    required int reachedAt,
    this.rowid = const Value.absent(),
  }) : wishId = Value(wishId),
       threshold = Value(threshold),
       reachedAt = Value(reachedAt);
  static Insertable<WishMilestone> custom({
    Expression<String>? wishId,
    Expression<int>? threshold,
    Expression<int>? reachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (wishId != null) 'wish_id': wishId,
      if (threshold != null) 'threshold': threshold,
      if (reachedAt != null) 'reached_at': reachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WishMilestonesCompanion copyWith({
    Value<String>? wishId,
    Value<int>? threshold,
    Value<int>? reachedAt,
    Value<int>? rowid,
  }) {
    return WishMilestonesCompanion(
      wishId: wishId ?? this.wishId,
      threshold: threshold ?? this.threshold,
      reachedAt: reachedAt ?? this.reachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wishId.present) {
      map['wish_id'] = Variable<String>(wishId.value);
    }
    if (threshold.present) {
      map['threshold'] = Variable<int>(threshold.value);
    }
    if (reachedAt.present) {
      map['reached_at'] = Variable<int>(reachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WishMilestonesCompanion(')
          ..write('wishId: $wishId, ')
          ..write('threshold: $threshold, ')
          ..write('reachedAt: $reachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetPlansTable extends BudgetPlans
    with TableInfo<$BudgetPlansTable, BudgetPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetPlansTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _defaultAmountMeta = const VerificationMeta(
    'defaultAmount',
  );
  @override
  late final GeneratedColumn<int> defaultAmount = GeneratedColumn<int>(
    'default_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remindNearMeta = const VerificationMeta(
    'remindNear',
  );
  @override
  late final GeneratedColumn<bool> remindNear = GeneratedColumn<bool>(
    'remind_near',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind_near" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _nearThresholdMeta = const VerificationMeta(
    'nearThreshold',
  );
  @override
  late final GeneratedColumn<int> nearThreshold = GeneratedColumn<int>(
    'near_threshold',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(90),
  );
  static const VerificationMeta _remindOverMeta = const VerificationMeta(
    'remindOver',
  );
  @override
  late final GeneratedColumn<bool> remindOver = GeneratedColumn<bool>(
    'remind_over',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remind_over" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    defaultAmount,
    remindNear,
    nearThreshold,
    remindOver,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetPlan> instance, {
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
    if (data.containsKey('default_amount')) {
      context.handle(
        _defaultAmountMeta,
        defaultAmount.isAcceptableOrUnknown(
          data['default_amount']!,
          _defaultAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultAmountMeta);
    }
    if (data.containsKey('remind_near')) {
      context.handle(
        _remindNearMeta,
        remindNear.isAcceptableOrUnknown(data['remind_near']!, _remindNearMeta),
      );
    }
    if (data.containsKey('near_threshold')) {
      context.handle(
        _nearThresholdMeta,
        nearThreshold.isAcceptableOrUnknown(
          data['near_threshold']!,
          _nearThresholdMeta,
        ),
      );
    }
    if (data.containsKey('remind_over')) {
      context.handle(
        _remindOverMeta,
        remindOver.isAcceptableOrUnknown(data['remind_over']!, _remindOverMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      defaultAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_amount'],
      )!,
      remindNear: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remind_near'],
      )!,
      nearThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}near_threshold'],
      )!,
      remindOver: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remind_over'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetPlansTable createAlias(String alias) {
    return $BudgetPlansTable(attachedDatabase, alias);
  }
}

class BudgetPlan extends DataClass implements Insertable<BudgetPlan> {
  final String id;
  final String name;

  /// 默认月预算（万分之元），作用于未单独配置的月份。
  final int defaultAmount;

  /// 「即将耗尽」提醒开关（默认开）
  final bool remindNear;

  /// 「即将耗尽」提醒阈值（百分比，50-95，默认 90）
  final int nearThreshold;

  /// 使用率首次达到 100% 时的「已经超支」提醒（默认开）
  final bool remindOver;
  final int createdAt;
  final int updatedAt;
  const BudgetPlan({
    required this.id,
    required this.name,
    required this.defaultAmount,
    required this.remindNear,
    required this.nearThreshold,
    required this.remindOver,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['default_amount'] = Variable<int>(defaultAmount);
    map['remind_near'] = Variable<bool>(remindNear);
    map['near_threshold'] = Variable<int>(nearThreshold);
    map['remind_over'] = Variable<bool>(remindOver);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetPlansCompanion toCompanion(bool nullToAbsent) {
    return BudgetPlansCompanion(
      id: Value(id),
      name: Value(name),
      defaultAmount: Value(defaultAmount),
      remindNear: Value(remindNear),
      nearThreshold: Value(nearThreshold),
      remindOver: Value(remindOver),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetPlan(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      defaultAmount: serializer.fromJson<int>(json['defaultAmount']),
      remindNear: serializer.fromJson<bool>(json['remindNear']),
      nearThreshold: serializer.fromJson<int>(json['nearThreshold']),
      remindOver: serializer.fromJson<bool>(json['remindOver']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'defaultAmount': serializer.toJson<int>(defaultAmount),
      'remindNear': serializer.toJson<bool>(remindNear),
      'nearThreshold': serializer.toJson<int>(nearThreshold),
      'remindOver': serializer.toJson<bool>(remindOver),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BudgetPlan copyWith({
    String? id,
    String? name,
    int? defaultAmount,
    bool? remindNear,
    int? nearThreshold,
    bool? remindOver,
    int? createdAt,
    int? updatedAt,
  }) => BudgetPlan(
    id: id ?? this.id,
    name: name ?? this.name,
    defaultAmount: defaultAmount ?? this.defaultAmount,
    remindNear: remindNear ?? this.remindNear,
    nearThreshold: nearThreshold ?? this.nearThreshold,
    remindOver: remindOver ?? this.remindOver,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetPlan copyWithCompanion(BudgetPlansCompanion data) {
    return BudgetPlan(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      defaultAmount: data.defaultAmount.present
          ? data.defaultAmount.value
          : this.defaultAmount,
      remindNear: data.remindNear.present
          ? data.remindNear.value
          : this.remindNear,
      nearThreshold: data.nearThreshold.present
          ? data.nearThreshold.value
          : this.nearThreshold,
      remindOver: data.remindOver.present
          ? data.remindOver.value
          : this.remindOver,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetPlan(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultAmount: $defaultAmount, ')
          ..write('remindNear: $remindNear, ')
          ..write('nearThreshold: $nearThreshold, ')
          ..write('remindOver: $remindOver, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    defaultAmount,
    remindNear,
    nearThreshold,
    remindOver,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetPlan &&
          other.id == this.id &&
          other.name == this.name &&
          other.defaultAmount == this.defaultAmount &&
          other.remindNear == this.remindNear &&
          other.nearThreshold == this.nearThreshold &&
          other.remindOver == this.remindOver &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BudgetPlansCompanion extends UpdateCompanion<BudgetPlan> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> defaultAmount;
  final Value<bool> remindNear;
  final Value<int> nearThreshold;
  final Value<bool> remindOver;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetPlansCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.defaultAmount = const Value.absent(),
    this.remindNear = const Value.absent(),
    this.nearThreshold = const Value.absent(),
    this.remindOver = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetPlansCompanion.insert({
    required String id,
    required String name,
    required int defaultAmount,
    this.remindNear = const Value.absent(),
    this.nearThreshold = const Value.absent(),
    this.remindOver = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       defaultAmount = Value(defaultAmount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetPlan> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? defaultAmount,
    Expression<bool>? remindNear,
    Expression<int>? nearThreshold,
    Expression<bool>? remindOver,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (defaultAmount != null) 'default_amount': defaultAmount,
      if (remindNear != null) 'remind_near': remindNear,
      if (nearThreshold != null) 'near_threshold': nearThreshold,
      if (remindOver != null) 'remind_over': remindOver,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetPlansCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? defaultAmount,
    Value<bool>? remindNear,
    Value<int>? nearThreshold,
    Value<bool>? remindOver,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetPlansCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      defaultAmount: defaultAmount ?? this.defaultAmount,
      remindNear: remindNear ?? this.remindNear,
      nearThreshold: nearThreshold ?? this.nearThreshold,
      remindOver: remindOver ?? this.remindOver,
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
    if (defaultAmount.present) {
      map['default_amount'] = Variable<int>(defaultAmount.value);
    }
    if (remindNear.present) {
      map['remind_near'] = Variable<bool>(remindNear.value);
    }
    if (nearThreshold.present) {
      map['near_threshold'] = Variable<int>(nearThreshold.value);
    }
    if (remindOver.present) {
      map['remind_over'] = Variable<bool>(remindOver.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetPlansCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('defaultAmount: $defaultAmount, ')
          ..write('remindNear: $remindNear, ')
          ..write('nearThreshold: $nearThreshold, ')
          ..write('remindOver: $remindOver, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetConfigsTable extends BudgetConfigs
    with TableInfo<$BudgetConfigsTable, BudgetConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveYearMeta = const VerificationMeta(
    'effectiveYear',
  );
  @override
  late final GeneratedColumn<int> effectiveYear = GeneratedColumn<int>(
    'effective_year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveMonthMeta = const VerificationMeta(
    'effectiveMonth',
  );
  @override
  late final GeneratedColumn<int> effectiveMonth = GeneratedColumn<int>(
    'effective_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    effectiveYear,
    effectiveMonth,
    amount,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('effective_year')) {
      context.handle(
        _effectiveYearMeta,
        effectiveYear.isAcceptableOrUnknown(
          data['effective_year']!,
          _effectiveYearMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveYearMeta);
    }
    if (data.containsKey('effective_month')) {
      context.handle(
        _effectiveMonthMeta,
        effectiveMonth.isAcceptableOrUnknown(
          data['effective_month']!,
          _effectiveMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveMonthMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {planId, effectiveYear, effectiveMonth},
  ];
  @override
  BudgetConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      effectiveYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}effective_year'],
      )!,
      effectiveMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}effective_month'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetConfigsTable createAlias(String alias) {
    return $BudgetConfigsTable(attachedDatabase, alias);
  }
}

class BudgetConfig extends DataClass implements Insertable<BudgetConfig> {
  final String id;
  final String planId;
  final int effectiveYear;
  final int effectiveMonth;
  final int amount;
  final int createdAt;
  final int updatedAt;
  const BudgetConfig({
    required this.id,
    required this.planId,
    required this.effectiveYear,
    required this.effectiveMonth,
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['effective_year'] = Variable<int>(effectiveYear);
    map['effective_month'] = Variable<int>(effectiveMonth);
    map['amount'] = Variable<int>(amount);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetConfigsCompanion toCompanion(bool nullToAbsent) {
    return BudgetConfigsCompanion(
      id: Value(id),
      planId: Value(planId),
      effectiveYear: Value(effectiveYear),
      effectiveMonth: Value(effectiveMonth),
      amount: Value(amount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetConfig(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      effectiveYear: serializer.fromJson<int>(json['effectiveYear']),
      effectiveMonth: serializer.fromJson<int>(json['effectiveMonth']),
      amount: serializer.fromJson<int>(json['amount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'effectiveYear': serializer.toJson<int>(effectiveYear),
      'effectiveMonth': serializer.toJson<int>(effectiveMonth),
      'amount': serializer.toJson<int>(amount),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BudgetConfig copyWith({
    String? id,
    String? planId,
    int? effectiveYear,
    int? effectiveMonth,
    int? amount,
    int? createdAt,
    int? updatedAt,
  }) => BudgetConfig(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    effectiveYear: effectiveYear ?? this.effectiveYear,
    effectiveMonth: effectiveMonth ?? this.effectiveMonth,
    amount: amount ?? this.amount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetConfig copyWithCompanion(BudgetConfigsCompanion data) {
    return BudgetConfig(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      effectiveYear: data.effectiveYear.present
          ? data.effectiveYear.value
          : this.effectiveYear,
      effectiveMonth: data.effectiveMonth.present
          ? data.effectiveMonth.value
          : this.effectiveMonth,
      amount: data.amount.present ? data.amount.value : this.amount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetConfig(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('effectiveYear: $effectiveYear, ')
          ..write('effectiveMonth: $effectiveMonth, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    effectiveYear,
    effectiveMonth,
    amount,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetConfig &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.effectiveYear == this.effectiveYear &&
          other.effectiveMonth == this.effectiveMonth &&
          other.amount == this.amount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BudgetConfigsCompanion extends UpdateCompanion<BudgetConfig> {
  final Value<String> id;
  final Value<String> planId;
  final Value<int> effectiveYear;
  final Value<int> effectiveMonth;
  final Value<int> amount;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetConfigsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.effectiveYear = const Value.absent(),
    this.effectiveMonth = const Value.absent(),
    this.amount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetConfigsCompanion.insert({
    required String id,
    required String planId,
    required int effectiveYear,
    required int effectiveMonth,
    required int amount,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       effectiveYear = Value(effectiveYear),
       effectiveMonth = Value(effectiveMonth),
       amount = Value(amount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetConfig> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<int>? effectiveYear,
    Expression<int>? effectiveMonth,
    Expression<int>? amount,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (effectiveYear != null) 'effective_year': effectiveYear,
      if (effectiveMonth != null) 'effective_month': effectiveMonth,
      if (amount != null) 'amount': amount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetConfigsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<int>? effectiveYear,
    Value<int>? effectiveMonth,
    Value<int>? amount,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetConfigsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      effectiveYear: effectiveYear ?? this.effectiveYear,
      effectiveMonth: effectiveMonth ?? this.effectiveMonth,
      amount: amount ?? this.amount,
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
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (effectiveYear.present) {
      map['effective_year'] = Variable<int>(effectiveYear.value);
    }
    if (effectiveMonth.present) {
      map['effective_month'] = Variable<int>(effectiveMonth.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetConfigsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('effectiveYear: $effectiveYear, ')
          ..write('effectiveMonth: $effectiveMonth, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetMonthsTable extends BudgetMonths
    with TableInfo<$BudgetMonthsTable, BudgetMonth> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetMonthsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<int> month = GeneratedColumn<int>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    year,
    month,
    amount,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_months';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetMonth> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {planId, year, month},
  ];
  @override
  BudgetMonth map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetMonth(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetMonthsTable createAlias(String alias) {
    return $BudgetMonthsTable(attachedDatabase, alias);
  }
}

class BudgetMonth extends DataClass implements Insertable<BudgetMonth> {
  final String id;
  final String planId;
  final int year;
  final int month;
  final int amount;
  final int createdAt;
  final int updatedAt;
  const BudgetMonth({
    required this.id,
    required this.planId,
    required this.year,
    required this.month,
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['year'] = Variable<int>(year);
    map['month'] = Variable<int>(month);
    map['amount'] = Variable<int>(amount);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetMonthsCompanion toCompanion(bool nullToAbsent) {
    return BudgetMonthsCompanion(
      id: Value(id),
      planId: Value(planId),
      year: Value(year),
      month: Value(month),
      amount: Value(amount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetMonth.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetMonth(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      year: serializer.fromJson<int>(json['year']),
      month: serializer.fromJson<int>(json['month']),
      amount: serializer.fromJson<int>(json['amount']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'year': serializer.toJson<int>(year),
      'month': serializer.toJson<int>(month),
      'amount': serializer.toJson<int>(amount),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BudgetMonth copyWith({
    String? id,
    String? planId,
    int? year,
    int? month,
    int? amount,
    int? createdAt,
    int? updatedAt,
  }) => BudgetMonth(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    year: year ?? this.year,
    month: month ?? this.month,
    amount: amount ?? this.amount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetMonth copyWithCompanion(BudgetMonthsCompanion data) {
    return BudgetMonth(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      amount: data.amount.present ? data.amount.value : this.amount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetMonth(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, planId, year, month, amount, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetMonth &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.year == this.year &&
          other.month == this.month &&
          other.amount == this.amount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BudgetMonthsCompanion extends UpdateCompanion<BudgetMonth> {
  final Value<String> id;
  final Value<String> planId;
  final Value<int> year;
  final Value<int> month;
  final Value<int> amount;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetMonthsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.amount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetMonthsCompanion.insert({
    required String id,
    required String planId,
    required int year,
    required int month,
    required int amount,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       year = Value(year),
       month = Value(month),
       amount = Value(amount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetMonth> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<int>? year,
    Expression<int>? month,
    Expression<int>? amount,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (amount != null) 'amount': amount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetMonthsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<int>? year,
    Value<int>? month,
    Value<int>? amount,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetMonthsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      year: year ?? this.year,
      month: month ?? this.month,
      amount: amount ?? this.amount,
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
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<int>(month.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetMonthsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('amount: $amount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetAllocationsTable extends BudgetAllocations
    with TableInfo<$BudgetAllocationsTable, BudgetAllocation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetAllocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerTypeMeta = const VerificationMeta(
    'ownerType',
  );
  @override
  late final GeneratedColumn<String> ownerType = GeneratedColumn<String>(
    'owner_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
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
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    planId,
    ownerType,
    ownerId,
    categoryId,
    amount,
    sort,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_allocations';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetAllocation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('owner_type')) {
      context.handle(
        _ownerTypeMeta,
        ownerType.isAcceptableOrUnknown(data['owner_type']!, _ownerTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerTypeMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('sort')) {
      context.handle(
        _sortMeta,
        sort.isAcceptableOrUnknown(data['sort']!, _sortMeta),
      );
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {ownerId, categoryId},
  ];
  @override
  BudgetAllocation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetAllocation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      ownerType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_type'],
      )!,
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      sort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetAllocationsTable createAlias(String alias) {
    return $BudgetAllocationsTable(attachedDatabase, alias);
  }
}

class BudgetAllocation extends DataClass
    implements Insertable<BudgetAllocation> {
  final String id;
  final String planId;
  final String ownerType;
  final String ownerId;
  final String categoryId;
  final int amount;
  final int sort;
  final int createdAt;
  final int updatedAt;
  const BudgetAllocation({
    required this.id,
    required this.planId,
    required this.ownerType,
    required this.ownerId,
    required this.categoryId,
    required this.amount,
    required this.sort,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['owner_type'] = Variable<String>(ownerType);
    map['owner_id'] = Variable<String>(ownerId);
    map['category_id'] = Variable<String>(categoryId);
    map['amount'] = Variable<int>(amount);
    map['sort'] = Variable<int>(sort);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetAllocationsCompanion toCompanion(bool nullToAbsent) {
    return BudgetAllocationsCompanion(
      id: Value(id),
      planId: Value(planId),
      ownerType: Value(ownerType),
      ownerId: Value(ownerId),
      categoryId: Value(categoryId),
      amount: Value(amount),
      sort: Value(sort),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetAllocation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetAllocation(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      ownerType: serializer.fromJson<String>(json['ownerType']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      amount: serializer.fromJson<int>(json['amount']),
      sort: serializer.fromJson<int>(json['sort']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'ownerType': serializer.toJson<String>(ownerType),
      'ownerId': serializer.toJson<String>(ownerId),
      'categoryId': serializer.toJson<String>(categoryId),
      'amount': serializer.toJson<int>(amount),
      'sort': serializer.toJson<int>(sort),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BudgetAllocation copyWith({
    String? id,
    String? planId,
    String? ownerType,
    String? ownerId,
    String? categoryId,
    int? amount,
    int? sort,
    int? createdAt,
    int? updatedAt,
  }) => BudgetAllocation(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    ownerType: ownerType ?? this.ownerType,
    ownerId: ownerId ?? this.ownerId,
    categoryId: categoryId ?? this.categoryId,
    amount: amount ?? this.amount,
    sort: sort ?? this.sort,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetAllocation copyWithCompanion(BudgetAllocationsCompanion data) {
    return BudgetAllocation(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      ownerType: data.ownerType.present ? data.ownerType.value : this.ownerType,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amount: data.amount.present ? data.amount.value : this.amount,
      sort: data.sort.present ? data.sort.value : this.sort,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetAllocation(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('ownerType: $ownerType, ')
          ..write('ownerId: $ownerId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    ownerType,
    ownerId,
    categoryId,
    amount,
    sort,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetAllocation &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.ownerType == this.ownerType &&
          other.ownerId == this.ownerId &&
          other.categoryId == this.categoryId &&
          other.amount == this.amount &&
          other.sort == this.sort &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BudgetAllocationsCompanion extends UpdateCompanion<BudgetAllocation> {
  final Value<String> id;
  final Value<String> planId;
  final Value<String> ownerType;
  final Value<String> ownerId;
  final Value<String> categoryId;
  final Value<int> amount;
  final Value<int> sort;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BudgetAllocationsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.ownerType = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amount = const Value.absent(),
    this.sort = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetAllocationsCompanion.insert({
    required String id,
    required String planId,
    required String ownerType,
    required String ownerId,
    required String categoryId,
    required int amount,
    this.sort = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       ownerType = Value(ownerType),
       ownerId = Value(ownerId),
       categoryId = Value(categoryId),
       amount = Value(amount),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetAllocation> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<String>? ownerType,
    Expression<String>? ownerId,
    Expression<String>? categoryId,
    Expression<int>? amount,
    Expression<int>? sort,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (ownerType != null) 'owner_type': ownerType,
      if (ownerId != null) 'owner_id': ownerId,
      if (categoryId != null) 'category_id': categoryId,
      if (amount != null) 'amount': amount,
      if (sort != null) 'sort': sort,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetAllocationsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<String>? ownerType,
    Value<String>? ownerId,
    Value<String>? categoryId,
    Value<int>? amount,
    Value<int>? sort,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return BudgetAllocationsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      ownerType: ownerType ?? this.ownerType,
      ownerId: ownerId ?? this.ownerId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      sort: sort ?? this.sort,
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
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (ownerType.present) {
      map['owner_type'] = Variable<String>(ownerType.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetAllocationsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('ownerType: $ownerType, ')
          ..write('ownerId: $ownerId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('sort: $sort, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetReminderEventsTable extends BudgetReminderEvents
    with TableInfo<$BudgetReminderEventsTable, BudgetReminderEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetReminderEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodKeyMeta = const VerificationMeta(
    'periodKey',
  );
  @override
  late final GeneratedColumn<String> periodKey = GeneratedColumn<String>(
    'period_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetTypeMeta = const VerificationMeta(
    'targetType',
  );
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
    'target_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetNameMeta = const VerificationMeta(
    'targetName',
  );
  @override
  late final GeneratedColumn<String> targetName = GeneratedColumn<String>(
    'target_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _budgetAmountMeta = const VerificationMeta(
    'budgetAmount',
  );
  @override
  late final GeneratedColumn<int> budgetAmount = GeneratedColumn<int>(
    'budget_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _spentMeta = const VerificationMeta('spent');
  @override
  late final GeneratedColumn<int> spent = GeneratedColumn<int>(
    'spent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratioBpMeta = const VerificationMeta(
    'ratioBp',
  );
  @override
  late final GeneratedColumn<int> ratioBp = GeneratedColumn<int>(
    'ratio_bp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggeredAtMeta = const VerificationMeta(
    'triggeredAt',
  );
  @override
  late final GeneratedColumn<int> triggeredAt = GeneratedColumn<int>(
    'triggered_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
    planId,
    scope,
    periodKey,
    targetType,
    targetId,
    targetName,
    level,
    budgetAmount,
    spent,
    ratioBp,
    batchId,
    triggeredAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_reminder_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetReminderEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('period_key')) {
      context.handle(
        _periodKeyMeta,
        periodKey.isAcceptableOrUnknown(data['period_key']!, _periodKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_periodKeyMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
        _targetTypeMeta,
        targetType.isAcceptableOrUnknown(data['target_type']!, _targetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('target_name')) {
      context.handle(
        _targetNameMeta,
        targetName.isAcceptableOrUnknown(data['target_name']!, _targetNameMeta),
      );
    } else if (isInserting) {
      context.missing(_targetNameMeta);
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('budget_amount')) {
      context.handle(
        _budgetAmountMeta,
        budgetAmount.isAcceptableOrUnknown(
          data['budget_amount']!,
          _budgetAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_budgetAmountMeta);
    }
    if (data.containsKey('spent')) {
      context.handle(
        _spentMeta,
        spent.isAcceptableOrUnknown(data['spent']!, _spentMeta),
      );
    } else if (isInserting) {
      context.missing(_spentMeta);
    }
    if (data.containsKey('ratio_bp')) {
      context.handle(
        _ratioBpMeta,
        ratioBp.isAcceptableOrUnknown(data['ratio_bp']!, _ratioBpMeta),
      );
    } else if (isInserting) {
      context.missing(_ratioBpMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('triggered_at')) {
      context.handle(
        _triggeredAtMeta,
        triggeredAt.isAcceptableOrUnknown(
          data['triggered_at']!,
          _triggeredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggeredAtMeta);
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
  BudgetReminderEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetReminderEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      periodKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_key'],
      )!,
      targetType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      targetName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_name'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      budgetAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}budget_amount'],
      )!,
      spent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spent'],
      )!,
      ratioBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ratio_bp'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      triggeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}triggered_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BudgetReminderEventsTable createAlias(String alias) {
    return $BudgetReminderEventsTable(attachedDatabase, alias);
  }
}

class BudgetReminderEvent extends DataClass
    implements Insertable<BudgetReminderEvent> {
  final String id;
  final String planId;
  final String scope;
  final String periodKey;

  /// total = 总预算；category = 分类预算
  final String targetType;

  /// 空串表示总预算；否则为分类 id
  final String targetId;

  /// 触发时的名称快照（分类改名后仍能如实展示当时那条提醒）
  final String targetName;

  /// 90 = 即将耗尽；100 = 已超支
  final int level;
  final int budgetAmount;
  final int spent;

  /// 使用率 × 10000（10000 = 100%）
  final int ratioBp;

  /// 同一次评估触发的提醒共用 batchId，展示层据此合并成一条动态
  final String batchId;
  final int triggeredAt;
  final int createdAt;
  const BudgetReminderEvent({
    required this.id,
    required this.planId,
    required this.scope,
    required this.periodKey,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.level,
    required this.budgetAmount,
    required this.spent,
    required this.ratioBp,
    required this.batchId,
    required this.triggeredAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['scope'] = Variable<String>(scope);
    map['period_key'] = Variable<String>(periodKey);
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    map['target_name'] = Variable<String>(targetName);
    map['level'] = Variable<int>(level);
    map['budget_amount'] = Variable<int>(budgetAmount);
    map['spent'] = Variable<int>(spent);
    map['ratio_bp'] = Variable<int>(ratioBp);
    map['batch_id'] = Variable<String>(batchId);
    map['triggered_at'] = Variable<int>(triggeredAt);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  BudgetReminderEventsCompanion toCompanion(bool nullToAbsent) {
    return BudgetReminderEventsCompanion(
      id: Value(id),
      planId: Value(planId),
      scope: Value(scope),
      periodKey: Value(periodKey),
      targetType: Value(targetType),
      targetId: Value(targetId),
      targetName: Value(targetName),
      level: Value(level),
      budgetAmount: Value(budgetAmount),
      spent: Value(spent),
      ratioBp: Value(ratioBp),
      batchId: Value(batchId),
      triggeredAt: Value(triggeredAt),
      createdAt: Value(createdAt),
    );
  }

  factory BudgetReminderEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetReminderEvent(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      scope: serializer.fromJson<String>(json['scope']),
      periodKey: serializer.fromJson<String>(json['periodKey']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      targetName: serializer.fromJson<String>(json['targetName']),
      level: serializer.fromJson<int>(json['level']),
      budgetAmount: serializer.fromJson<int>(json['budgetAmount']),
      spent: serializer.fromJson<int>(json['spent']),
      ratioBp: serializer.fromJson<int>(json['ratioBp']),
      batchId: serializer.fromJson<String>(json['batchId']),
      triggeredAt: serializer.fromJson<int>(json['triggeredAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'scope': serializer.toJson<String>(scope),
      'periodKey': serializer.toJson<String>(periodKey),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'targetName': serializer.toJson<String>(targetName),
      'level': serializer.toJson<int>(level),
      'budgetAmount': serializer.toJson<int>(budgetAmount),
      'spent': serializer.toJson<int>(spent),
      'ratioBp': serializer.toJson<int>(ratioBp),
      'batchId': serializer.toJson<String>(batchId),
      'triggeredAt': serializer.toJson<int>(triggeredAt),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BudgetReminderEvent copyWith({
    String? id,
    String? planId,
    String? scope,
    String? periodKey,
    String? targetType,
    String? targetId,
    String? targetName,
    int? level,
    int? budgetAmount,
    int? spent,
    int? ratioBp,
    String? batchId,
    int? triggeredAt,
    int? createdAt,
  }) => BudgetReminderEvent(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    scope: scope ?? this.scope,
    periodKey: periodKey ?? this.periodKey,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    targetName: targetName ?? this.targetName,
    level: level ?? this.level,
    budgetAmount: budgetAmount ?? this.budgetAmount,
    spent: spent ?? this.spent,
    ratioBp: ratioBp ?? this.ratioBp,
    batchId: batchId ?? this.batchId,
    triggeredAt: triggeredAt ?? this.triggeredAt,
    createdAt: createdAt ?? this.createdAt,
  );
  BudgetReminderEvent copyWithCompanion(BudgetReminderEventsCompanion data) {
    return BudgetReminderEvent(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      scope: data.scope.present ? data.scope.value : this.scope,
      periodKey: data.periodKey.present ? data.periodKey.value : this.periodKey,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      targetName: data.targetName.present
          ? data.targetName.value
          : this.targetName,
      level: data.level.present ? data.level.value : this.level,
      budgetAmount: data.budgetAmount.present
          ? data.budgetAmount.value
          : this.budgetAmount,
      spent: data.spent.present ? data.spent.value : this.spent,
      ratioBp: data.ratioBp.present ? data.ratioBp.value : this.ratioBp,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      triggeredAt: data.triggeredAt.present
          ? data.triggeredAt.value
          : this.triggeredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetReminderEvent(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('scope: $scope, ')
          ..write('periodKey: $periodKey, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('targetName: $targetName, ')
          ..write('level: $level, ')
          ..write('budgetAmount: $budgetAmount, ')
          ..write('spent: $spent, ')
          ..write('ratioBp: $ratioBp, ')
          ..write('batchId: $batchId, ')
          ..write('triggeredAt: $triggeredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    planId,
    scope,
    periodKey,
    targetType,
    targetId,
    targetName,
    level,
    budgetAmount,
    spent,
    ratioBp,
    batchId,
    triggeredAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetReminderEvent &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.scope == this.scope &&
          other.periodKey == this.periodKey &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.targetName == this.targetName &&
          other.level == this.level &&
          other.budgetAmount == this.budgetAmount &&
          other.spent == this.spent &&
          other.ratioBp == this.ratioBp &&
          other.batchId == this.batchId &&
          other.triggeredAt == this.triggeredAt &&
          other.createdAt == this.createdAt);
}

class BudgetReminderEventsCompanion
    extends UpdateCompanion<BudgetReminderEvent> {
  final Value<String> id;
  final Value<String> planId;
  final Value<String> scope;
  final Value<String> periodKey;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<String> targetName;
  final Value<int> level;
  final Value<int> budgetAmount;
  final Value<int> spent;
  final Value<int> ratioBp;
  final Value<String> batchId;
  final Value<int> triggeredAt;
  final Value<int> createdAt;
  final Value<int> rowid;
  const BudgetReminderEventsCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.scope = const Value.absent(),
    this.periodKey = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.targetName = const Value.absent(),
    this.level = const Value.absent(),
    this.budgetAmount = const Value.absent(),
    this.spent = const Value.absent(),
    this.ratioBp = const Value.absent(),
    this.batchId = const Value.absent(),
    this.triggeredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetReminderEventsCompanion.insert({
    required String id,
    required String planId,
    required String scope,
    required String periodKey,
    required String targetType,
    required String targetId,
    required String targetName,
    required int level,
    required int budgetAmount,
    required int spent,
    required int ratioBp,
    required String batchId,
    required int triggeredAt,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       scope = Value(scope),
       periodKey = Value(periodKey),
       targetType = Value(targetType),
       targetId = Value(targetId),
       targetName = Value(targetName),
       level = Value(level),
       budgetAmount = Value(budgetAmount),
       spent = Value(spent),
       ratioBp = Value(ratioBp),
       batchId = Value(batchId),
       triggeredAt = Value(triggeredAt),
       createdAt = Value(createdAt);
  static Insertable<BudgetReminderEvent> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<String>? scope,
    Expression<String>? periodKey,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? targetName,
    Expression<int>? level,
    Expression<int>? budgetAmount,
    Expression<int>? spent,
    Expression<int>? ratioBp,
    Expression<String>? batchId,
    Expression<int>? triggeredAt,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (scope != null) 'scope': scope,
      if (periodKey != null) 'period_key': periodKey,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (targetName != null) 'target_name': targetName,
      if (level != null) 'level': level,
      if (budgetAmount != null) 'budget_amount': budgetAmount,
      if (spent != null) 'spent': spent,
      if (ratioBp != null) 'ratio_bp': ratioBp,
      if (batchId != null) 'batch_id': batchId,
      if (triggeredAt != null) 'triggered_at': triggeredAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetReminderEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<String>? scope,
    Value<String>? periodKey,
    Value<String>? targetType,
    Value<String>? targetId,
    Value<String>? targetName,
    Value<int>? level,
    Value<int>? budgetAmount,
    Value<int>? spent,
    Value<int>? ratioBp,
    Value<String>? batchId,
    Value<int>? triggeredAt,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return BudgetReminderEventsCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      scope: scope ?? this.scope,
      periodKey: periodKey ?? this.periodKey,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      targetName: targetName ?? this.targetName,
      level: level ?? this.level,
      budgetAmount: budgetAmount ?? this.budgetAmount,
      spent: spent ?? this.spent,
      ratioBp: ratioBp ?? this.ratioBp,
      batchId: batchId ?? this.batchId,
      triggeredAt: triggeredAt ?? this.triggeredAt,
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
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (periodKey.present) {
      map['period_key'] = Variable<String>(periodKey.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (targetName.present) {
      map['target_name'] = Variable<String>(targetName.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (budgetAmount.present) {
      map['budget_amount'] = Variable<int>(budgetAmount.value);
    }
    if (spent.present) {
      map['spent'] = Variable<int>(spent.value);
    }
    if (ratioBp.present) {
      map['ratio_bp'] = Variable<int>(ratioBp.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (triggeredAt.present) {
      map['triggered_at'] = Variable<int>(triggeredAt.value);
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
    return (StringBuffer('BudgetReminderEventsCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('scope: $scope, ')
          ..write('periodKey: $periodKey, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('targetName: $targetName, ')
          ..write('level: $level, ')
          ..write('budgetAmount: $budgetAmount, ')
          ..write('spent: $spent, ')
          ..write('ratioBp: $ratioBp, ')
          ..write('batchId: $batchId, ')
          ..write('triggeredAt: $triggeredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetMutesTable extends BudgetMutes
    with TableInfo<$BudgetMutesTable, BudgetMute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetMutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planIdMeta = const VerificationMeta('planId');
  @override
  late final GeneratedColumn<String> planId = GeneratedColumn<String>(
    'plan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodKeyMeta = const VerificationMeta(
    'periodKey',
  );
  @override
  late final GeneratedColumn<String> periodKey = GeneratedColumn<String>(
    'period_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _untilMeta = const VerificationMeta('until');
  @override
  late final GeneratedColumn<int> until = GeneratedColumn<int>(
    'until',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
    planId,
    scope,
    periodKey,
    until,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_mutes';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetMute> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plan_id')) {
      context.handle(
        _planIdMeta,
        planId.isAcceptableOrUnknown(data['plan_id']!, _planIdMeta),
      );
    } else if (isInserting) {
      context.missing(_planIdMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('period_key')) {
      context.handle(
        _periodKeyMeta,
        periodKey.isAcceptableOrUnknown(data['period_key']!, _periodKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_periodKeyMeta);
    }
    if (data.containsKey('until')) {
      context.handle(
        _untilMeta,
        until.isAcceptableOrUnknown(data['until']!, _untilMeta),
      );
    } else if (isInserting) {
      context.missing(_untilMeta);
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {planId, scope, periodKey},
  ];
  @override
  BudgetMute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetMute(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      planId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_id'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      periodKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_key'],
      )!,
      until: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}until'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BudgetMutesTable createAlias(String alias) {
    return $BudgetMutesTable(attachedDatabase, alias);
  }
}

class BudgetMute extends DataClass implements Insertable<BudgetMute> {
  final String id;
  final String planId;
  final String scope;
  final String periodKey;

  /// 免打扰截止时间（毫秒，等于对应自然周期结束时刻）
  final int until;
  final int createdAt;
  const BudgetMute({
    required this.id,
    required this.planId,
    required this.scope,
    required this.periodKey,
    required this.until,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plan_id'] = Variable<String>(planId);
    map['scope'] = Variable<String>(scope);
    map['period_key'] = Variable<String>(periodKey);
    map['until'] = Variable<int>(until);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  BudgetMutesCompanion toCompanion(bool nullToAbsent) {
    return BudgetMutesCompanion(
      id: Value(id),
      planId: Value(planId),
      scope: Value(scope),
      periodKey: Value(periodKey),
      until: Value(until),
      createdAt: Value(createdAt),
    );
  }

  factory BudgetMute.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetMute(
      id: serializer.fromJson<String>(json['id']),
      planId: serializer.fromJson<String>(json['planId']),
      scope: serializer.fromJson<String>(json['scope']),
      periodKey: serializer.fromJson<String>(json['periodKey']),
      until: serializer.fromJson<int>(json['until']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'planId': serializer.toJson<String>(planId),
      'scope': serializer.toJson<String>(scope),
      'periodKey': serializer.toJson<String>(periodKey),
      'until': serializer.toJson<int>(until),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  BudgetMute copyWith({
    String? id,
    String? planId,
    String? scope,
    String? periodKey,
    int? until,
    int? createdAt,
  }) => BudgetMute(
    id: id ?? this.id,
    planId: planId ?? this.planId,
    scope: scope ?? this.scope,
    periodKey: periodKey ?? this.periodKey,
    until: until ?? this.until,
    createdAt: createdAt ?? this.createdAt,
  );
  BudgetMute copyWithCompanion(BudgetMutesCompanion data) {
    return BudgetMute(
      id: data.id.present ? data.id.value : this.id,
      planId: data.planId.present ? data.planId.value : this.planId,
      scope: data.scope.present ? data.scope.value : this.scope,
      periodKey: data.periodKey.present ? data.periodKey.value : this.periodKey,
      until: data.until.present ? data.until.value : this.until,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetMute(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('scope: $scope, ')
          ..write('periodKey: $periodKey, ')
          ..write('until: $until, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, planId, scope, periodKey, until, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetMute &&
          other.id == this.id &&
          other.planId == this.planId &&
          other.scope == this.scope &&
          other.periodKey == this.periodKey &&
          other.until == this.until &&
          other.createdAt == this.createdAt);
}

class BudgetMutesCompanion extends UpdateCompanion<BudgetMute> {
  final Value<String> id;
  final Value<String> planId;
  final Value<String> scope;
  final Value<String> periodKey;
  final Value<int> until;
  final Value<int> createdAt;
  final Value<int> rowid;
  const BudgetMutesCompanion({
    this.id = const Value.absent(),
    this.planId = const Value.absent(),
    this.scope = const Value.absent(),
    this.periodKey = const Value.absent(),
    this.until = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetMutesCompanion.insert({
    required String id,
    required String planId,
    required String scope,
    required String periodKey,
    required int until,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       planId = Value(planId),
       scope = Value(scope),
       periodKey = Value(periodKey),
       until = Value(until),
       createdAt = Value(createdAt);
  static Insertable<BudgetMute> custom({
    Expression<String>? id,
    Expression<String>? planId,
    Expression<String>? scope,
    Expression<String>? periodKey,
    Expression<int>? until,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (planId != null) 'plan_id': planId,
      if (scope != null) 'scope': scope,
      if (periodKey != null) 'period_key': periodKey,
      if (until != null) 'until': until,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetMutesCompanion copyWith({
    Value<String>? id,
    Value<String>? planId,
    Value<String>? scope,
    Value<String>? periodKey,
    Value<int>? until,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return BudgetMutesCompanion(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      scope: scope ?? this.scope,
      periodKey: periodKey ?? this.periodKey,
      until: until ?? this.until,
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
    if (planId.present) {
      map['plan_id'] = Variable<String>(planId.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (periodKey.present) {
      map['period_key'] = Variable<String>(periodKey.value);
    }
    if (until.present) {
      map['until'] = Variable<int>(until.value);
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
    return (StringBuffer('BudgetMutesCompanion(')
          ..write('id: $id, ')
          ..write('planId: $planId, ')
          ..write('scope: $scope, ')
          ..write('periodKey: $periodKey, ')
          ..write('until: $until, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $TagGroupsTable tagGroups = $TagGroupsTable(this);
  late final $BillsTable bills = $BillsTable(this);
  late final $BillTagsTable billTags = $BillTagsTable(this);
  late final $BillLocationsTable billLocations = $BillLocationsTable(this);
  late final $BillListsTable billLists = $BillListsTable(this);
  late final $BillListItemsTable billListItems = $BillListItemsTable(this);
  late final $BillListSectionsTable billListSections = $BillListSectionsTable(
    this,
  );
  late final $BalanceSnapshotsTable balanceSnapshots = $BalanceSnapshotsTable(
    this,
  );
  late final $TransfersTable transfers = $TransfersTable(this);
  late final $LendsTable lends = $LendsTable(this);
  late final $RefundsTable refunds = $RefundsTable(this);
  late final $ReimbursementsTable reimbursements = $ReimbursementsTable(this);
  late final $InstalmentsTable instalments = $InstalmentsTable(this);
  late final $BudgetsTable budgets = $BudgetsTable(this);
  late final $ImportMappingsTable importMappings = $ImportMappingsTable(this);
  late final $YearReportsTable yearReports = $YearReportsTable(this);
  late final $AutoCaptureDraftsTable autoCaptureDrafts =
      $AutoCaptureDraftsTable(this);
  late final $RecurringRulesTable recurringRules = $RecurringRulesTable(this);
  late final $RecurringExecutionsTable recurringExecutions =
      $RecurringExecutionsTable(this);
  late final $WishesTable wishes = $WishesTable(this);
  late final $WishSavingsTable wishSavings = $WishSavingsTable(this);
  late final $WishPricesTable wishPrices = $WishPricesTable(this);
  late final $WishMilestonesTable wishMilestones = $WishMilestonesTable(this);
  late final $BudgetPlansTable budgetPlans = $BudgetPlansTable(this);
  late final $BudgetConfigsTable budgetConfigs = $BudgetConfigsTable(this);
  late final $BudgetMonthsTable budgetMonths = $BudgetMonthsTable(this);
  late final $BudgetAllocationsTable budgetAllocations =
      $BudgetAllocationsTable(this);
  late final $BudgetReminderEventsTable budgetReminderEvents =
      $BudgetReminderEventsTable(this);
  late final $BudgetMutesTable budgetMutes = $BudgetMutesTable(this);
  late final Index idxAccountsCategory = Index(
    'idx_accounts_category',
    'CREATE INDEX idx_accounts_category ON accounts (category, enabled)',
  );
  late final Index idxCategoriesParent = Index(
    'idx_categories_parent',
    'CREATE INDEX idx_categories_parent ON categories (parent_id)',
  );
  late final Index idxBillsTime = Index(
    'idx_bills_time',
    'CREATE INDEX idx_bills_time ON bills (time)',
  );
  late final Index idxBillsAccount = Index(
    'idx_bills_account',
    'CREATE INDEX idx_bills_account ON bills (account_id)',
  );
  late final Index idxBillsCategory = Index(
    'idx_bills_category',
    'CREATE INDEX idx_bills_category ON bills (category_id)',
  );
  late final Index idxBillTagsTag = Index(
    'idx_bill_tags_tag',
    'CREATE INDEX idx_bill_tags_tag ON bill_tags (tag_id)',
  );
  late final Index idxBillLocationsCity = Index(
    'idx_bill_locations_city',
    'CREATE INDEX idx_bill_locations_city ON bill_locations (city)',
  );
  late final Index idxBillLocationsDistrict = Index(
    'idx_bill_locations_district',
    'CREATE INDEX idx_bill_locations_district ON bill_locations (district)',
  );
  late final Index idxBillListsUpdated = Index(
    'idx_bill_lists_updated',
    'CREATE INDEX idx_bill_lists_updated ON bill_lists (updated_at)',
  );
  late final Index idxBillListItemsBill = Index(
    'idx_bill_list_items_bill',
    'CREATE INDEX idx_bill_list_items_bill ON bill_list_items (bill_id)',
  );
  late final Index idxBillListSectionsList = Index(
    'idx_bill_list_sections_list',
    'CREATE INDEX idx_bill_list_sections_list ON bill_list_sections (list_id)',
  );
  late final Index idxSnapshotsAccount = Index(
    'idx_snapshots_account',
    'CREATE INDEX idx_snapshots_account ON balance_snapshots (account_id, timestamp)',
  );
  late final Index idxTransfersBill = Index(
    'idx_transfers_bill',
    'CREATE INDEX idx_transfers_bill ON transfers (bill_id)',
  );
  late final Index idxMappingsProvider = Index(
    'idx_mappings_provider',
    'CREATE INDEX idx_mappings_provider ON import_mappings (provider, entity_type)',
  );
  late final Index idxRecurringRulesNext = Index(
    'idx_recurring_rules_next',
    'CREATE INDEX idx_recurring_rules_next ON recurring_rules (status, next_run_at)',
  );
  late final Index idxWishSavingsWish = Index(
    'idx_wish_savings_wish',
    'CREATE INDEX idx_wish_savings_wish ON wish_savings (wish_id, created_at)',
  );
  late final Index idxWishPricesWish = Index(
    'idx_wish_prices_wish',
    'CREATE INDEX idx_wish_prices_wish ON wish_prices (wish_id, created_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    categories,
    tags,
    tagGroups,
    bills,
    billTags,
    billLocations,
    billLists,
    billListItems,
    billListSections,
    balanceSnapshots,
    transfers,
    lends,
    refunds,
    reimbursements,
    instalments,
    budgets,
    importMappings,
    yearReports,
    autoCaptureDrafts,
    recurringRules,
    recurringExecutions,
    wishes,
    wishSavings,
    wishPrices,
    wishMilestones,
    budgetPlans,
    budgetConfigs,
    budgetMonths,
    budgetAllocations,
    budgetReminderEvents,
    budgetMutes,
    idxAccountsCategory,
    idxCategoriesParent,
    idxBillsTime,
    idxBillsAccount,
    idxBillsCategory,
    idxBillTagsTag,
    idxBillLocationsCity,
    idxBillLocationsDistrict,
    idxBillListsUpdated,
    idxBillListItemsBill,
    idxBillListSectionsList,
    idxSnapshotsAccount,
    idxTransfersBill,
    idxMappingsProvider,
    idxRecurringRulesNext,
    idxWishSavingsWish,
    idxWishPricesWish,
  ];
}

typedef $$AccountsTableCreateCompanionBuilder =
    AccountsCompanion Function({
      required String id,
      required String name,
      required String category,
      required String type,
      Value<String?> icon,
      Value<String?> color,
      Value<int> initialBalance,
      Value<int> currentBalance,
      Value<String> currency,
      Value<bool> includeInAssets,
      Value<int?> creditLimit,
      Value<String?> cardCode,
      Value<int?> statementDate,
      Value<int?> repaymentDate,
      Value<String?> remark,
      Value<bool> enabled,
      Value<bool> hideAmount,
      Value<int?> yimuAssetId,
      Value<int?> zhouhuAccountId,
      Value<int?> qianjiAssetId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$AccountsTableUpdateCompanionBuilder =
    AccountsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> category,
      Value<String> type,
      Value<String?> icon,
      Value<String?> color,
      Value<int> initialBalance,
      Value<int> currentBalance,
      Value<String> currency,
      Value<bool> includeInAssets,
      Value<int?> creditLimit,
      Value<String?> cardCode,
      Value<int?> statementDate,
      Value<int?> repaymentDate,
      Value<String?> remark,
      Value<bool> enabled,
      Value<bool> hideAmount,
      Value<int?> yimuAssetId,
      Value<int?> zhouhuAccountId,
      Value<int?> qianjiAssetId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get initialBalance => $composableBuilder(
    column: $table.initialBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentBalance => $composableBuilder(
    column: $table.currentBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get includeInAssets => $composableBuilder(
    column: $table.includeInAssets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardCode => $composableBuilder(
    column: $table.cardCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repaymentDate => $composableBuilder(
    column: $table.repaymentDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remark => $composableBuilder(
    column: $table.remark,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hideAmount => $composableBuilder(
    column: $table.hideAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuAssetId => $composableBuilder(
    column: $table.yimuAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get zhouhuAccountId => $composableBuilder(
    column: $table.zhouhuAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qianjiAssetId => $composableBuilder(
    column: $table.qianjiAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get initialBalance => $composableBuilder(
    column: $table.initialBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentBalance => $composableBuilder(
    column: $table.currentBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get includeInAssets => $composableBuilder(
    column: $table.includeInAssets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardCode => $composableBuilder(
    column: $table.cardCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repaymentDate => $composableBuilder(
    column: $table.repaymentDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remark => $composableBuilder(
    column: $table.remark,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hideAmount => $composableBuilder(
    column: $table.hideAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuAssetId => $composableBuilder(
    column: $table.yimuAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get zhouhuAccountId => $composableBuilder(
    column: $table.zhouhuAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qianjiAssetId => $composableBuilder(
    column: $table.qianjiAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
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

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get initialBalance => $composableBuilder(
    column: $table.initialBalance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentBalance => $composableBuilder(
    column: $table.currentBalance,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get includeInAssets => $composableBuilder(
    column: $table.includeInAssets,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cardCode =>
      $composableBuilder(column: $table.cardCode, builder: (column) => column);

  GeneratedColumn<int> get statementDate => $composableBuilder(
    column: $table.statementDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get repaymentDate => $composableBuilder(
    column: $table.repaymentDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remark =>
      $composableBuilder(column: $table.remark, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<bool> get hideAmount => $composableBuilder(
    column: $table.hideAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get yimuAssetId => $composableBuilder(
    column: $table.yimuAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get zhouhuAccountId => $composableBuilder(
    column: $table.zhouhuAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qianjiAssetId => $composableBuilder(
    column: $table.qianjiAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AccountsTable,
          Account,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (Account, BaseReferences<_$AppDatabase, $AccountsTable, Account>),
          Account,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> initialBalance = const Value.absent(),
                Value<int> currentBalance = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> includeInAssets = const Value.absent(),
                Value<int?> creditLimit = const Value.absent(),
                Value<String?> cardCode = const Value.absent(),
                Value<int?> statementDate = const Value.absent(),
                Value<int?> repaymentDate = const Value.absent(),
                Value<String?> remark = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> hideAmount = const Value.absent(),
                Value<int?> yimuAssetId = const Value.absent(),
                Value<int?> zhouhuAccountId = const Value.absent(),
                Value<int?> qianjiAssetId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                category: category,
                type: type,
                icon: icon,
                color: color,
                initialBalance: initialBalance,
                currentBalance: currentBalance,
                currency: currency,
                includeInAssets: includeInAssets,
                creditLimit: creditLimit,
                cardCode: cardCode,
                statementDate: statementDate,
                repaymentDate: repaymentDate,
                remark: remark,
                enabled: enabled,
                hideAmount: hideAmount,
                yimuAssetId: yimuAssetId,
                zhouhuAccountId: zhouhuAccountId,
                qianjiAssetId: qianjiAssetId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String category,
                required String type,
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<int> initialBalance = const Value.absent(),
                Value<int> currentBalance = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<bool> includeInAssets = const Value.absent(),
                Value<int?> creditLimit = const Value.absent(),
                Value<String?> cardCode = const Value.absent(),
                Value<int?> statementDate = const Value.absent(),
                Value<int?> repaymentDate = const Value.absent(),
                Value<String?> remark = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<bool> hideAmount = const Value.absent(),
                Value<int?> yimuAssetId = const Value.absent(),
                Value<int?> zhouhuAccountId = const Value.absent(),
                Value<int?> qianjiAssetId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                category: category,
                type: type,
                icon: icon,
                color: color,
                initialBalance: initialBalance,
                currentBalance: currentBalance,
                currency: currency,
                includeInAssets: includeInAssets,
                creditLimit: creditLimit,
                cardCode: cardCode,
                statementDate: statementDate,
                repaymentDate: repaymentDate,
                remark: remark,
                enabled: enabled,
                hideAmount: hideAmount,
                yimuAssetId: yimuAssetId,
                zhouhuAccountId: zhouhuAccountId,
                qianjiAssetId: qianjiAssetId,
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

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AccountsTable,
      Account,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (Account, BaseReferences<_$AppDatabase, $AccountsTable, Account>),
      Account,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder =
    CategoriesCompanion Function({
      required String id,
      required String type,
      required String name,
      Value<String?> icon,
      Value<String?> color,
      Value<String?> parentId,
      Value<bool> customName,
      Value<bool> defaultSelect,
      Value<int> sort,
      Value<String?> seedKey,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$CategoriesTableUpdateCompanionBuilder =
    CategoriesCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String> name,
      Value<String?> icon,
      Value<String?> color,
      Value<String?> parentId,
      Value<bool> customName,
      Value<bool> defaultSelect,
      Value<int> sort,
      Value<String?> seedKey,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get defaultSelect => $composableBuilder(
    column: $table.defaultSelect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seedKey => $composableBuilder(
    column: $table.seedKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get defaultSelect => $composableBuilder(
    column: $table.defaultSelect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seedKey => $composableBuilder(
    column: $table.seedKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<bool> get customName => $composableBuilder(
    column: $table.customName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get defaultSelect => $composableBuilder(
    column: $table.defaultSelect,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<String> get seedKey =>
      $composableBuilder(column: $table.seedKey, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, BaseReferences<_$AppDatabase, $CategoriesTable, Category>),
          Category,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<bool> customName = const Value.absent(),
                Value<bool> defaultSelect = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<String?> seedKey = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                type: type,
                name: name,
                icon: icon,
                color: color,
                parentId: parentId,
                customName: customName,
                defaultSelect: defaultSelect,
                sort: sort,
                seedKey: seedKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<bool> customName = const Value.absent(),
                Value<bool> defaultSelect = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<String?> seedKey = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                type: type,
                name: name,
                icon: icon,
                color: color,
                parentId: parentId,
                customName: customName,
                defaultSelect: defaultSelect,
                sort: sort,
                seedKey: seedKey,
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

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, BaseReferences<_$AppDatabase, $CategoriesTable, Category>),
      Category,
      PrefetchHooks Function()
    >;
typedef $$TagsTableCreateCompanionBuilder =
    TagsCompanion Function({
      required String id,
      required String name,
      Value<String?> color,
      Value<String?> groupId,
      Value<String?> icon,
      Value<String?> preferCurrency,
      Value<int> sort,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$TagsTableUpdateCompanionBuilder =
    TagsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> color,
      Value<String?> groupId,
      Value<String?> icon,
      Value<String?> preferCurrency,
      Value<int> sort,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$TagsTableFilterComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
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

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preferCurrency => $composableBuilder(
    column: $table.preferCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TagsTableOrderingComposer extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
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

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferCurrency => $composableBuilder(
    column: $table.preferCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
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

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get preferCurrency => $composableBuilder(
    column: $table.preferCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagsTable,
          Tag,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (Tag, BaseReferences<_$AppDatabase, $TagsTable, Tag>),
          Tag,
          PrefetchHooks Function()
        > {
  $$TagsTableTableManager(_$AppDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> preferCurrency = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                name: name,
                color: color,
                groupId: groupId,
                icon: icon,
                preferCurrency: preferCurrency,
                sort: sort,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> color = const Value.absent(),
                Value<String?> groupId = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> preferCurrency = const Value.absent(),
                Value<int> sort = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                name: name,
                color: color,
                groupId: groupId,
                icon: icon,
                preferCurrency: preferCurrency,
                sort: sort,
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

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagsTable,
      Tag,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (Tag, BaseReferences<_$AppDatabase, $TagsTable, Tag>),
      Tag,
      PrefetchHooks Function()
    >;
typedef $$TagGroupsTableCreateCompanionBuilder =
    TagGroupsCompanion Function({
      required String id,
      required String name,
      Value<int> sort,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$TagGroupsTableUpdateCompanionBuilder =
    TagGroupsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> sort,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$TagGroupsTableFilterComposer
    extends Composer<_$AppDatabase, $TagGroupsTable> {
  $$TagGroupsTableFilterComposer({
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

  ColumnFilters<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TagGroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $TagGroupsTable> {
  $$TagGroupsTableOrderingComposer({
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

  ColumnOrderings<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagGroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagGroupsTable> {
  $$TagGroupsTableAnnotationComposer({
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

  GeneratedColumn<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TagGroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagGroupsTable,
          TagGroup,
          $$TagGroupsTableFilterComposer,
          $$TagGroupsTableOrderingComposer,
          $$TagGroupsTableAnnotationComposer,
          $$TagGroupsTableCreateCompanionBuilder,
          $$TagGroupsTableUpdateCompanionBuilder,
          (TagGroup, BaseReferences<_$AppDatabase, $TagGroupsTable, TagGroup>),
          TagGroup,
          PrefetchHooks Function()
        > {
  $$TagGroupsTableTableManager(_$AppDatabase db, $TagGroupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagGroupsCompanion(
                id: id,
                name: name,
                sort: sort,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<int> sort = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TagGroupsCompanion.insert(
                id: id,
                name: name,
                sort: sort,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TagGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagGroupsTable,
      TagGroup,
      $$TagGroupsTableFilterComposer,
      $$TagGroupsTableOrderingComposer,
      $$TagGroupsTableAnnotationComposer,
      $$TagGroupsTableCreateCompanionBuilder,
      $$TagGroupsTableUpdateCompanionBuilder,
      (TagGroup, BaseReferences<_$AppDatabase, $TagGroupsTable, TagGroup>),
      TagGroup,
      PrefetchHooks Function()
    >;
typedef $$BillsTableCreateCompanionBuilder =
    BillsCompanion Function({
      required String id,
      required String type,
      required String categoryId,
      required int amount,
      Value<String?> accountId,
      Value<String?> incomeAccountId,
      required int time,
      Value<String?> comment,
      Value<double?> locationLat,
      Value<double?> locationLng,
      Value<String?> images,
      Value<String?> currencyCode,
      Value<int?> currencyAmount,
      Value<String?> baseCurrency,
      Value<String?> extra,
      Value<String?> creatorId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BillsTableUpdateCompanionBuilder =
    BillsCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String> categoryId,
      Value<int> amount,
      Value<String?> accountId,
      Value<String?> incomeAccountId,
      Value<int> time,
      Value<String?> comment,
      Value<double?> locationLat,
      Value<double?> locationLng,
      Value<String?> images,
      Value<String?> currencyCode,
      Value<int?> currencyAmount,
      Value<String?> baseCurrency,
      Value<String?> extra,
      Value<String?> creatorId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BillsTableFilterComposer extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incomeAccountId => $composableBuilder(
    column: $table.incomeAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get locationLat => $composableBuilder(
    column: $table.locationLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get locationLng => $composableBuilder(
    column: $table.locationLng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get images => $composableBuilder(
    column: $table.images,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currencyAmount => $composableBuilder(
    column: $table.currencyAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseCurrency => $composableBuilder(
    column: $table.baseCurrency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incomeAccountId => $composableBuilder(
    column: $table.incomeAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get locationLat => $composableBuilder(
    column: $table.locationLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get locationLng => $composableBuilder(
    column: $table.locationLng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get images => $composableBuilder(
    column: $table.images,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currencyAmount => $composableBuilder(
    column: $table.currencyAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseCurrency => $composableBuilder(
    column: $table.baseCurrency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extra => $composableBuilder(
    column: $table.extra,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillsTable> {
  $$BillsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get incomeAccountId => $composableBuilder(
    column: $table.incomeAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<double> get locationLat => $composableBuilder(
    column: $table.locationLat,
    builder: (column) => column,
  );

  GeneratedColumn<double> get locationLng => $composableBuilder(
    column: $table.locationLng,
    builder: (column) => column,
  );

  GeneratedColumn<String> get images =>
      $composableBuilder(column: $table.images, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currencyAmount => $composableBuilder(
    column: $table.currencyAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseCurrency => $composableBuilder(
    column: $table.baseCurrency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extra =>
      $composableBuilder(column: $table.extra, builder: (column) => column);

  GeneratedColumn<String> get creatorId =>
      $composableBuilder(column: $table.creatorId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BillsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillsTable,
          Bill,
          $$BillsTableFilterComposer,
          $$BillsTableOrderingComposer,
          $$BillsTableAnnotationComposer,
          $$BillsTableCreateCompanionBuilder,
          $$BillsTableUpdateCompanionBuilder,
          (Bill, BaseReferences<_$AppDatabase, $BillsTable, Bill>),
          Bill,
          PrefetchHooks Function()
        > {
  $$BillsTableTableManager(_$AppDatabase db, $BillsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> incomeAccountId = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<double?> locationLat = const Value.absent(),
                Value<double?> locationLng = const Value.absent(),
                Value<String?> images = const Value.absent(),
                Value<String?> currencyCode = const Value.absent(),
                Value<int?> currencyAmount = const Value.absent(),
                Value<String?> baseCurrency = const Value.absent(),
                Value<String?> extra = const Value.absent(),
                Value<String?> creatorId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillsCompanion(
                id: id,
                type: type,
                categoryId: categoryId,
                amount: amount,
                accountId: accountId,
                incomeAccountId: incomeAccountId,
                time: time,
                comment: comment,
                locationLat: locationLat,
                locationLng: locationLng,
                images: images,
                currencyCode: currencyCode,
                currencyAmount: currencyAmount,
                baseCurrency: baseCurrency,
                extra: extra,
                creatorId: creatorId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String categoryId,
                required int amount,
                Value<String?> accountId = const Value.absent(),
                Value<String?> incomeAccountId = const Value.absent(),
                required int time,
                Value<String?> comment = const Value.absent(),
                Value<double?> locationLat = const Value.absent(),
                Value<double?> locationLng = const Value.absent(),
                Value<String?> images = const Value.absent(),
                Value<String?> currencyCode = const Value.absent(),
                Value<int?> currencyAmount = const Value.absent(),
                Value<String?> baseCurrency = const Value.absent(),
                Value<String?> extra = const Value.absent(),
                Value<String?> creatorId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BillsCompanion.insert(
                id: id,
                type: type,
                categoryId: categoryId,
                amount: amount,
                accountId: accountId,
                incomeAccountId: incomeAccountId,
                time: time,
                comment: comment,
                locationLat: locationLat,
                locationLng: locationLng,
                images: images,
                currencyCode: currencyCode,
                currencyAmount: currencyAmount,
                baseCurrency: baseCurrency,
                extra: extra,
                creatorId: creatorId,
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

typedef $$BillsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillsTable,
      Bill,
      $$BillsTableFilterComposer,
      $$BillsTableOrderingComposer,
      $$BillsTableAnnotationComposer,
      $$BillsTableCreateCompanionBuilder,
      $$BillsTableUpdateCompanionBuilder,
      (Bill, BaseReferences<_$AppDatabase, $BillsTable, Bill>),
      Bill,
      PrefetchHooks Function()
    >;
typedef $$BillTagsTableCreateCompanionBuilder =
    BillTagsCompanion Function({
      required String billId,
      required String tagId,
      Value<int> rowid,
    });
typedef $$BillTagsTableUpdateCompanionBuilder =
    BillTagsCompanion Function({
      Value<String> billId,
      Value<String> tagId,
      Value<int> rowid,
    });

class $$BillTagsTableFilterComposer
    extends Composer<_$AppDatabase, $BillTagsTable> {
  $$BillTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillTagsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillTagsTable> {
  $$BillTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillTagsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillTagsTable> {
  $$BillTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<String> get tagId =>
      $composableBuilder(column: $table.tagId, builder: (column) => column);
}

class $$BillTagsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillTagsTable,
          BillTag,
          $$BillTagsTableFilterComposer,
          $$BillTagsTableOrderingComposer,
          $$BillTagsTableAnnotationComposer,
          $$BillTagsTableCreateCompanionBuilder,
          $$BillTagsTableUpdateCompanionBuilder,
          (BillTag, BaseReferences<_$AppDatabase, $BillTagsTable, BillTag>),
          BillTag,
          PrefetchHooks Function()
        > {
  $$BillTagsTableTableManager(_$AppDatabase db, $BillTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> billId = const Value.absent(),
                Value<String> tagId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  BillTagsCompanion(billId: billId, tagId: tagId, rowid: rowid),
          createCompanionCallback:
              ({
                required String billId,
                required String tagId,
                Value<int> rowid = const Value.absent(),
              }) => BillTagsCompanion.insert(
                billId: billId,
                tagId: tagId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillTagsTable,
      BillTag,
      $$BillTagsTableFilterComposer,
      $$BillTagsTableOrderingComposer,
      $$BillTagsTableAnnotationComposer,
      $$BillTagsTableCreateCompanionBuilder,
      $$BillTagsTableUpdateCompanionBuilder,
      (BillTag, BaseReferences<_$AppDatabase, $BillTagsTable, BillTag>),
      BillTag,
      PrefetchHooks Function()
    >;
typedef $$BillLocationsTableCreateCompanionBuilder =
    BillLocationsCompanion Function({
      required String billId,
      Value<double?> lat,
      Value<double?> lng,
      Value<String> coordSystem,
      Value<double?> accuracy,
      Value<String?> name,
      Value<String?> address,
      Value<String?> province,
      Value<String?> city,
      Value<String?> district,
      Value<String?> adcode,
      Value<String?> poiId,
      Value<String> source,
      required int capturedAt,
      Value<int> rowid,
    });
typedef $$BillLocationsTableUpdateCompanionBuilder =
    BillLocationsCompanion Function({
      Value<String> billId,
      Value<double?> lat,
      Value<double?> lng,
      Value<String> coordSystem,
      Value<double?> accuracy,
      Value<String?> name,
      Value<String?> address,
      Value<String?> province,
      Value<String?> city,
      Value<String?> district,
      Value<String?> adcode,
      Value<String?> poiId,
      Value<String> source,
      Value<int> capturedAt,
      Value<int> rowid,
    });

class $$BillLocationsTableFilterComposer
    extends Composer<_$AppDatabase, $BillLocationsTable> {
  $$BillLocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coordSystem => $composableBuilder(
    column: $table.coordSystem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accuracy => $composableBuilder(
    column: $table.accuracy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get province => $composableBuilder(
    column: $table.province,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get district => $composableBuilder(
    column: $table.district,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adcode => $composableBuilder(
    column: $table.adcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get poiId => $composableBuilder(
    column: $table.poiId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillLocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillLocationsTable> {
  $$BillLocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coordSystem => $composableBuilder(
    column: $table.coordSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accuracy => $composableBuilder(
    column: $table.accuracy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get province => $composableBuilder(
    column: $table.province,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get district => $composableBuilder(
    column: $table.district,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adcode => $composableBuilder(
    column: $table.adcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get poiId => $composableBuilder(
    column: $table.poiId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillLocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillLocationsTable> {
  $$BillLocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lng =>
      $composableBuilder(column: $table.lng, builder: (column) => column);

  GeneratedColumn<String> get coordSystem => $composableBuilder(
    column: $table.coordSystem,
    builder: (column) => column,
  );

  GeneratedColumn<double> get accuracy =>
      $composableBuilder(column: $table.accuracy, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get province =>
      $composableBuilder(column: $table.province, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get district =>
      $composableBuilder(column: $table.district, builder: (column) => column);

  GeneratedColumn<String> get adcode =>
      $composableBuilder(column: $table.adcode, builder: (column) => column);

  GeneratedColumn<String> get poiId =>
      $composableBuilder(column: $table.poiId, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );
}

class $$BillLocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillLocationsTable,
          BillLocation,
          $$BillLocationsTableFilterComposer,
          $$BillLocationsTableOrderingComposer,
          $$BillLocationsTableAnnotationComposer,
          $$BillLocationsTableCreateCompanionBuilder,
          $$BillLocationsTableUpdateCompanionBuilder,
          (
            BillLocation,
            BaseReferences<_$AppDatabase, $BillLocationsTable, BillLocation>,
          ),
          BillLocation,
          PrefetchHooks Function()
        > {
  $$BillLocationsTableTableManager(_$AppDatabase db, $BillLocationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillLocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillLocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillLocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> billId = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<String> coordSystem = const Value.absent(),
                Value<double?> accuracy = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> province = const Value.absent(),
                Value<String?> city = const Value.absent(),
                Value<String?> district = const Value.absent(),
                Value<String?> adcode = const Value.absent(),
                Value<String?> poiId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<int> capturedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillLocationsCompanion(
                billId: billId,
                lat: lat,
                lng: lng,
                coordSystem: coordSystem,
                accuracy: accuracy,
                name: name,
                address: address,
                province: province,
                city: city,
                district: district,
                adcode: adcode,
                poiId: poiId,
                source: source,
                capturedAt: capturedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String billId,
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<String> coordSystem = const Value.absent(),
                Value<double?> accuracy = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> province = const Value.absent(),
                Value<String?> city = const Value.absent(),
                Value<String?> district = const Value.absent(),
                Value<String?> adcode = const Value.absent(),
                Value<String?> poiId = const Value.absent(),
                Value<String> source = const Value.absent(),
                required int capturedAt,
                Value<int> rowid = const Value.absent(),
              }) => BillLocationsCompanion.insert(
                billId: billId,
                lat: lat,
                lng: lng,
                coordSystem: coordSystem,
                accuracy: accuracy,
                name: name,
                address: address,
                province: province,
                city: city,
                district: district,
                adcode: adcode,
                poiId: poiId,
                source: source,
                capturedAt: capturedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillLocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillLocationsTable,
      BillLocation,
      $$BillLocationsTableFilterComposer,
      $$BillLocationsTableOrderingComposer,
      $$BillLocationsTableAnnotationComposer,
      $$BillLocationsTableCreateCompanionBuilder,
      $$BillLocationsTableUpdateCompanionBuilder,
      (
        BillLocation,
        BaseReferences<_$AppDatabase, $BillLocationsTable, BillLocation>,
      ),
      BillLocation,
      PrefetchHooks Function()
    >;
typedef $$BillListsTableCreateCompanionBuilder =
    BillListsCompanion Function({
      required String id,
      required String name,
      Value<String?> icon,
      Value<String?> color,
      Value<String?> note,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BillListsTableUpdateCompanionBuilder =
    BillListsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> icon,
      Value<String?> color,
      Value<String?> note,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BillListsTableFilterComposer
    extends Composer<_$AppDatabase, $BillListsTable> {
  $$BillListsTableFilterComposer({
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

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillListsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillListsTable> {
  $$BillListsTableOrderingComposer({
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

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillListsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillListsTable> {
  $$BillListsTableAnnotationComposer({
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

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BillListsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillListsTable,
          BillList,
          $$BillListsTableFilterComposer,
          $$BillListsTableOrderingComposer,
          $$BillListsTableAnnotationComposer,
          $$BillListsTableCreateCompanionBuilder,
          $$BillListsTableUpdateCompanionBuilder,
          (BillList, BaseReferences<_$AppDatabase, $BillListsTable, BillList>),
          BillList,
          PrefetchHooks Function()
        > {
  $$BillListsTableTableManager(_$AppDatabase db, $BillListsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillListsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillListsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillListsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillListsCompanion(
                id: id,
                name: name,
                icon: icon,
                color: color,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<String?> color = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BillListsCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                color: color,
                note: note,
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

typedef $$BillListsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillListsTable,
      BillList,
      $$BillListsTableFilterComposer,
      $$BillListsTableOrderingComposer,
      $$BillListsTableAnnotationComposer,
      $$BillListsTableCreateCompanionBuilder,
      $$BillListsTableUpdateCompanionBuilder,
      (BillList, BaseReferences<_$AppDatabase, $BillListsTable, BillList>),
      BillList,
      PrefetchHooks Function()
    >;
typedef $$BillListItemsTableCreateCompanionBuilder =
    BillListItemsCompanion Function({
      required String listId,
      required String billId,
      required int addedAt,
      Value<String?> sectionId,
      Value<int> rowid,
    });
typedef $$BillListItemsTableUpdateCompanionBuilder =
    BillListItemsCompanion Function({
      Value<String> listId,
      Value<String> billId,
      Value<int> addedAt,
      Value<String?> sectionId,
      Value<int> rowid,
    });

class $$BillListItemsTableFilterComposer
    extends Composer<_$AppDatabase, $BillListItemsTable> {
  $$BillListItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get listId => $composableBuilder(
    column: $table.listId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillListItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillListItemsTable> {
  $$BillListItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get listId => $composableBuilder(
    column: $table.listId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillListItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillListItemsTable> {
  $$BillListItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get listId =>
      $composableBuilder(column: $table.listId, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<String> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);
}

class $$BillListItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillListItemsTable,
          BillListItem,
          $$BillListItemsTableFilterComposer,
          $$BillListItemsTableOrderingComposer,
          $$BillListItemsTableAnnotationComposer,
          $$BillListItemsTableCreateCompanionBuilder,
          $$BillListItemsTableUpdateCompanionBuilder,
          (
            BillListItem,
            BaseReferences<_$AppDatabase, $BillListItemsTable, BillListItem>,
          ),
          BillListItem,
          PrefetchHooks Function()
        > {
  $$BillListItemsTableTableManager(_$AppDatabase db, $BillListItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillListItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillListItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillListItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> listId = const Value.absent(),
                Value<String> billId = const Value.absent(),
                Value<int> addedAt = const Value.absent(),
                Value<String?> sectionId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillListItemsCompanion(
                listId: listId,
                billId: billId,
                addedAt: addedAt,
                sectionId: sectionId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String listId,
                required String billId,
                required int addedAt,
                Value<String?> sectionId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillListItemsCompanion.insert(
                listId: listId,
                billId: billId,
                addedAt: addedAt,
                sectionId: sectionId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillListItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillListItemsTable,
      BillListItem,
      $$BillListItemsTableFilterComposer,
      $$BillListItemsTableOrderingComposer,
      $$BillListItemsTableAnnotationComposer,
      $$BillListItemsTableCreateCompanionBuilder,
      $$BillListItemsTableUpdateCompanionBuilder,
      (
        BillListItem,
        BaseReferences<_$AppDatabase, $BillListItemsTable, BillListItem>,
      ),
      BillListItem,
      PrefetchHooks Function()
    >;
typedef $$BillListSectionsTableCreateCompanionBuilder =
    BillListSectionsCompanion Function({
      required String id,
      required String listId,
      required String name,
      Value<int> sort,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$BillListSectionsTableUpdateCompanionBuilder =
    BillListSectionsCompanion Function({
      Value<String> id,
      Value<String> listId,
      Value<String> name,
      Value<int> sort,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$BillListSectionsTableFilterComposer
    extends Composer<_$AppDatabase, $BillListSectionsTable> {
  $$BillListSectionsTableFilterComposer({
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

  ColumnFilters<String> get listId => $composableBuilder(
    column: $table.listId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BillListSectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $BillListSectionsTable> {
  $$BillListSectionsTableOrderingComposer({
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

  ColumnOrderings<String> get listId => $composableBuilder(
    column: $table.listId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BillListSectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BillListSectionsTable> {
  $$BillListSectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get listId =>
      $composableBuilder(column: $table.listId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BillListSectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BillListSectionsTable,
          BillListSection,
          $$BillListSectionsTableFilterComposer,
          $$BillListSectionsTableOrderingComposer,
          $$BillListSectionsTableAnnotationComposer,
          $$BillListSectionsTableCreateCompanionBuilder,
          $$BillListSectionsTableUpdateCompanionBuilder,
          (
            BillListSection,
            BaseReferences<
              _$AppDatabase,
              $BillListSectionsTable,
              BillListSection
            >,
          ),
          BillListSection,
          PrefetchHooks Function()
        > {
  $$BillListSectionsTableTableManager(
    _$AppDatabase db,
    $BillListSectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BillListSectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BillListSectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BillListSectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> listId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BillListSectionsCompanion(
                id: id,
                listId: listId,
                name: name,
                sort: sort,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String listId,
                required String name,
                Value<int> sort = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => BillListSectionsCompanion.insert(
                id: id,
                listId: listId,
                name: name,
                sort: sort,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BillListSectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BillListSectionsTable,
      BillListSection,
      $$BillListSectionsTableFilterComposer,
      $$BillListSectionsTableOrderingComposer,
      $$BillListSectionsTableAnnotationComposer,
      $$BillListSectionsTableCreateCompanionBuilder,
      $$BillListSectionsTableUpdateCompanionBuilder,
      (
        BillListSection,
        BaseReferences<_$AppDatabase, $BillListSectionsTable, BillListSection>,
      ),
      BillListSection,
      PrefetchHooks Function()
    >;
typedef $$BalanceSnapshotsTableCreateCompanionBuilder =
    BalanceSnapshotsCompanion Function({
      required String id,
      required String accountId,
      required int balance,
      required int timestamp,
      Value<String?> note,
      Value<bool> isValid,
      Value<String?> billId,
      required int type,
      Value<int?> yimuAssetHistoryId,
      Value<int> rowid,
    });
typedef $$BalanceSnapshotsTableUpdateCompanionBuilder =
    BalanceSnapshotsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<int> balance,
      Value<int> timestamp,
      Value<String?> note,
      Value<bool> isValid,
      Value<String?> billId,
      Value<int> type,
      Value<int?> yimuAssetHistoryId,
      Value<int> rowid,
    });

class $$BalanceSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableFilterComposer({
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

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get balance => $composableBuilder(
    column: $table.balance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isValid => $composableBuilder(
    column: $table.isValid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuAssetHistoryId => $composableBuilder(
    column: $table.yimuAssetHistoryId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BalanceSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableOrderingComposer({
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

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get balance => $composableBuilder(
    column: $table.balance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isValid => $composableBuilder(
    column: $table.isValid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuAssetHistoryId => $composableBuilder(
    column: $table.yimuAssetHistoryId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BalanceSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BalanceSnapshotsTable> {
  $$BalanceSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => column);

  GeneratedColumn<int> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get isValid =>
      $composableBuilder(column: $table.isValid, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get yimuAssetHistoryId => $composableBuilder(
    column: $table.yimuAssetHistoryId,
    builder: (column) => column,
  );
}

class $$BalanceSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BalanceSnapshotsTable,
          BalanceSnapshot,
          $$BalanceSnapshotsTableFilterComposer,
          $$BalanceSnapshotsTableOrderingComposer,
          $$BalanceSnapshotsTableAnnotationComposer,
          $$BalanceSnapshotsTableCreateCompanionBuilder,
          $$BalanceSnapshotsTableUpdateCompanionBuilder,
          (
            BalanceSnapshot,
            BaseReferences<
              _$AppDatabase,
              $BalanceSnapshotsTable,
              BalanceSnapshot
            >,
          ),
          BalanceSnapshot,
          PrefetchHooks Function()
        > {
  $$BalanceSnapshotsTableTableManager(
    _$AppDatabase db,
    $BalanceSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BalanceSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BalanceSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BalanceSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> balance = const Value.absent(),
                Value<int> timestamp = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> isValid = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<int> type = const Value.absent(),
                Value<int?> yimuAssetHistoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceSnapshotsCompanion(
                id: id,
                accountId: accountId,
                balance: balance,
                timestamp: timestamp,
                note: note,
                isValid: isValid,
                billId: billId,
                type: type,
                yimuAssetHistoryId: yimuAssetHistoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required int balance,
                required int timestamp,
                Value<String?> note = const Value.absent(),
                Value<bool> isValid = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                required int type,
                Value<int?> yimuAssetHistoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BalanceSnapshotsCompanion.insert(
                id: id,
                accountId: accountId,
                balance: balance,
                timestamp: timestamp,
                note: note,
                isValid: isValid,
                billId: billId,
                type: type,
                yimuAssetHistoryId: yimuAssetHistoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BalanceSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BalanceSnapshotsTable,
      BalanceSnapshot,
      $$BalanceSnapshotsTableFilterComposer,
      $$BalanceSnapshotsTableOrderingComposer,
      $$BalanceSnapshotsTableAnnotationComposer,
      $$BalanceSnapshotsTableCreateCompanionBuilder,
      $$BalanceSnapshotsTableUpdateCompanionBuilder,
      (
        BalanceSnapshot,
        BaseReferences<_$AppDatabase, $BalanceSnapshotsTable, BalanceSnapshot>,
      ),
      BalanceSnapshot,
      PrefetchHooks Function()
    >;
typedef $$TransfersTableCreateCompanionBuilder =
    TransfersCompanion Function({
      required String id,
      required String billId,
      required String fromAccountId,
      required String toAccountId,
      required int amount,
      Value<int?> toAmount,
      Value<int> fee,
      required int time,
      Value<String?> comment,
      Value<int?> yimuTransferId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$TransfersTableUpdateCompanionBuilder =
    TransfersCompanion Function({
      Value<String> id,
      Value<String> billId,
      Value<String> fromAccountId,
      Value<String> toAccountId,
      Value<int> amount,
      Value<int?> toAmount,
      Value<int> fee,
      Value<int> time,
      Value<String?> comment,
      Value<int?> yimuTransferId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$TransfersTableFilterComposer
    extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableFilterComposer({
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

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromAccountId => $composableBuilder(
    column: $table.fromAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toAmount => $composableBuilder(
    column: $table.toAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fee => $composableBuilder(
    column: $table.fee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuTransferId => $composableBuilder(
    column: $table.yimuTransferId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransfersTableOrderingComposer
    extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableOrderingComposer({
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

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromAccountId => $composableBuilder(
    column: $table.fromAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toAmount => $composableBuilder(
    column: $table.toAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fee => $composableBuilder(
    column: $table.fee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuTransferId => $composableBuilder(
    column: $table.yimuTransferId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransfersTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<String> get fromAccountId => $composableBuilder(
    column: $table.fromAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get toAmount =>
      $composableBuilder(column: $table.toAmount, builder: (column) => column);

  GeneratedColumn<int> get fee =>
      $composableBuilder(column: $table.fee, builder: (column) => column);

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<int> get yimuTransferId => $composableBuilder(
    column: $table.yimuTransferId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TransfersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransfersTable,
          Transfer,
          $$TransfersTableFilterComposer,
          $$TransfersTableOrderingComposer,
          $$TransfersTableAnnotationComposer,
          $$TransfersTableCreateCompanionBuilder,
          $$TransfersTableUpdateCompanionBuilder,
          (Transfer, BaseReferences<_$AppDatabase, $TransfersTable, Transfer>),
          Transfer,
          PrefetchHooks Function()
        > {
  $$TransfersTableTableManager(_$AppDatabase db, $TransfersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransfersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransfersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransfersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> billId = const Value.absent(),
                Value<String> fromAccountId = const Value.absent(),
                Value<String> toAccountId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int?> toAmount = const Value.absent(),
                Value<int> fee = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuTransferId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransfersCompanion(
                id: id,
                billId: billId,
                fromAccountId: fromAccountId,
                toAccountId: toAccountId,
                amount: amount,
                toAmount: toAmount,
                fee: fee,
                time: time,
                comment: comment,
                yimuTransferId: yimuTransferId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String billId,
                required String fromAccountId,
                required String toAccountId,
                required int amount,
                Value<int?> toAmount = const Value.absent(),
                Value<int> fee = const Value.absent(),
                required int time,
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuTransferId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => TransfersCompanion.insert(
                id: id,
                billId: billId,
                fromAccountId: fromAccountId,
                toAccountId: toAccountId,
                amount: amount,
                toAmount: toAmount,
                fee: fee,
                time: time,
                comment: comment,
                yimuTransferId: yimuTransferId,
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

typedef $$TransfersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransfersTable,
      Transfer,
      $$TransfersTableFilterComposer,
      $$TransfersTableOrderingComposer,
      $$TransfersTableAnnotationComposer,
      $$TransfersTableCreateCompanionBuilder,
      $$TransfersTableUpdateCompanionBuilder,
      (Transfer, BaseReferences<_$AppDatabase, $TransfersTable, Transfer>),
      Transfer,
      PrefetchHooks Function()
    >;
typedef $$LendsTableCreateCompanionBuilder =
    LendsCompanion Function({
      required String id,
      required String type,
      required String accountId,
      Value<String?> repaymentAccountId,
      required int amount,
      Value<int> interest,
      Value<int?> originalAmount,
      Value<String?> billId,
      required int time,
      Value<String?> comment,
      Value<int?> yimuLendId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$LendsTableUpdateCompanionBuilder =
    LendsCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String> accountId,
      Value<String?> repaymentAccountId,
      Value<int> amount,
      Value<int> interest,
      Value<int?> originalAmount,
      Value<String?> billId,
      Value<int> time,
      Value<String?> comment,
      Value<int?> yimuLendId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$LendsTableFilterComposer extends Composer<_$AppDatabase, $LendsTable> {
  $$LendsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repaymentAccountId => $composableBuilder(
    column: $table.repaymentAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get interest => $composableBuilder(
    column: $table.interest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuLendId => $composableBuilder(
    column: $table.yimuLendId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LendsTableOrderingComposer
    extends Composer<_$AppDatabase, $LendsTable> {
  $$LendsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repaymentAccountId => $composableBuilder(
    column: $table.repaymentAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get interest => $composableBuilder(
    column: $table.interest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuLendId => $composableBuilder(
    column: $table.yimuLendId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LendsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LendsTable> {
  $$LendsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get repaymentAccountId => $composableBuilder(
    column: $table.repaymentAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get interest =>
      $composableBuilder(column: $table.interest, builder: (column) => column);

  GeneratedColumn<int> get originalAmount => $composableBuilder(
    column: $table.originalAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<int> get yimuLendId => $composableBuilder(
    column: $table.yimuLendId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LendsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LendsTable,
          Lend,
          $$LendsTableFilterComposer,
          $$LendsTableOrderingComposer,
          $$LendsTableAnnotationComposer,
          $$LendsTableCreateCompanionBuilder,
          $$LendsTableUpdateCompanionBuilder,
          (Lend, BaseReferences<_$AppDatabase, $LendsTable, Lend>),
          Lend,
          PrefetchHooks Function()
        > {
  $$LendsTableTableManager(_$AppDatabase db, $LendsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LendsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LendsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LendsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String?> repaymentAccountId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> interest = const Value.absent(),
                Value<int?> originalAmount = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuLendId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LendsCompanion(
                id: id,
                type: type,
                accountId: accountId,
                repaymentAccountId: repaymentAccountId,
                amount: amount,
                interest: interest,
                originalAmount: originalAmount,
                billId: billId,
                time: time,
                comment: comment,
                yimuLendId: yimuLendId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String accountId,
                Value<String?> repaymentAccountId = const Value.absent(),
                required int amount,
                Value<int> interest = const Value.absent(),
                Value<int?> originalAmount = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                required int time,
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuLendId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LendsCompanion.insert(
                id: id,
                type: type,
                accountId: accountId,
                repaymentAccountId: repaymentAccountId,
                amount: amount,
                interest: interest,
                originalAmount: originalAmount,
                billId: billId,
                time: time,
                comment: comment,
                yimuLendId: yimuLendId,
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

typedef $$LendsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LendsTable,
      Lend,
      $$LendsTableFilterComposer,
      $$LendsTableOrderingComposer,
      $$LendsTableAnnotationComposer,
      $$LendsTableCreateCompanionBuilder,
      $$LendsTableUpdateCompanionBuilder,
      (Lend, BaseReferences<_$AppDatabase, $LendsTable, Lend>),
      Lend,
      PrefetchHooks Function()
    >;
typedef $$RefundsTableCreateCompanionBuilder =
    RefundsCompanion Function({
      required String id,
      required String billId,
      required int amount,
      required int time,
      Value<String?> comment,
      Value<int?> yimuRefundId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$RefundsTableUpdateCompanionBuilder =
    RefundsCompanion Function({
      Value<String> id,
      Value<String> billId,
      Value<int> amount,
      Value<int> time,
      Value<String?> comment,
      Value<int?> yimuRefundId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$RefundsTableFilterComposer
    extends Composer<_$AppDatabase, $RefundsTable> {
  $$RefundsTableFilterComposer({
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

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuRefundId => $composableBuilder(
    column: $table.yimuRefundId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RefundsTableOrderingComposer
    extends Composer<_$AppDatabase, $RefundsTable> {
  $$RefundsTableOrderingComposer({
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

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuRefundId => $composableBuilder(
    column: $table.yimuRefundId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RefundsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RefundsTable> {
  $$RefundsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<int> get yimuRefundId => $composableBuilder(
    column: $table.yimuRefundId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RefundsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RefundsTable,
          Refund,
          $$RefundsTableFilterComposer,
          $$RefundsTableOrderingComposer,
          $$RefundsTableAnnotationComposer,
          $$RefundsTableCreateCompanionBuilder,
          $$RefundsTableUpdateCompanionBuilder,
          (Refund, BaseReferences<_$AppDatabase, $RefundsTable, Refund>),
          Refund,
          PrefetchHooks Function()
        > {
  $$RefundsTableTableManager(_$AppDatabase db, $RefundsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RefundsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RefundsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RefundsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> billId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuRefundId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RefundsCompanion(
                id: id,
                billId: billId,
                amount: amount,
                time: time,
                comment: comment,
                yimuRefundId: yimuRefundId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String billId,
                required int amount,
                required int time,
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuRefundId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => RefundsCompanion.insert(
                id: id,
                billId: billId,
                amount: amount,
                time: time,
                comment: comment,
                yimuRefundId: yimuRefundId,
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

typedef $$RefundsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RefundsTable,
      Refund,
      $$RefundsTableFilterComposer,
      $$RefundsTableOrderingComposer,
      $$RefundsTableAnnotationComposer,
      $$RefundsTableCreateCompanionBuilder,
      $$RefundsTableUpdateCompanionBuilder,
      (Refund, BaseReferences<_$AppDatabase, $RefundsTable, Refund>),
      Refund,
      PrefetchHooks Function()
    >;
typedef $$ReimbursementsTableCreateCompanionBuilder =
    ReimbursementsCompanion Function({
      required String id,
      required String billId,
      required int amount,
      Value<String?> accountId,
      Value<String?> reimbursementAccountId,
      Value<bool> ended,
      required int time,
      Value<String?> comment,
      Value<int?> yimuReimbursementId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ReimbursementsTableUpdateCompanionBuilder =
    ReimbursementsCompanion Function({
      Value<String> id,
      Value<String> billId,
      Value<int> amount,
      Value<String?> accountId,
      Value<String?> reimbursementAccountId,
      Value<bool> ended,
      Value<int> time,
      Value<String?> comment,
      Value<int?> yimuReimbursementId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$ReimbursementsTableFilterComposer
    extends Composer<_$AppDatabase, $ReimbursementsTable> {
  $$ReimbursementsTableFilterComposer({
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

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reimbursementAccountId => $composableBuilder(
    column: $table.reimbursementAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ended => $composableBuilder(
    column: $table.ended,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuReimbursementId => $composableBuilder(
    column: $table.yimuReimbursementId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReimbursementsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReimbursementsTable> {
  $$ReimbursementsTableOrderingComposer({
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

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reimbursementAccountId => $composableBuilder(
    column: $table.reimbursementAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ended => $composableBuilder(
    column: $table.ended,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuReimbursementId => $composableBuilder(
    column: $table.yimuReimbursementId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReimbursementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReimbursementsTable> {
  $$ReimbursementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get reimbursementAccountId => $composableBuilder(
    column: $table.reimbursementAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ended =>
      $composableBuilder(column: $table.ended, builder: (column) => column);

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<int> get yimuReimbursementId => $composableBuilder(
    column: $table.yimuReimbursementId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReimbursementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReimbursementsTable,
          Reimbursement,
          $$ReimbursementsTableFilterComposer,
          $$ReimbursementsTableOrderingComposer,
          $$ReimbursementsTableAnnotationComposer,
          $$ReimbursementsTableCreateCompanionBuilder,
          $$ReimbursementsTableUpdateCompanionBuilder,
          (
            Reimbursement,
            BaseReferences<_$AppDatabase, $ReimbursementsTable, Reimbursement>,
          ),
          Reimbursement,
          PrefetchHooks Function()
        > {
  $$ReimbursementsTableTableManager(
    _$AppDatabase db,
    $ReimbursementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReimbursementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReimbursementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReimbursementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> billId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String?> reimbursementAccountId = const Value.absent(),
                Value<bool> ended = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuReimbursementId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReimbursementsCompanion(
                id: id,
                billId: billId,
                amount: amount,
                accountId: accountId,
                reimbursementAccountId: reimbursementAccountId,
                ended: ended,
                time: time,
                comment: comment,
                yimuReimbursementId: yimuReimbursementId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String billId,
                required int amount,
                Value<String?> accountId = const Value.absent(),
                Value<String?> reimbursementAccountId = const Value.absent(),
                Value<bool> ended = const Value.absent(),
                required int time,
                Value<String?> comment = const Value.absent(),
                Value<int?> yimuReimbursementId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReimbursementsCompanion.insert(
                id: id,
                billId: billId,
                amount: amount,
                accountId: accountId,
                reimbursementAccountId: reimbursementAccountId,
                ended: ended,
                time: time,
                comment: comment,
                yimuReimbursementId: yimuReimbursementId,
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

typedef $$ReimbursementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReimbursementsTable,
      Reimbursement,
      $$ReimbursementsTableFilterComposer,
      $$ReimbursementsTableOrderingComposer,
      $$ReimbursementsTableAnnotationComposer,
      $$ReimbursementsTableCreateCompanionBuilder,
      $$ReimbursementsTableUpdateCompanionBuilder,
      (
        Reimbursement,
        BaseReferences<_$AppDatabase, $ReimbursementsTable, Reimbursement>,
      ),
      Reimbursement,
      PrefetchHooks Function()
    >;
typedef $$InstalmentsTableCreateCompanionBuilder =
    InstalmentsCompanion Function({
      required String id,
      required String billId,
      required String accountId,
      required int totalAmount,
      Value<int> serviceFee,
      required int periods,
      Value<String?> accountMonth,
      required int time,
      Value<int?> yimuInstalmentId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$InstalmentsTableUpdateCompanionBuilder =
    InstalmentsCompanion Function({
      Value<String> id,
      Value<String> billId,
      Value<String> accountId,
      Value<int> totalAmount,
      Value<int> serviceFee,
      Value<int> periods,
      Value<String?> accountMonth,
      Value<int> time,
      Value<int?> yimuInstalmentId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$InstalmentsTableFilterComposer
    extends Composer<_$AppDatabase, $InstalmentsTable> {
  $$InstalmentsTableFilterComposer({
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

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serviceFee => $composableBuilder(
    column: $table.serviceFee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periods => $composableBuilder(
    column: $table.periods,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountMonth => $composableBuilder(
    column: $table.accountMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuInstalmentId => $composableBuilder(
    column: $table.yimuInstalmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InstalmentsTableOrderingComposer
    extends Composer<_$AppDatabase, $InstalmentsTable> {
  $$InstalmentsTableOrderingComposer({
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

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serviceFee => $composableBuilder(
    column: $table.serviceFee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periods => $composableBuilder(
    column: $table.periods,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountMonth => $composableBuilder(
    column: $table.accountMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuInstalmentId => $composableBuilder(
    column: $table.yimuInstalmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InstalmentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstalmentsTable> {
  $$InstalmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<int> get totalAmount => $composableBuilder(
    column: $table.totalAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serviceFee => $composableBuilder(
    column: $table.serviceFee,
    builder: (column) => column,
  );

  GeneratedColumn<int> get periods =>
      $composableBuilder(column: $table.periods, builder: (column) => column);

  GeneratedColumn<String> get accountMonth => $composableBuilder(
    column: $table.accountMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<int> get yimuInstalmentId => $composableBuilder(
    column: $table.yimuInstalmentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$InstalmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstalmentsTable,
          Instalment,
          $$InstalmentsTableFilterComposer,
          $$InstalmentsTableOrderingComposer,
          $$InstalmentsTableAnnotationComposer,
          $$InstalmentsTableCreateCompanionBuilder,
          $$InstalmentsTableUpdateCompanionBuilder,
          (
            Instalment,
            BaseReferences<_$AppDatabase, $InstalmentsTable, Instalment>,
          ),
          Instalment,
          PrefetchHooks Function()
        > {
  $$InstalmentsTableTableManager(_$AppDatabase db, $InstalmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstalmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstalmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstalmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> billId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<int> totalAmount = const Value.absent(),
                Value<int> serviceFee = const Value.absent(),
                Value<int> periods = const Value.absent(),
                Value<String?> accountMonth = const Value.absent(),
                Value<int> time = const Value.absent(),
                Value<int?> yimuInstalmentId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalmentsCompanion(
                id: id,
                billId: billId,
                accountId: accountId,
                totalAmount: totalAmount,
                serviceFee: serviceFee,
                periods: periods,
                accountMonth: accountMonth,
                time: time,
                yimuInstalmentId: yimuInstalmentId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String billId,
                required String accountId,
                required int totalAmount,
                Value<int> serviceFee = const Value.absent(),
                required int periods,
                Value<String?> accountMonth = const Value.absent(),
                required int time,
                Value<int?> yimuInstalmentId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => InstalmentsCompanion.insert(
                id: id,
                billId: billId,
                accountId: accountId,
                totalAmount: totalAmount,
                serviceFee: serviceFee,
                periods: periods,
                accountMonth: accountMonth,
                time: time,
                yimuInstalmentId: yimuInstalmentId,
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

typedef $$InstalmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstalmentsTable,
      Instalment,
      $$InstalmentsTableFilterComposer,
      $$InstalmentsTableOrderingComposer,
      $$InstalmentsTableAnnotationComposer,
      $$InstalmentsTableCreateCompanionBuilder,
      $$InstalmentsTableUpdateCompanionBuilder,
      (
        Instalment,
        BaseReferences<_$AppDatabase, $InstalmentsTable, Instalment>,
      ),
      Instalment,
      PrefetchHooks Function()
    >;
typedef $$BudgetsTableCreateCompanionBuilder =
    BudgetsCompanion Function({
      required String id,
      required String name,
      Value<String?> categoryId,
      required String type,
      required String periodType,
      required int amount,
      Value<int?> startTime,
      Value<int?> endTime,
      Value<bool> enabled,
      Value<int?> yimuBudgetId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BudgetsTableUpdateCompanionBuilder =
    BudgetsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> categoryId,
      Value<String> type,
      Value<String> periodType,
      Value<int> amount,
      Value<int?> startTime,
      Value<int?> endTime,
      Value<bool> enabled,
      Value<int?> yimuBudgetId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BudgetsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableFilterComposer({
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

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get periodType => $composableBuilder(
    column: $table.periodType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yimuBudgetId => $composableBuilder(
    column: $table.yimuBudgetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableOrderingComposer({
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

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodType => $composableBuilder(
    column: $table.periodType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yimuBudgetId => $composableBuilder(
    column: $table.yimuBudgetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetsTable> {
  $$BudgetsTableAnnotationComposer({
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

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get periodType => $composableBuilder(
    column: $table.periodType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<int> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get yimuBudgetId => $composableBuilder(
    column: $table.yimuBudgetId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetsTable,
          Budget,
          $$BudgetsTableFilterComposer,
          $$BudgetsTableOrderingComposer,
          $$BudgetsTableAnnotationComposer,
          $$BudgetsTableCreateCompanionBuilder,
          $$BudgetsTableUpdateCompanionBuilder,
          (Budget, BaseReferences<_$AppDatabase, $BudgetsTable, Budget>),
          Budget,
          PrefetchHooks Function()
        > {
  $$BudgetsTableTableManager(_$AppDatabase db, $BudgetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> periodType = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int?> startTime = const Value.absent(),
                Value<int?> endTime = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int?> yimuBudgetId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                type: type,
                periodType: periodType,
                amount: amount,
                startTime: startTime,
                endTime: endTime,
                enabled: enabled,
                yimuBudgetId: yimuBudgetId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> categoryId = const Value.absent(),
                required String type,
                required String periodType,
                required int amount,
                Value<int?> startTime = const Value.absent(),
                Value<int?> endTime = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int?> yimuBudgetId = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetsCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                type: type,
                periodType: periodType,
                amount: amount,
                startTime: startTime,
                endTime: endTime,
                enabled: enabled,
                yimuBudgetId: yimuBudgetId,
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

typedef $$BudgetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetsTable,
      Budget,
      $$BudgetsTableFilterComposer,
      $$BudgetsTableOrderingComposer,
      $$BudgetsTableAnnotationComposer,
      $$BudgetsTableCreateCompanionBuilder,
      $$BudgetsTableUpdateCompanionBuilder,
      (Budget, BaseReferences<_$AppDatabase, $BudgetsTable, Budget>),
      Budget,
      PrefetchHooks Function()
    >;
typedef $$ImportMappingsTableCreateCompanionBuilder =
    ImportMappingsCompanion Function({
      required String id,
      required String provider,
      required String entityType,
      required String sourceId,
      required String targetId,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$ImportMappingsTableUpdateCompanionBuilder =
    ImportMappingsCompanion Function({
      Value<String> id,
      Value<String> provider,
      Value<String> entityType,
      Value<String> sourceId,
      Value<String> targetId,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$ImportMappingsTableFilterComposer
    extends Composer<_$AppDatabase, $ImportMappingsTable> {
  $$ImportMappingsTableFilterComposer({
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

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ImportMappingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ImportMappingsTable> {
  $$ImportMappingsTableOrderingComposer({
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

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ImportMappingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImportMappingsTable> {
  $$ImportMappingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ImportMappingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportMappingsTable,
          ImportMapping,
          $$ImportMappingsTableFilterComposer,
          $$ImportMappingsTableOrderingComposer,
          $$ImportMappingsTableAnnotationComposer,
          $$ImportMappingsTableCreateCompanionBuilder,
          $$ImportMappingsTableUpdateCompanionBuilder,
          (
            ImportMapping,
            BaseReferences<_$AppDatabase, $ImportMappingsTable, ImportMapping>,
          ),
          ImportMapping,
          PrefetchHooks Function()
        > {
  $$ImportMappingsTableTableManager(
    _$AppDatabase db,
    $ImportMappingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImportMappingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImportMappingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImportMappingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportMappingsCompanion(
                id: id,
                provider: provider,
                entityType: entityType,
                sourceId: sourceId,
                targetId: targetId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String provider,
                required String entityType,
                required String sourceId,
                required String targetId,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ImportMappingsCompanion.insert(
                id: id,
                provider: provider,
                entityType: entityType,
                sourceId: sourceId,
                targetId: targetId,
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

typedef $$ImportMappingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportMappingsTable,
      ImportMapping,
      $$ImportMappingsTableFilterComposer,
      $$ImportMappingsTableOrderingComposer,
      $$ImportMappingsTableAnnotationComposer,
      $$ImportMappingsTableCreateCompanionBuilder,
      $$ImportMappingsTableUpdateCompanionBuilder,
      (
        ImportMapping,
        BaseReferences<_$AppDatabase, $ImportMappingsTable, ImportMapping>,
      ),
      ImportMapping,
      PrefetchHooks Function()
    >;
typedef $$YearReportsTableCreateCompanionBuilder =
    YearReportsCompanion Function({
      Value<int> year,
      required int income,
      required int expense,
      required int adjustNet,
      required int startAssets,
      required int endAssets,
      required int billCount,
      required int adjustCount,
      Value<bool> hasAssetBaseline,
      required String sourceSig,
      required int computedAt,
    });
typedef $$YearReportsTableUpdateCompanionBuilder =
    YearReportsCompanion Function({
      Value<int> year,
      Value<int> income,
      Value<int> expense,
      Value<int> adjustNet,
      Value<int> startAssets,
      Value<int> endAssets,
      Value<int> billCount,
      Value<int> adjustCount,
      Value<bool> hasAssetBaseline,
      Value<String> sourceSig,
      Value<int> computedAt,
    });

class $$YearReportsTableFilterComposer
    extends Composer<_$AppDatabase, $YearReportsTable> {
  $$YearReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get income => $composableBuilder(
    column: $table.income,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expense => $composableBuilder(
    column: $table.expense,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get adjustNet => $composableBuilder(
    column: $table.adjustNet,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAssets => $composableBuilder(
    column: $table.startAssets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endAssets => $composableBuilder(
    column: $table.endAssets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get billCount => $composableBuilder(
    column: $table.billCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get adjustCount => $composableBuilder(
    column: $table.adjustCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasAssetBaseline => $composableBuilder(
    column: $table.hasAssetBaseline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceSig => $composableBuilder(
    column: $table.sourceSig,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get computedAt => $composableBuilder(
    column: $table.computedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$YearReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $YearReportsTable> {
  $$YearReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get income => $composableBuilder(
    column: $table.income,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expense => $composableBuilder(
    column: $table.expense,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get adjustNet => $composableBuilder(
    column: $table.adjustNet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAssets => $composableBuilder(
    column: $table.startAssets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAssets => $composableBuilder(
    column: $table.endAssets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billCount => $composableBuilder(
    column: $table.billCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get adjustCount => $composableBuilder(
    column: $table.adjustCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasAssetBaseline => $composableBuilder(
    column: $table.hasAssetBaseline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceSig => $composableBuilder(
    column: $table.sourceSig,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get computedAt => $composableBuilder(
    column: $table.computedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$YearReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $YearReportsTable> {
  $$YearReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get income =>
      $composableBuilder(column: $table.income, builder: (column) => column);

  GeneratedColumn<int> get expense =>
      $composableBuilder(column: $table.expense, builder: (column) => column);

  GeneratedColumn<int> get adjustNet =>
      $composableBuilder(column: $table.adjustNet, builder: (column) => column);

  GeneratedColumn<int> get startAssets => $composableBuilder(
    column: $table.startAssets,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endAssets =>
      $composableBuilder(column: $table.endAssets, builder: (column) => column);

  GeneratedColumn<int> get billCount =>
      $composableBuilder(column: $table.billCount, builder: (column) => column);

  GeneratedColumn<int> get adjustCount => $composableBuilder(
    column: $table.adjustCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasAssetBaseline => $composableBuilder(
    column: $table.hasAssetBaseline,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceSig =>
      $composableBuilder(column: $table.sourceSig, builder: (column) => column);

  GeneratedColumn<int> get computedAt => $composableBuilder(
    column: $table.computedAt,
    builder: (column) => column,
  );
}

class $$YearReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $YearReportsTable,
          YearReport,
          $$YearReportsTableFilterComposer,
          $$YearReportsTableOrderingComposer,
          $$YearReportsTableAnnotationComposer,
          $$YearReportsTableCreateCompanionBuilder,
          $$YearReportsTableUpdateCompanionBuilder,
          (
            YearReport,
            BaseReferences<_$AppDatabase, $YearReportsTable, YearReport>,
          ),
          YearReport,
          PrefetchHooks Function()
        > {
  $$YearReportsTableTableManager(_$AppDatabase db, $YearReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$YearReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$YearReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$YearReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> year = const Value.absent(),
                Value<int> income = const Value.absent(),
                Value<int> expense = const Value.absent(),
                Value<int> adjustNet = const Value.absent(),
                Value<int> startAssets = const Value.absent(),
                Value<int> endAssets = const Value.absent(),
                Value<int> billCount = const Value.absent(),
                Value<int> adjustCount = const Value.absent(),
                Value<bool> hasAssetBaseline = const Value.absent(),
                Value<String> sourceSig = const Value.absent(),
                Value<int> computedAt = const Value.absent(),
              }) => YearReportsCompanion(
                year: year,
                income: income,
                expense: expense,
                adjustNet: adjustNet,
                startAssets: startAssets,
                endAssets: endAssets,
                billCount: billCount,
                adjustCount: adjustCount,
                hasAssetBaseline: hasAssetBaseline,
                sourceSig: sourceSig,
                computedAt: computedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> year = const Value.absent(),
                required int income,
                required int expense,
                required int adjustNet,
                required int startAssets,
                required int endAssets,
                required int billCount,
                required int adjustCount,
                Value<bool> hasAssetBaseline = const Value.absent(),
                required String sourceSig,
                required int computedAt,
              }) => YearReportsCompanion.insert(
                year: year,
                income: income,
                expense: expense,
                adjustNet: adjustNet,
                startAssets: startAssets,
                endAssets: endAssets,
                billCount: billCount,
                adjustCount: adjustCount,
                hasAssetBaseline: hasAssetBaseline,
                sourceSig: sourceSig,
                computedAt: computedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$YearReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $YearReportsTable,
      YearReport,
      $$YearReportsTableFilterComposer,
      $$YearReportsTableOrderingComposer,
      $$YearReportsTableAnnotationComposer,
      $$YearReportsTableCreateCompanionBuilder,
      $$YearReportsTableUpdateCompanionBuilder,
      (
        YearReport,
        BaseReferences<_$AppDatabase, $YearReportsTable, YearReport>,
      ),
      YearReport,
      PrefetchHooks Function()
    >;
typedef $$AutoCaptureDraftsTableCreateCompanionBuilder =
    AutoCaptureDraftsCompanion Function({
      required String id,
      required String fingerprint,
      required String sourceType,
      Value<String?> sourceApp,
      Value<String?> appLabel,
      Value<int?> amount,
      Value<String?> merchant,
      Value<int?> time,
      Value<String> type,
      Value<String?> txId,
      Value<String?> note,
      Value<String?> suggestedCategoryName,
      Value<int> suggestedCategoryScore,
      Value<String?> paymentHint,
      Value<String?> rawText,
      Value<int> confidence,
      Value<String?> missingFields,
      Value<String> captureStatus,
      Value<String> status,
      Value<String?> billId,
      required int capturedAt,
      Value<String?> mergedFrom,
      Value<int> rowid,
    });
typedef $$AutoCaptureDraftsTableUpdateCompanionBuilder =
    AutoCaptureDraftsCompanion Function({
      Value<String> id,
      Value<String> fingerprint,
      Value<String> sourceType,
      Value<String?> sourceApp,
      Value<String?> appLabel,
      Value<int?> amount,
      Value<String?> merchant,
      Value<int?> time,
      Value<String> type,
      Value<String?> txId,
      Value<String?> note,
      Value<String?> suggestedCategoryName,
      Value<int> suggestedCategoryScore,
      Value<String?> paymentHint,
      Value<String?> rawText,
      Value<int> confidence,
      Value<String?> missingFields,
      Value<String> captureStatus,
      Value<String> status,
      Value<String?> billId,
      Value<int> capturedAt,
      Value<String?> mergedFrom,
      Value<int> rowid,
    });

class $$AutoCaptureDraftsTableFilterComposer
    extends Composer<_$AppDatabase, $AutoCaptureDraftsTable> {
  $$AutoCaptureDraftsTableFilterComposer({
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

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceApp => $composableBuilder(
    column: $table.sourceApp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appLabel => $composableBuilder(
    column: $table.appLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get txId => $composableBuilder(
    column: $table.txId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suggestedCategoryName => $composableBuilder(
    column: $table.suggestedCategoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get suggestedCategoryScore => $composableBuilder(
    column: $table.suggestedCategoryScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentHint => $composableBuilder(
    column: $table.paymentHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get captureStatus => $composableBuilder(
    column: $table.captureStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mergedFrom => $composableBuilder(
    column: $table.mergedFrom,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AutoCaptureDraftsTableOrderingComposer
    extends Composer<_$AppDatabase, $AutoCaptureDraftsTable> {
  $$AutoCaptureDraftsTableOrderingComposer({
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

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceApp => $composableBuilder(
    column: $table.sourceApp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appLabel => $composableBuilder(
    column: $table.appLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get time => $composableBuilder(
    column: $table.time,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get txId => $composableBuilder(
    column: $table.txId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suggestedCategoryName => $composableBuilder(
    column: $table.suggestedCategoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get suggestedCategoryScore => $composableBuilder(
    column: $table.suggestedCategoryScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentHint => $composableBuilder(
    column: $table.paymentHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawText => $composableBuilder(
    column: $table.rawText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get captureStatus => $composableBuilder(
    column: $table.captureStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mergedFrom => $composableBuilder(
    column: $table.mergedFrom,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AutoCaptureDraftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AutoCaptureDraftsTable> {
  $$AutoCaptureDraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceApp =>
      $composableBuilder(column: $table.sourceApp, builder: (column) => column);

  GeneratedColumn<String> get appLabel =>
      $composableBuilder(column: $table.appLabel, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<int> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get txId =>
      $composableBuilder(column: $table.txId, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get suggestedCategoryName => $composableBuilder(
    column: $table.suggestedCategoryName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get suggestedCategoryScore => $composableBuilder(
    column: $table.suggestedCategoryScore,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentHint => $composableBuilder(
    column: $table.paymentHint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawText =>
      $composableBuilder(column: $table.rawText, builder: (column) => column);

  GeneratedColumn<int> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get missingFields => $composableBuilder(
    column: $table.missingFields,
    builder: (column) => column,
  );

  GeneratedColumn<String> get captureStatus => $composableBuilder(
    column: $table.captureStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mergedFrom => $composableBuilder(
    column: $table.mergedFrom,
    builder: (column) => column,
  );
}

class $$AutoCaptureDraftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AutoCaptureDraftsTable,
          AutoCaptureDraft,
          $$AutoCaptureDraftsTableFilterComposer,
          $$AutoCaptureDraftsTableOrderingComposer,
          $$AutoCaptureDraftsTableAnnotationComposer,
          $$AutoCaptureDraftsTableCreateCompanionBuilder,
          $$AutoCaptureDraftsTableUpdateCompanionBuilder,
          (
            AutoCaptureDraft,
            BaseReferences<
              _$AppDatabase,
              $AutoCaptureDraftsTable,
              AutoCaptureDraft
            >,
          ),
          AutoCaptureDraft,
          PrefetchHooks Function()
        > {
  $$AutoCaptureDraftsTableTableManager(
    _$AppDatabase db,
    $AutoCaptureDraftsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AutoCaptureDraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AutoCaptureDraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AutoCaptureDraftsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String?> sourceApp = const Value.absent(),
                Value<String?> appLabel = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<int?> time = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> txId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> suggestedCategoryName = const Value.absent(),
                Value<int> suggestedCategoryScore = const Value.absent(),
                Value<String?> paymentHint = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<String?> missingFields = const Value.absent(),
                Value<String> captureStatus = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<int> capturedAt = const Value.absent(),
                Value<String?> mergedFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AutoCaptureDraftsCompanion(
                id: id,
                fingerprint: fingerprint,
                sourceType: sourceType,
                sourceApp: sourceApp,
                appLabel: appLabel,
                amount: amount,
                merchant: merchant,
                time: time,
                type: type,
                txId: txId,
                note: note,
                suggestedCategoryName: suggestedCategoryName,
                suggestedCategoryScore: suggestedCategoryScore,
                paymentHint: paymentHint,
                rawText: rawText,
                confidence: confidence,
                missingFields: missingFields,
                captureStatus: captureStatus,
                status: status,
                billId: billId,
                capturedAt: capturedAt,
                mergedFrom: mergedFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String fingerprint,
                required String sourceType,
                Value<String?> sourceApp = const Value.absent(),
                Value<String?> appLabel = const Value.absent(),
                Value<int?> amount = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<int?> time = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> txId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> suggestedCategoryName = const Value.absent(),
                Value<int> suggestedCategoryScore = const Value.absent(),
                Value<String?> paymentHint = const Value.absent(),
                Value<String?> rawText = const Value.absent(),
                Value<int> confidence = const Value.absent(),
                Value<String?> missingFields = const Value.absent(),
                Value<String> captureStatus = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                required int capturedAt,
                Value<String?> mergedFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AutoCaptureDraftsCompanion.insert(
                id: id,
                fingerprint: fingerprint,
                sourceType: sourceType,
                sourceApp: sourceApp,
                appLabel: appLabel,
                amount: amount,
                merchant: merchant,
                time: time,
                type: type,
                txId: txId,
                note: note,
                suggestedCategoryName: suggestedCategoryName,
                suggestedCategoryScore: suggestedCategoryScore,
                paymentHint: paymentHint,
                rawText: rawText,
                confidence: confidence,
                missingFields: missingFields,
                captureStatus: captureStatus,
                status: status,
                billId: billId,
                capturedAt: capturedAt,
                mergedFrom: mergedFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AutoCaptureDraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AutoCaptureDraftsTable,
      AutoCaptureDraft,
      $$AutoCaptureDraftsTableFilterComposer,
      $$AutoCaptureDraftsTableOrderingComposer,
      $$AutoCaptureDraftsTableAnnotationComposer,
      $$AutoCaptureDraftsTableCreateCompanionBuilder,
      $$AutoCaptureDraftsTableUpdateCompanionBuilder,
      (
        AutoCaptureDraft,
        BaseReferences<
          _$AppDatabase,
          $AutoCaptureDraftsTable,
          AutoCaptureDraft
        >,
      ),
      AutoCaptureDraft,
      PrefetchHooks Function()
    >;
typedef $$RecurringRulesTableCreateCompanionBuilder =
    RecurringRulesCompanion Function({
      required String id,
      required String type,
      required int amount,
      required String currencyCode,
      Value<String?> categoryId,
      required String accountId,
      Value<String?> toAccountId,
      Value<String?> comment,
      required String freq,
      Value<int> intervalDays,
      Value<String?> weekdays,
      Value<int?> dayOfMonth,
      Value<int?> monthOfYear,
      Value<int> timeOfDay,
      required int startAt,
      Value<int?> endAt,
      Value<int?> nextRunAt,
      Value<int?> lastRunAt,
      Value<String> status,
      Value<int> failCount,
      Value<String?> lastError,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$RecurringRulesTableUpdateCompanionBuilder =
    RecurringRulesCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<int> amount,
      Value<String> currencyCode,
      Value<String?> categoryId,
      Value<String> accountId,
      Value<String?> toAccountId,
      Value<String?> comment,
      Value<String> freq,
      Value<int> intervalDays,
      Value<String?> weekdays,
      Value<int?> dayOfMonth,
      Value<int?> monthOfYear,
      Value<int> timeOfDay,
      Value<int> startAt,
      Value<int?> endAt,
      Value<int?> nextRunAt,
      Value<int?> lastRunAt,
      Value<String> status,
      Value<int> failCount,
      Value<String?> lastError,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$RecurringRulesTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get freq => $composableBuilder(
    column: $table.freq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeOfDay => $composableBuilder(
    column: $table.timeOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextRunAt => $composableBuilder(
    column: $table.nextRunAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastRunAt => $composableBuilder(
    column: $table.lastRunAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failCount => $composableBuilder(
    column: $table.failCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecurringRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get freq => $composableBuilder(
    column: $table.freq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeOfDay => $composableBuilder(
    column: $table.timeOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextRunAt => $composableBuilder(
    column: $table.nextRunAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastRunAt => $composableBuilder(
    column: $table.lastRunAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failCount => $composableBuilder(
    column: $table.failCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecurringRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get toAccountId => $composableBuilder(
    column: $table.toAccountId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumn<String> get freq =>
      $composableBuilder(column: $table.freq, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);

  GeneratedColumn<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeOfDay =>
      $composableBuilder(column: $table.timeOfDay, builder: (column) => column);

  GeneratedColumn<int> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumn<int> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<int> get nextRunAt =>
      $composableBuilder(column: $table.nextRunAt, builder: (column) => column);

  GeneratedColumn<int> get lastRunAt =>
      $composableBuilder(column: $table.lastRunAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get failCount =>
      $composableBuilder(column: $table.failCount, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RecurringRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringRulesTable,
          RecurringRule,
          $$RecurringRulesTableFilterComposer,
          $$RecurringRulesTableOrderingComposer,
          $$RecurringRulesTableAnnotationComposer,
          $$RecurringRulesTableCreateCompanionBuilder,
          $$RecurringRulesTableUpdateCompanionBuilder,
          (
            RecurringRule,
            BaseReferences<_$AppDatabase, $RecurringRulesTable, RecurringRule>,
          ),
          RecurringRule,
          PrefetchHooks Function()
        > {
  $$RecurringRulesTableTableManager(
    _$AppDatabase db,
    $RecurringRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String?> toAccountId = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<String> freq = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<String?> weekdays = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                Value<int?> monthOfYear = const Value.absent(),
                Value<int> timeOfDay = const Value.absent(),
                Value<int> startAt = const Value.absent(),
                Value<int?> endAt = const Value.absent(),
                Value<int?> nextRunAt = const Value.absent(),
                Value<int?> lastRunAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> failCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion(
                id: id,
                type: type,
                amount: amount,
                currencyCode: currencyCode,
                categoryId: categoryId,
                accountId: accountId,
                toAccountId: toAccountId,
                comment: comment,
                freq: freq,
                intervalDays: intervalDays,
                weekdays: weekdays,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                timeOfDay: timeOfDay,
                startAt: startAt,
                endAt: endAt,
                nextRunAt: nextRunAt,
                lastRunAt: lastRunAt,
                status: status,
                failCount: failCount,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required int amount,
                required String currencyCode,
                Value<String?> categoryId = const Value.absent(),
                required String accountId,
                Value<String?> toAccountId = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                required String freq,
                Value<int> intervalDays = const Value.absent(),
                Value<String?> weekdays = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                Value<int?> monthOfYear = const Value.absent(),
                Value<int> timeOfDay = const Value.absent(),
                required int startAt,
                Value<int?> endAt = const Value.absent(),
                Value<int?> nextRunAt = const Value.absent(),
                Value<int?> lastRunAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> failCount = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion.insert(
                id: id,
                type: type,
                amount: amount,
                currencyCode: currencyCode,
                categoryId: categoryId,
                accountId: accountId,
                toAccountId: toAccountId,
                comment: comment,
                freq: freq,
                intervalDays: intervalDays,
                weekdays: weekdays,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                timeOfDay: timeOfDay,
                startAt: startAt,
                endAt: endAt,
                nextRunAt: nextRunAt,
                lastRunAt: lastRunAt,
                status: status,
                failCount: failCount,
                lastError: lastError,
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

typedef $$RecurringRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringRulesTable,
      RecurringRule,
      $$RecurringRulesTableFilterComposer,
      $$RecurringRulesTableOrderingComposer,
      $$RecurringRulesTableAnnotationComposer,
      $$RecurringRulesTableCreateCompanionBuilder,
      $$RecurringRulesTableUpdateCompanionBuilder,
      (
        RecurringRule,
        BaseReferences<_$AppDatabase, $RecurringRulesTable, RecurringRule>,
      ),
      RecurringRule,
      PrefetchHooks Function()
    >;
typedef $$RecurringExecutionsTableCreateCompanionBuilder =
    RecurringExecutionsCompanion Function({
      required String id,
      required String ruleId,
      required String title,
      required String type,
      required int amount,
      required String currencyCode,
      Value<int> settledAmount,
      Value<String?> settledCurrencyCode,
      Value<String?> accountName,
      required int scheduledDay,
      required int scheduledAt,
      required int generatedAt,
      Value<String?> billId,
      Value<String> status,
      Value<bool> isBackfill,
      Value<String?> error,
      Value<int> rowid,
    });
typedef $$RecurringExecutionsTableUpdateCompanionBuilder =
    RecurringExecutionsCompanion Function({
      Value<String> id,
      Value<String> ruleId,
      Value<String> title,
      Value<String> type,
      Value<int> amount,
      Value<String> currencyCode,
      Value<int> settledAmount,
      Value<String?> settledCurrencyCode,
      Value<String?> accountName,
      Value<int> scheduledDay,
      Value<int> scheduledAt,
      Value<int> generatedAt,
      Value<String?> billId,
      Value<String> status,
      Value<bool> isBackfill,
      Value<String?> error,
      Value<int> rowid,
    });

class $$RecurringExecutionsTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringExecutionsTable> {
  $$RecurringExecutionsTableFilterComposer({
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

  ColumnFilters<String> get ruleId => $composableBuilder(
    column: $table.ruleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settledAmount => $composableBuilder(
    column: $table.settledAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settledCurrencyCode => $composableBuilder(
    column: $table.settledCurrencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledDay => $composableBuilder(
    column: $table.scheduledDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBackfill => $composableBuilder(
    column: $table.isBackfill,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecurringExecutionsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringExecutionsTable> {
  $$RecurringExecutionsTableOrderingComposer({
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

  ColumnOrderings<String> get ruleId => $composableBuilder(
    column: $table.ruleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settledAmount => $composableBuilder(
    column: $table.settledAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settledCurrencyCode => $composableBuilder(
    column: $table.settledCurrencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledDay => $composableBuilder(
    column: $table.scheduledDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billId => $composableBuilder(
    column: $table.billId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBackfill => $composableBuilder(
    column: $table.isBackfill,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecurringExecutionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringExecutionsTable> {
  $$RecurringExecutionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ruleId =>
      $composableBuilder(column: $table.ruleId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get settledAmount => $composableBuilder(
    column: $table.settledAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get settledCurrencyCode => $composableBuilder(
    column: $table.settledCurrencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountName => $composableBuilder(
    column: $table.accountName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scheduledDay => $composableBuilder(
    column: $table.scheduledDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get billId =>
      $composableBuilder(column: $table.billId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isBackfill => $composableBuilder(
    column: $table.isBackfill,
    builder: (column) => column,
  );

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);
}

class $$RecurringExecutionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringExecutionsTable,
          RecurringExecution,
          $$RecurringExecutionsTableFilterComposer,
          $$RecurringExecutionsTableOrderingComposer,
          $$RecurringExecutionsTableAnnotationComposer,
          $$RecurringExecutionsTableCreateCompanionBuilder,
          $$RecurringExecutionsTableUpdateCompanionBuilder,
          (
            RecurringExecution,
            BaseReferences<
              _$AppDatabase,
              $RecurringExecutionsTable,
              RecurringExecution
            >,
          ),
          RecurringExecution,
          PrefetchHooks Function()
        > {
  $$RecurringExecutionsTableTableManager(
    _$AppDatabase db,
    $RecurringExecutionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringExecutionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringExecutionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RecurringExecutionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ruleId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> settledAmount = const Value.absent(),
                Value<String?> settledCurrencyCode = const Value.absent(),
                Value<String?> accountName = const Value.absent(),
                Value<int> scheduledDay = const Value.absent(),
                Value<int> scheduledAt = const Value.absent(),
                Value<int> generatedAt = const Value.absent(),
                Value<String?> billId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isBackfill = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringExecutionsCompanion(
                id: id,
                ruleId: ruleId,
                title: title,
                type: type,
                amount: amount,
                currencyCode: currencyCode,
                settledAmount: settledAmount,
                settledCurrencyCode: settledCurrencyCode,
                accountName: accountName,
                scheduledDay: scheduledDay,
                scheduledAt: scheduledAt,
                generatedAt: generatedAt,
                billId: billId,
                status: status,
                isBackfill: isBackfill,
                error: error,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ruleId,
                required String title,
                required String type,
                required int amount,
                required String currencyCode,
                Value<int> settledAmount = const Value.absent(),
                Value<String?> settledCurrencyCode = const Value.absent(),
                Value<String?> accountName = const Value.absent(),
                required int scheduledDay,
                required int scheduledAt,
                required int generatedAt,
                Value<String?> billId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isBackfill = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringExecutionsCompanion.insert(
                id: id,
                ruleId: ruleId,
                title: title,
                type: type,
                amount: amount,
                currencyCode: currencyCode,
                settledAmount: settledAmount,
                settledCurrencyCode: settledCurrencyCode,
                accountName: accountName,
                scheduledDay: scheduledDay,
                scheduledAt: scheduledAt,
                generatedAt: generatedAt,
                billId: billId,
                status: status,
                isBackfill: isBackfill,
                error: error,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecurringExecutionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringExecutionsTable,
      RecurringExecution,
      $$RecurringExecutionsTableFilterComposer,
      $$RecurringExecutionsTableOrderingComposer,
      $$RecurringExecutionsTableAnnotationComposer,
      $$RecurringExecutionsTableCreateCompanionBuilder,
      $$RecurringExecutionsTableUpdateCompanionBuilder,
      (
        RecurringExecution,
        BaseReferences<
          _$AppDatabase,
          $RecurringExecutionsTable,
          RecurringExecution
        >,
      ),
      RecurringExecution,
      PrefetchHooks Function()
    >;
typedef $$WishesTableCreateCompanionBuilder =
    WishesCompanion Function({
      required String id,
      required String title,
      Value<String?> imagePath,
      Value<String?> note,
      Value<String> currencyCode,
      Value<String> status,
      required int createdAt,
      required int updatedAt,
      Value<int?> completedAt,
      Value<int> viewCount,
      Value<int?> lastViewedAt,
      Value<String?> reportJson,
      Value<int> rowid,
    });
typedef $$WishesTableUpdateCompanionBuilder =
    WishesCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> imagePath,
      Value<String?> note,
      Value<String> currencyCode,
      Value<String> status,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> completedAt,
      Value<int> viewCount,
      Value<int?> lastViewedAt,
      Value<String?> reportJson,
      Value<int> rowid,
    });

class $$WishesTableFilterComposer
    extends Composer<_$AppDatabase, $WishesTable> {
  $$WishesTableFilterComposer({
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

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get viewCount => $composableBuilder(
    column: $table.viewCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastViewedAt => $composableBuilder(
    column: $table.lastViewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WishesTableOrderingComposer
    extends Composer<_$AppDatabase, $WishesTable> {
  $$WishesTableOrderingComposer({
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

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get viewCount => $composableBuilder(
    column: $table.viewCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastViewedAt => $composableBuilder(
    column: $table.lastViewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WishesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WishesTable> {
  $$WishesTableAnnotationComposer({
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

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get currencyCode => $composableBuilder(
    column: $table.currencyCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get viewCount =>
      $composableBuilder(column: $table.viewCount, builder: (column) => column);

  GeneratedColumn<int> get lastViewedAt => $composableBuilder(
    column: $table.lastViewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => column,
  );
}

class $$WishesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WishesTable,
          Wish,
          $$WishesTableFilterComposer,
          $$WishesTableOrderingComposer,
          $$WishesTableAnnotationComposer,
          $$WishesTableCreateCompanionBuilder,
          $$WishesTableUpdateCompanionBuilder,
          (Wish, BaseReferences<_$AppDatabase, $WishesTable, Wish>),
          Wish,
          PrefetchHooks Function()
        > {
  $$WishesTableTableManager(_$AppDatabase db, $WishesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                Value<int> viewCount = const Value.absent(),
                Value<int?> lastViewedAt = const Value.absent(),
                Value<String?> reportJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishesCompanion(
                id: id,
                title: title,
                imagePath: imagePath,
                note: note,
                currencyCode: currencyCode,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                viewCount: viewCount,
                lastViewedAt: lastViewedAt,
                reportJson: reportJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> imagePath = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> status = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> completedAt = const Value.absent(),
                Value<int> viewCount = const Value.absent(),
                Value<int?> lastViewedAt = const Value.absent(),
                Value<String?> reportJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishesCompanion.insert(
                id: id,
                title: title,
                imagePath: imagePath,
                note: note,
                currencyCode: currencyCode,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                completedAt: completedAt,
                viewCount: viewCount,
                lastViewedAt: lastViewedAt,
                reportJson: reportJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WishesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WishesTable,
      Wish,
      $$WishesTableFilterComposer,
      $$WishesTableOrderingComposer,
      $$WishesTableAnnotationComposer,
      $$WishesTableCreateCompanionBuilder,
      $$WishesTableUpdateCompanionBuilder,
      (Wish, BaseReferences<_$AppDatabase, $WishesTable, Wish>),
      Wish,
      PrefetchHooks Function()
    >;
typedef $$WishSavingsTableCreateCompanionBuilder =
    WishSavingsCompanion Function({
      required String id,
      required String wishId,
      required int amount,
      required int createdAt,
      required int updatedAt,
      Value<String?> note,
      Value<String?> linkedBillId,
      Value<int> rowid,
    });
typedef $$WishSavingsTableUpdateCompanionBuilder =
    WishSavingsCompanion Function({
      Value<String> id,
      Value<String> wishId,
      Value<int> amount,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<String?> note,
      Value<String?> linkedBillId,
      Value<int> rowid,
    });

class $$WishSavingsTableFilterComposer
    extends Composer<_$AppDatabase, $WishSavingsTable> {
  $$WishSavingsTableFilterComposer({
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

  ColumnFilters<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedBillId => $composableBuilder(
    column: $table.linkedBillId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WishSavingsTableOrderingComposer
    extends Composer<_$AppDatabase, $WishSavingsTable> {
  $$WishSavingsTableOrderingComposer({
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

  ColumnOrderings<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedBillId => $composableBuilder(
    column: $table.linkedBillId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WishSavingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WishSavingsTable> {
  $$WishSavingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wishId =>
      $composableBuilder(column: $table.wishId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get linkedBillId => $composableBuilder(
    column: $table.linkedBillId,
    builder: (column) => column,
  );
}

class $$WishSavingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WishSavingsTable,
          WishSavingRecord,
          $$WishSavingsTableFilterComposer,
          $$WishSavingsTableOrderingComposer,
          $$WishSavingsTableAnnotationComposer,
          $$WishSavingsTableCreateCompanionBuilder,
          $$WishSavingsTableUpdateCompanionBuilder,
          (
            WishSavingRecord,
            BaseReferences<_$AppDatabase, $WishSavingsTable, WishSavingRecord>,
          ),
          WishSavingRecord,
          PrefetchHooks Function()
        > {
  $$WishSavingsTableTableManager(_$AppDatabase db, $WishSavingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishSavingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishSavingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishSavingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> wishId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> linkedBillId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishSavingsCompanion(
                id: id,
                wishId: wishId,
                amount: amount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                note: note,
                linkedBillId: linkedBillId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String wishId,
                required int amount,
                required int createdAt,
                required int updatedAt,
                Value<String?> note = const Value.absent(),
                Value<String?> linkedBillId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishSavingsCompanion.insert(
                id: id,
                wishId: wishId,
                amount: amount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                note: note,
                linkedBillId: linkedBillId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WishSavingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WishSavingsTable,
      WishSavingRecord,
      $$WishSavingsTableFilterComposer,
      $$WishSavingsTableOrderingComposer,
      $$WishSavingsTableAnnotationComposer,
      $$WishSavingsTableCreateCompanionBuilder,
      $$WishSavingsTableUpdateCompanionBuilder,
      (
        WishSavingRecord,
        BaseReferences<_$AppDatabase, $WishSavingsTable, WishSavingRecord>,
      ),
      WishSavingRecord,
      PrefetchHooks Function()
    >;
typedef $$WishPricesTableCreateCompanionBuilder =
    WishPricesCompanion Function({
      required String id,
      required String wishId,
      required int price,
      required int createdAt,
      Value<String?> note,
      Value<String?> source,
      Value<int> rowid,
    });
typedef $$WishPricesTableUpdateCompanionBuilder =
    WishPricesCompanion Function({
      Value<String> id,
      Value<String> wishId,
      Value<int> price,
      Value<int> createdAt,
      Value<String?> note,
      Value<String?> source,
      Value<int> rowid,
    });

class $$WishPricesTableFilterComposer
    extends Composer<_$AppDatabase, $WishPricesTable> {
  $$WishPricesTableFilterComposer({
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

  ColumnFilters<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WishPricesTableOrderingComposer
    extends Composer<_$AppDatabase, $WishPricesTable> {
  $$WishPricesTableOrderingComposer({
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

  ColumnOrderings<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get price => $composableBuilder(
    column: $table.price,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WishPricesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WishPricesTable> {
  $$WishPricesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wishId =>
      $composableBuilder(column: $table.wishId, builder: (column) => column);

  GeneratedColumn<int> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$WishPricesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WishPricesTable,
          WishPriceRecord,
          $$WishPricesTableFilterComposer,
          $$WishPricesTableOrderingComposer,
          $$WishPricesTableAnnotationComposer,
          $$WishPricesTableCreateCompanionBuilder,
          $$WishPricesTableUpdateCompanionBuilder,
          (
            WishPriceRecord,
            BaseReferences<_$AppDatabase, $WishPricesTable, WishPriceRecord>,
          ),
          WishPriceRecord,
          PrefetchHooks Function()
        > {
  $$WishPricesTableTableManager(_$AppDatabase db, $WishPricesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishPricesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishPricesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishPricesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> wishId = const Value.absent(),
                Value<int> price = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishPricesCompanion(
                id: id,
                wishId: wishId,
                price: price,
                createdAt: createdAt,
                note: note,
                source: source,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String wishId,
                required int price,
                required int createdAt,
                Value<String?> note = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishPricesCompanion.insert(
                id: id,
                wishId: wishId,
                price: price,
                createdAt: createdAt,
                note: note,
                source: source,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WishPricesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WishPricesTable,
      WishPriceRecord,
      $$WishPricesTableFilterComposer,
      $$WishPricesTableOrderingComposer,
      $$WishPricesTableAnnotationComposer,
      $$WishPricesTableCreateCompanionBuilder,
      $$WishPricesTableUpdateCompanionBuilder,
      (
        WishPriceRecord,
        BaseReferences<_$AppDatabase, $WishPricesTable, WishPriceRecord>,
      ),
      WishPriceRecord,
      PrefetchHooks Function()
    >;
typedef $$WishMilestonesTableCreateCompanionBuilder =
    WishMilestonesCompanion Function({
      required String wishId,
      required int threshold,
      required int reachedAt,
      Value<int> rowid,
    });
typedef $$WishMilestonesTableUpdateCompanionBuilder =
    WishMilestonesCompanion Function({
      Value<String> wishId,
      Value<int> threshold,
      Value<int> reachedAt,
      Value<int> rowid,
    });

class $$WishMilestonesTableFilterComposer
    extends Composer<_$AppDatabase, $WishMilestonesTable> {
  $$WishMilestonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get threshold => $composableBuilder(
    column: $table.threshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reachedAt => $composableBuilder(
    column: $table.reachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WishMilestonesTableOrderingComposer
    extends Composer<_$AppDatabase, $WishMilestonesTable> {
  $$WishMilestonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get wishId => $composableBuilder(
    column: $table.wishId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get threshold => $composableBuilder(
    column: $table.threshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reachedAt => $composableBuilder(
    column: $table.reachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WishMilestonesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WishMilestonesTable> {
  $$WishMilestonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get wishId =>
      $composableBuilder(column: $table.wishId, builder: (column) => column);

  GeneratedColumn<int> get threshold =>
      $composableBuilder(column: $table.threshold, builder: (column) => column);

  GeneratedColumn<int> get reachedAt =>
      $composableBuilder(column: $table.reachedAt, builder: (column) => column);
}

class $$WishMilestonesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WishMilestonesTable,
          WishMilestone,
          $$WishMilestonesTableFilterComposer,
          $$WishMilestonesTableOrderingComposer,
          $$WishMilestonesTableAnnotationComposer,
          $$WishMilestonesTableCreateCompanionBuilder,
          $$WishMilestonesTableUpdateCompanionBuilder,
          (
            WishMilestone,
            BaseReferences<_$AppDatabase, $WishMilestonesTable, WishMilestone>,
          ),
          WishMilestone,
          PrefetchHooks Function()
        > {
  $$WishMilestonesTableTableManager(
    _$AppDatabase db,
    $WishMilestonesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WishMilestonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WishMilestonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WishMilestonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> wishId = const Value.absent(),
                Value<int> threshold = const Value.absent(),
                Value<int> reachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WishMilestonesCompanion(
                wishId: wishId,
                threshold: threshold,
                reachedAt: reachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String wishId,
                required int threshold,
                required int reachedAt,
                Value<int> rowid = const Value.absent(),
              }) => WishMilestonesCompanion.insert(
                wishId: wishId,
                threshold: threshold,
                reachedAt: reachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WishMilestonesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WishMilestonesTable,
      WishMilestone,
      $$WishMilestonesTableFilterComposer,
      $$WishMilestonesTableOrderingComposer,
      $$WishMilestonesTableAnnotationComposer,
      $$WishMilestonesTableCreateCompanionBuilder,
      $$WishMilestonesTableUpdateCompanionBuilder,
      (
        WishMilestone,
        BaseReferences<_$AppDatabase, $WishMilestonesTable, WishMilestone>,
      ),
      WishMilestone,
      PrefetchHooks Function()
    >;
typedef $$BudgetPlansTableCreateCompanionBuilder =
    BudgetPlansCompanion Function({
      required String id,
      required String name,
      required int defaultAmount,
      Value<bool> remindNear,
      Value<int> nearThreshold,
      Value<bool> remindOver,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BudgetPlansTableUpdateCompanionBuilder =
    BudgetPlansCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> defaultAmount,
      Value<bool> remindNear,
      Value<int> nearThreshold,
      Value<bool> remindOver,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BudgetPlansTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetPlansTable> {
  $$BudgetPlansTableFilterComposer({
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

  ColumnFilters<int> get defaultAmount => $composableBuilder(
    column: $table.defaultAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindNear => $composableBuilder(
    column: $table.remindNear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nearThreshold => $composableBuilder(
    column: $table.nearThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remindOver => $composableBuilder(
    column: $table.remindOver,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetPlansTable> {
  $$BudgetPlansTableOrderingComposer({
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

  ColumnOrderings<int> get defaultAmount => $composableBuilder(
    column: $table.defaultAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindNear => $composableBuilder(
    column: $table.remindNear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nearThreshold => $composableBuilder(
    column: $table.nearThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remindOver => $composableBuilder(
    column: $table.remindOver,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetPlansTable> {
  $$BudgetPlansTableAnnotationComposer({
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

  GeneratedColumn<int> get defaultAmount => $composableBuilder(
    column: $table.defaultAmount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get remindNear => $composableBuilder(
    column: $table.remindNear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nearThreshold => $composableBuilder(
    column: $table.nearThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get remindOver => $composableBuilder(
    column: $table.remindOver,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetPlansTable,
          BudgetPlan,
          $$BudgetPlansTableFilterComposer,
          $$BudgetPlansTableOrderingComposer,
          $$BudgetPlansTableAnnotationComposer,
          $$BudgetPlansTableCreateCompanionBuilder,
          $$BudgetPlansTableUpdateCompanionBuilder,
          (
            BudgetPlan,
            BaseReferences<_$AppDatabase, $BudgetPlansTable, BudgetPlan>,
          ),
          BudgetPlan,
          PrefetchHooks Function()
        > {
  $$BudgetPlansTableTableManager(_$AppDatabase db, $BudgetPlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> defaultAmount = const Value.absent(),
                Value<bool> remindNear = const Value.absent(),
                Value<int> nearThreshold = const Value.absent(),
                Value<bool> remindOver = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetPlansCompanion(
                id: id,
                name: name,
                defaultAmount: defaultAmount,
                remindNear: remindNear,
                nearThreshold: nearThreshold,
                remindOver: remindOver,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required int defaultAmount,
                Value<bool> remindNear = const Value.absent(),
                Value<int> nearThreshold = const Value.absent(),
                Value<bool> remindOver = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetPlansCompanion.insert(
                id: id,
                name: name,
                defaultAmount: defaultAmount,
                remindNear: remindNear,
                nearThreshold: nearThreshold,
                remindOver: remindOver,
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

typedef $$BudgetPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetPlansTable,
      BudgetPlan,
      $$BudgetPlansTableFilterComposer,
      $$BudgetPlansTableOrderingComposer,
      $$BudgetPlansTableAnnotationComposer,
      $$BudgetPlansTableCreateCompanionBuilder,
      $$BudgetPlansTableUpdateCompanionBuilder,
      (
        BudgetPlan,
        BaseReferences<_$AppDatabase, $BudgetPlansTable, BudgetPlan>,
      ),
      BudgetPlan,
      PrefetchHooks Function()
    >;
typedef $$BudgetConfigsTableCreateCompanionBuilder =
    BudgetConfigsCompanion Function({
      required String id,
      required String planId,
      required int effectiveYear,
      required int effectiveMonth,
      required int amount,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BudgetConfigsTableUpdateCompanionBuilder =
    BudgetConfigsCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<int> effectiveYear,
      Value<int> effectiveMonth,
      Value<int> amount,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BudgetConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetConfigsTable> {
  $$BudgetConfigsTableFilterComposer({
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

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get effectiveYear => $composableBuilder(
    column: $table.effectiveYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get effectiveMonth => $composableBuilder(
    column: $table.effectiveMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetConfigsTable> {
  $$BudgetConfigsTableOrderingComposer({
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

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get effectiveYear => $composableBuilder(
    column: $table.effectiveYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get effectiveMonth => $composableBuilder(
    column: $table.effectiveMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetConfigsTable> {
  $$BudgetConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<int> get effectiveYear => $composableBuilder(
    column: $table.effectiveYear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get effectiveMonth => $composableBuilder(
    column: $table.effectiveMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetConfigsTable,
          BudgetConfig,
          $$BudgetConfigsTableFilterComposer,
          $$BudgetConfigsTableOrderingComposer,
          $$BudgetConfigsTableAnnotationComposer,
          $$BudgetConfigsTableCreateCompanionBuilder,
          $$BudgetConfigsTableUpdateCompanionBuilder,
          (
            BudgetConfig,
            BaseReferences<_$AppDatabase, $BudgetConfigsTable, BudgetConfig>,
          ),
          BudgetConfig,
          PrefetchHooks Function()
        > {
  $$BudgetConfigsTableTableManager(_$AppDatabase db, $BudgetConfigsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<int> effectiveYear = const Value.absent(),
                Value<int> effectiveMonth = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetConfigsCompanion(
                id: id,
                planId: planId,
                effectiveYear: effectiveYear,
                effectiveMonth: effectiveMonth,
                amount: amount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required int effectiveYear,
                required int effectiveMonth,
                required int amount,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetConfigsCompanion.insert(
                id: id,
                planId: planId,
                effectiveYear: effectiveYear,
                effectiveMonth: effectiveMonth,
                amount: amount,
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

typedef $$BudgetConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetConfigsTable,
      BudgetConfig,
      $$BudgetConfigsTableFilterComposer,
      $$BudgetConfigsTableOrderingComposer,
      $$BudgetConfigsTableAnnotationComposer,
      $$BudgetConfigsTableCreateCompanionBuilder,
      $$BudgetConfigsTableUpdateCompanionBuilder,
      (
        BudgetConfig,
        BaseReferences<_$AppDatabase, $BudgetConfigsTable, BudgetConfig>,
      ),
      BudgetConfig,
      PrefetchHooks Function()
    >;
typedef $$BudgetMonthsTableCreateCompanionBuilder =
    BudgetMonthsCompanion Function({
      required String id,
      required String planId,
      required int year,
      required int month,
      required int amount,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BudgetMonthsTableUpdateCompanionBuilder =
    BudgetMonthsCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<int> year,
      Value<int> month,
      Value<int> amount,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BudgetMonthsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetMonthsTable> {
  $$BudgetMonthsTableFilterComposer({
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

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetMonthsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetMonthsTable> {
  $$BudgetMonthsTableOrderingComposer({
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

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetMonthsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetMonthsTable> {
  $$BudgetMonthsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetMonthsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetMonthsTable,
          BudgetMonth,
          $$BudgetMonthsTableFilterComposer,
          $$BudgetMonthsTableOrderingComposer,
          $$BudgetMonthsTableAnnotationComposer,
          $$BudgetMonthsTableCreateCompanionBuilder,
          $$BudgetMonthsTableUpdateCompanionBuilder,
          (
            BudgetMonth,
            BaseReferences<_$AppDatabase, $BudgetMonthsTable, BudgetMonth>,
          ),
          BudgetMonth,
          PrefetchHooks Function()
        > {
  $$BudgetMonthsTableTableManager(_$AppDatabase db, $BudgetMonthsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetMonthsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetMonthsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetMonthsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<int> month = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetMonthsCompanion(
                id: id,
                planId: planId,
                year: year,
                month: month,
                amount: amount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required int year,
                required int month,
                required int amount,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetMonthsCompanion.insert(
                id: id,
                planId: planId,
                year: year,
                month: month,
                amount: amount,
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

typedef $$BudgetMonthsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetMonthsTable,
      BudgetMonth,
      $$BudgetMonthsTableFilterComposer,
      $$BudgetMonthsTableOrderingComposer,
      $$BudgetMonthsTableAnnotationComposer,
      $$BudgetMonthsTableCreateCompanionBuilder,
      $$BudgetMonthsTableUpdateCompanionBuilder,
      (
        BudgetMonth,
        BaseReferences<_$AppDatabase, $BudgetMonthsTable, BudgetMonth>,
      ),
      BudgetMonth,
      PrefetchHooks Function()
    >;
typedef $$BudgetAllocationsTableCreateCompanionBuilder =
    BudgetAllocationsCompanion Function({
      required String id,
      required String planId,
      required String ownerType,
      required String ownerId,
      required String categoryId,
      required int amount,
      Value<int> sort,
      required int createdAt,
      required int updatedAt,
      Value<int> rowid,
    });
typedef $$BudgetAllocationsTableUpdateCompanionBuilder =
    BudgetAllocationsCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<String> ownerType,
      Value<String> ownerId,
      Value<String> categoryId,
      Value<int> amount,
      Value<int> sort,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int> rowid,
    });

class $$BudgetAllocationsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetAllocationsTable> {
  $$BudgetAllocationsTableFilterComposer({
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

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerType => $composableBuilder(
    column: $table.ownerType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetAllocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetAllocationsTable> {
  $$BudgetAllocationsTableOrderingComposer({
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

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerType => $composableBuilder(
    column: $table.ownerType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sort => $composableBuilder(
    column: $table.sort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetAllocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetAllocationsTable> {
  $$BudgetAllocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<String> get ownerType =>
      $composableBuilder(column: $table.ownerType, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetAllocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetAllocationsTable,
          BudgetAllocation,
          $$BudgetAllocationsTableFilterComposer,
          $$BudgetAllocationsTableOrderingComposer,
          $$BudgetAllocationsTableAnnotationComposer,
          $$BudgetAllocationsTableCreateCompanionBuilder,
          $$BudgetAllocationsTableUpdateCompanionBuilder,
          (
            BudgetAllocation,
            BaseReferences<
              _$AppDatabase,
              $BudgetAllocationsTable,
              BudgetAllocation
            >,
          ),
          BudgetAllocation,
          PrefetchHooks Function()
        > {
  $$BudgetAllocationsTableTableManager(
    _$AppDatabase db,
    $BudgetAllocationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetAllocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetAllocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetAllocationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<String> ownerType = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> sort = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetAllocationsCompanion(
                id: id,
                planId: planId,
                ownerType: ownerType,
                ownerId: ownerId,
                categoryId: categoryId,
                amount: amount,
                sort: sort,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required String ownerType,
                required String ownerId,
                required String categoryId,
                required int amount,
                Value<int> sort = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetAllocationsCompanion.insert(
                id: id,
                planId: planId,
                ownerType: ownerType,
                ownerId: ownerId,
                categoryId: categoryId,
                amount: amount,
                sort: sort,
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

typedef $$BudgetAllocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetAllocationsTable,
      BudgetAllocation,
      $$BudgetAllocationsTableFilterComposer,
      $$BudgetAllocationsTableOrderingComposer,
      $$BudgetAllocationsTableAnnotationComposer,
      $$BudgetAllocationsTableCreateCompanionBuilder,
      $$BudgetAllocationsTableUpdateCompanionBuilder,
      (
        BudgetAllocation,
        BaseReferences<
          _$AppDatabase,
          $BudgetAllocationsTable,
          BudgetAllocation
        >,
      ),
      BudgetAllocation,
      PrefetchHooks Function()
    >;
typedef $$BudgetReminderEventsTableCreateCompanionBuilder =
    BudgetReminderEventsCompanion Function({
      required String id,
      required String planId,
      required String scope,
      required String periodKey,
      required String targetType,
      required String targetId,
      required String targetName,
      required int level,
      required int budgetAmount,
      required int spent,
      required int ratioBp,
      required String batchId,
      required int triggeredAt,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$BudgetReminderEventsTableUpdateCompanionBuilder =
    BudgetReminderEventsCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<String> scope,
      Value<String> periodKey,
      Value<String> targetType,
      Value<String> targetId,
      Value<String> targetName,
      Value<int> level,
      Value<int> budgetAmount,
      Value<int> spent,
      Value<int> ratioBp,
      Value<String> batchId,
      Value<int> triggeredAt,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$BudgetReminderEventsTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetReminderEventsTable> {
  $$BudgetReminderEventsTableFilterComposer({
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

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get budgetAmount => $composableBuilder(
    column: $table.budgetAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get spent => $composableBuilder(
    column: $table.spent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ratioBp => $composableBuilder(
    column: $table.ratioBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get triggeredAt => $composableBuilder(
    column: $table.triggeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetReminderEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetReminderEventsTable> {
  $$BudgetReminderEventsTableOrderingComposer({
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

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get budgetAmount => $composableBuilder(
    column: $table.budgetAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get spent => $composableBuilder(
    column: $table.spent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ratioBp => $composableBuilder(
    column: $table.ratioBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get triggeredAt => $composableBuilder(
    column: $table.triggeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetReminderEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetReminderEventsTable> {
  $$BudgetReminderEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get periodKey =>
      $composableBuilder(column: $table.periodKey, builder: (column) => column);

  GeneratedColumn<String> get targetType => $composableBuilder(
    column: $table.targetType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get budgetAmount => $composableBuilder(
    column: $table.budgetAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get spent =>
      $composableBuilder(column: $table.spent, builder: (column) => column);

  GeneratedColumn<int> get ratioBp =>
      $composableBuilder(column: $table.ratioBp, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<int> get triggeredAt => $composableBuilder(
    column: $table.triggeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BudgetReminderEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetReminderEventsTable,
          BudgetReminderEvent,
          $$BudgetReminderEventsTableFilterComposer,
          $$BudgetReminderEventsTableOrderingComposer,
          $$BudgetReminderEventsTableAnnotationComposer,
          $$BudgetReminderEventsTableCreateCompanionBuilder,
          $$BudgetReminderEventsTableUpdateCompanionBuilder,
          (
            BudgetReminderEvent,
            BaseReferences<
              _$AppDatabase,
              $BudgetReminderEventsTable,
              BudgetReminderEvent
            >,
          ),
          BudgetReminderEvent,
          PrefetchHooks Function()
        > {
  $$BudgetReminderEventsTableTableManager(
    _$AppDatabase db,
    $BudgetReminderEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetReminderEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetReminderEventsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BudgetReminderEventsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> periodKey = const Value.absent(),
                Value<String> targetType = const Value.absent(),
                Value<String> targetId = const Value.absent(),
                Value<String> targetName = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<int> budgetAmount = const Value.absent(),
                Value<int> spent = const Value.absent(),
                Value<int> ratioBp = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<int> triggeredAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetReminderEventsCompanion(
                id: id,
                planId: planId,
                scope: scope,
                periodKey: periodKey,
                targetType: targetType,
                targetId: targetId,
                targetName: targetName,
                level: level,
                budgetAmount: budgetAmount,
                spent: spent,
                ratioBp: ratioBp,
                batchId: batchId,
                triggeredAt: triggeredAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required String scope,
                required String periodKey,
                required String targetType,
                required String targetId,
                required String targetName,
                required int level,
                required int budgetAmount,
                required int spent,
                required int ratioBp,
                required String batchId,
                required int triggeredAt,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetReminderEventsCompanion.insert(
                id: id,
                planId: planId,
                scope: scope,
                periodKey: periodKey,
                targetType: targetType,
                targetId: targetId,
                targetName: targetName,
                level: level,
                budgetAmount: budgetAmount,
                spent: spent,
                ratioBp: ratioBp,
                batchId: batchId,
                triggeredAt: triggeredAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetReminderEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetReminderEventsTable,
      BudgetReminderEvent,
      $$BudgetReminderEventsTableFilterComposer,
      $$BudgetReminderEventsTableOrderingComposer,
      $$BudgetReminderEventsTableAnnotationComposer,
      $$BudgetReminderEventsTableCreateCompanionBuilder,
      $$BudgetReminderEventsTableUpdateCompanionBuilder,
      (
        BudgetReminderEvent,
        BaseReferences<
          _$AppDatabase,
          $BudgetReminderEventsTable,
          BudgetReminderEvent
        >,
      ),
      BudgetReminderEvent,
      PrefetchHooks Function()
    >;
typedef $$BudgetMutesTableCreateCompanionBuilder =
    BudgetMutesCompanion Function({
      required String id,
      required String planId,
      required String scope,
      required String periodKey,
      required int until,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$BudgetMutesTableUpdateCompanionBuilder =
    BudgetMutesCompanion Function({
      Value<String> id,
      Value<String> planId,
      Value<String> scope,
      Value<String> periodKey,
      Value<int> until,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$BudgetMutesTableFilterComposer
    extends Composer<_$AppDatabase, $BudgetMutesTable> {
  $$BudgetMutesTableFilterComposer({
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

  ColumnFilters<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get until => $composableBuilder(
    column: $table.until,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetMutesTableOrderingComposer
    extends Composer<_$AppDatabase, $BudgetMutesTable> {
  $$BudgetMutesTableOrderingComposer({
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

  ColumnOrderings<String> get planId => $composableBuilder(
    column: $table.planId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get until => $composableBuilder(
    column: $table.until,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetMutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BudgetMutesTable> {
  $$BudgetMutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get planId =>
      $composableBuilder(column: $table.planId, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get periodKey =>
      $composableBuilder(column: $table.periodKey, builder: (column) => column);

  GeneratedColumn<int> get until =>
      $composableBuilder(column: $table.until, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BudgetMutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BudgetMutesTable,
          BudgetMute,
          $$BudgetMutesTableFilterComposer,
          $$BudgetMutesTableOrderingComposer,
          $$BudgetMutesTableAnnotationComposer,
          $$BudgetMutesTableCreateCompanionBuilder,
          $$BudgetMutesTableUpdateCompanionBuilder,
          (
            BudgetMute,
            BaseReferences<_$AppDatabase, $BudgetMutesTable, BudgetMute>,
          ),
          BudgetMute,
          PrefetchHooks Function()
        > {
  $$BudgetMutesTableTableManager(_$AppDatabase db, $BudgetMutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetMutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetMutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BudgetMutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> planId = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> periodKey = const Value.absent(),
                Value<int> until = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BudgetMutesCompanion(
                id: id,
                planId: planId,
                scope: scope,
                periodKey: periodKey,
                until: until,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String planId,
                required String scope,
                required String periodKey,
                required int until,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => BudgetMutesCompanion.insert(
                id: id,
                planId: planId,
                scope: scope,
                periodKey: periodKey,
                until: until,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetMutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BudgetMutesTable,
      BudgetMute,
      $$BudgetMutesTableFilterComposer,
      $$BudgetMutesTableOrderingComposer,
      $$BudgetMutesTableAnnotationComposer,
      $$BudgetMutesTableCreateCompanionBuilder,
      $$BudgetMutesTableUpdateCompanionBuilder,
      (
        BudgetMute,
        BaseReferences<_$AppDatabase, $BudgetMutesTable, BudgetMute>,
      ),
      BudgetMute,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$TagGroupsTableTableManager get tagGroups =>
      $$TagGroupsTableTableManager(_db, _db.tagGroups);
  $$BillsTableTableManager get bills =>
      $$BillsTableTableManager(_db, _db.bills);
  $$BillTagsTableTableManager get billTags =>
      $$BillTagsTableTableManager(_db, _db.billTags);
  $$BillLocationsTableTableManager get billLocations =>
      $$BillLocationsTableTableManager(_db, _db.billLocations);
  $$BillListsTableTableManager get billLists =>
      $$BillListsTableTableManager(_db, _db.billLists);
  $$BillListItemsTableTableManager get billListItems =>
      $$BillListItemsTableTableManager(_db, _db.billListItems);
  $$BillListSectionsTableTableManager get billListSections =>
      $$BillListSectionsTableTableManager(_db, _db.billListSections);
  $$BalanceSnapshotsTableTableManager get balanceSnapshots =>
      $$BalanceSnapshotsTableTableManager(_db, _db.balanceSnapshots);
  $$TransfersTableTableManager get transfers =>
      $$TransfersTableTableManager(_db, _db.transfers);
  $$LendsTableTableManager get lends =>
      $$LendsTableTableManager(_db, _db.lends);
  $$RefundsTableTableManager get refunds =>
      $$RefundsTableTableManager(_db, _db.refunds);
  $$ReimbursementsTableTableManager get reimbursements =>
      $$ReimbursementsTableTableManager(_db, _db.reimbursements);
  $$InstalmentsTableTableManager get instalments =>
      $$InstalmentsTableTableManager(_db, _db.instalments);
  $$BudgetsTableTableManager get budgets =>
      $$BudgetsTableTableManager(_db, _db.budgets);
  $$ImportMappingsTableTableManager get importMappings =>
      $$ImportMappingsTableTableManager(_db, _db.importMappings);
  $$YearReportsTableTableManager get yearReports =>
      $$YearReportsTableTableManager(_db, _db.yearReports);
  $$AutoCaptureDraftsTableTableManager get autoCaptureDrafts =>
      $$AutoCaptureDraftsTableTableManager(_db, _db.autoCaptureDrafts);
  $$RecurringRulesTableTableManager get recurringRules =>
      $$RecurringRulesTableTableManager(_db, _db.recurringRules);
  $$RecurringExecutionsTableTableManager get recurringExecutions =>
      $$RecurringExecutionsTableTableManager(_db, _db.recurringExecutions);
  $$WishesTableTableManager get wishes =>
      $$WishesTableTableManager(_db, _db.wishes);
  $$WishSavingsTableTableManager get wishSavings =>
      $$WishSavingsTableTableManager(_db, _db.wishSavings);
  $$WishPricesTableTableManager get wishPrices =>
      $$WishPricesTableTableManager(_db, _db.wishPrices);
  $$WishMilestonesTableTableManager get wishMilestones =>
      $$WishMilestonesTableTableManager(_db, _db.wishMilestones);
  $$BudgetPlansTableTableManager get budgetPlans =>
      $$BudgetPlansTableTableManager(_db, _db.budgetPlans);
  $$BudgetConfigsTableTableManager get budgetConfigs =>
      $$BudgetConfigsTableTableManager(_db, _db.budgetConfigs);
  $$BudgetMonthsTableTableManager get budgetMonths =>
      $$BudgetMonthsTableTableManager(_db, _db.budgetMonths);
  $$BudgetAllocationsTableTableManager get budgetAllocations =>
      $$BudgetAllocationsTableTableManager(_db, _db.budgetAllocations);
  $$BudgetReminderEventsTableTableManager get budgetReminderEvents =>
      $$BudgetReminderEventsTableTableManager(_db, _db.budgetReminderEvents);
  $$BudgetMutesTableTableManager get budgetMutes =>
      $$BudgetMutesTableTableManager(_db, _db.budgetMutes);
}
