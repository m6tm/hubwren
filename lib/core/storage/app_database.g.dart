// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ServersTable extends Servers with TableInfo<$ServersTable, ServerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<McpTransport?, String> transport =
      GeneratedColumn<String>(
        'transport',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<McpTransport?>($ServersTable.$convertertransportn);
  @override
  late final GeneratedColumnWithTypeConverter<McpTransport?, String>
  detectedTransport = GeneratedColumn<String>(
    'detected_transport',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<McpTransport?>($ServersTable.$converterdetectedTransportn);
  static const VerificationMeta _isGatewayMeta = const VerificationMeta(
    'isGateway',
  );
  @override
  late final GeneratedColumn<bool> isGateway = GeneratedColumn<bool>(
    'is_gateway',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_gateway" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  headers = GeneratedColumn<String>(
    'headers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Map<String, Object?>>($ServersTable.$converterheaders);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String>
  secretHeaderNames = GeneratedColumn<String>(
    'secret_header_names',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<String>>($ServersTable.$convertersecretHeaderNames);
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ServerStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ServerStatus>($ServersTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> statusAt =
      GeneratedColumn<int>(
        'status_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ServersTable.$converterstatusAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    url,
    transport,
    detectedTransport,
    isGateway,
    headers,
    secretHeaderNames,
    enabled,
    status,
    statusAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'servers';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServerRow> instance, {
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
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('is_gateway')) {
      context.handle(
        _isGatewayMeta,
        isGateway.isAcceptableOrUnknown(data['is_gateway']!, _isGatewayMeta),
      );
    } else if (isInserting) {
      context.missing(_isGatewayMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ServerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServerRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      transport: $ServersTable.$convertertransportn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}transport'],
        ),
      ),
      detectedTransport: $ServersTable.$converterdetectedTransportn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}detected_transport'],
        ),
      ),
      isGateway: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_gateway'],
      )!,
      headers: $ServersTable.$converterheaders.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}headers'],
        )!,
      ),
      secretHeaderNames: $ServersTable.$convertersecretHeaderNames.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}secret_header_names'],
        )!,
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      status: $ServersTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      statusAt: $ServersTable.$converterstatusAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status_at'],
        ),
      ),
    );
  }

  @override
  $ServersTable createAlias(String alias) {
    return $ServersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<McpTransport, String, String> $convertertransport =
      const EnumNameConverter<McpTransport>(McpTransport.values);
  static JsonTypeConverter2<McpTransport?, String?, String?>
  $convertertransportn = JsonTypeConverter2.asNullable($convertertransport);
  static JsonTypeConverter2<McpTransport, String, String>
  $converterdetectedTransport = const EnumNameConverter<McpTransport>(
    McpTransport.values,
  );
  static JsonTypeConverter2<McpTransport?, String?, String?>
  $converterdetectedTransportn = JsonTypeConverter2.asNullable(
    $converterdetectedTransport,
  );
  static TypeConverter<Map<String, Object?>, String> $converterheaders =
      const JsonObjectConverter();
  static TypeConverter<List<String>, String> $convertersecretHeaderNames =
      const JsonListConverter();
  static JsonTypeConverter2<ServerStatus, String, String> $converterstatus =
      const EnumNameConverter<ServerStatus>(ServerStatus.values);
  static TypeConverter<DateTime, int> $converterstatusAt =
      const TimeConverter();
  static TypeConverter<DateTime?, int?> $converterstatusAtn =
      NullAwareTypeConverter.wrap($converterstatusAt);
}

class ServerRow extends DataClass implements Insertable<ServerRow> {
  final String id;
  final String name;
  final String url;
  final McpTransport? transport;
  final McpTransport? detectedTransport;
  final bool isGateway;
  final Map<String, Object?> headers;
  final List<String> secretHeaderNames;
  final bool enabled;
  final ServerStatus status;
  final DateTime? statusAt;
  const ServerRow({
    required this.id,
    required this.name,
    required this.url,
    this.transport,
    this.detectedTransport,
    required this.isGateway,
    required this.headers,
    required this.secretHeaderNames,
    required this.enabled,
    required this.status,
    this.statusAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['url'] = Variable<String>(url);
    if (!nullToAbsent || transport != null) {
      map['transport'] = Variable<String>(
        $ServersTable.$convertertransportn.toSql(transport),
      );
    }
    if (!nullToAbsent || detectedTransport != null) {
      map['detected_transport'] = Variable<String>(
        $ServersTable.$converterdetectedTransportn.toSql(detectedTransport),
      );
    }
    map['is_gateway'] = Variable<bool>(isGateway);
    {
      map['headers'] = Variable<String>(
        $ServersTable.$converterheaders.toSql(headers),
      );
    }
    {
      map['secret_header_names'] = Variable<String>(
        $ServersTable.$convertersecretHeaderNames.toSql(secretHeaderNames),
      );
    }
    map['enabled'] = Variable<bool>(enabled);
    {
      map['status'] = Variable<String>(
        $ServersTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || statusAt != null) {
      map['status_at'] = Variable<int>(
        $ServersTable.$converterstatusAtn.toSql(statusAt),
      );
    }
    return map;
  }

  ServersCompanion toCompanion(bool nullToAbsent) {
    return ServersCompanion(
      id: Value(id),
      name: Value(name),
      url: Value(url),
      transport: transport == null && nullToAbsent
          ? const Value.absent()
          : Value(transport),
      detectedTransport: detectedTransport == null && nullToAbsent
          ? const Value.absent()
          : Value(detectedTransport),
      isGateway: Value(isGateway),
      headers: Value(headers),
      secretHeaderNames: Value(secretHeaderNames),
      enabled: Value(enabled),
      status: Value(status),
      statusAt: statusAt == null && nullToAbsent
          ? const Value.absent()
          : Value(statusAt),
    );
  }

  factory ServerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServerRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      url: serializer.fromJson<String>(json['url']),
      transport: $ServersTable.$convertertransportn.fromJson(
        serializer.fromJson<String?>(json['transport']),
      ),
      detectedTransport: $ServersTable.$converterdetectedTransportn.fromJson(
        serializer.fromJson<String?>(json['detectedTransport']),
      ),
      isGateway: serializer.fromJson<bool>(json['isGateway']),
      headers: serializer.fromJson<Map<String, Object?>>(json['headers']),
      secretHeaderNames: serializer.fromJson<List<String>>(
        json['secretHeaderNames'],
      ),
      enabled: serializer.fromJson<bool>(json['enabled']),
      status: $ServersTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      statusAt: serializer.fromJson<DateTime?>(json['statusAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'url': serializer.toJson<String>(url),
      'transport': serializer.toJson<String?>(
        $ServersTable.$convertertransportn.toJson(transport),
      ),
      'detectedTransport': serializer.toJson<String?>(
        $ServersTable.$converterdetectedTransportn.toJson(detectedTransport),
      ),
      'isGateway': serializer.toJson<bool>(isGateway),
      'headers': serializer.toJson<Map<String, Object?>>(headers),
      'secretHeaderNames': serializer.toJson<List<String>>(secretHeaderNames),
      'enabled': serializer.toJson<bool>(enabled),
      'status': serializer.toJson<String>(
        $ServersTable.$converterstatus.toJson(status),
      ),
      'statusAt': serializer.toJson<DateTime?>(statusAt),
    };
  }

  ServerRow copyWith({
    String? id,
    String? name,
    String? url,
    Value<McpTransport?> transport = const Value.absent(),
    Value<McpTransport?> detectedTransport = const Value.absent(),
    bool? isGateway,
    Map<String, Object?>? headers,
    List<String>? secretHeaderNames,
    bool? enabled,
    ServerStatus? status,
    Value<DateTime?> statusAt = const Value.absent(),
  }) => ServerRow(
    id: id ?? this.id,
    name: name ?? this.name,
    url: url ?? this.url,
    transport: transport.present ? transport.value : this.transport,
    detectedTransport: detectedTransport.present
        ? detectedTransport.value
        : this.detectedTransport,
    isGateway: isGateway ?? this.isGateway,
    headers: headers ?? this.headers,
    secretHeaderNames: secretHeaderNames ?? this.secretHeaderNames,
    enabled: enabled ?? this.enabled,
    status: status ?? this.status,
    statusAt: statusAt.present ? statusAt.value : this.statusAt,
  );
  ServerRow copyWithCompanion(ServersCompanion data) {
    return ServerRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      url: data.url.present ? data.url.value : this.url,
      transport: data.transport.present ? data.transport.value : this.transport,
      detectedTransport: data.detectedTransport.present
          ? data.detectedTransport.value
          : this.detectedTransport,
      isGateway: data.isGateway.present ? data.isGateway.value : this.isGateway,
      headers: data.headers.present ? data.headers.value : this.headers,
      secretHeaderNames: data.secretHeaderNames.present
          ? data.secretHeaderNames.value
          : this.secretHeaderNames,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      status: data.status.present ? data.status.value : this.status,
      statusAt: data.statusAt.present ? data.statusAt.value : this.statusAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServerRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('transport: $transport, ')
          ..write('detectedTransport: $detectedTransport, ')
          ..write('isGateway: $isGateway, ')
          ..write('headers: $headers, ')
          ..write('secretHeaderNames: $secretHeaderNames, ')
          ..write('enabled: $enabled, ')
          ..write('status: $status, ')
          ..write('statusAt: $statusAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    url,
    transport,
    detectedTransport,
    isGateway,
    headers,
    secretHeaderNames,
    enabled,
    status,
    statusAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServerRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.url == this.url &&
          other.transport == this.transport &&
          other.detectedTransport == this.detectedTransport &&
          other.isGateway == this.isGateway &&
          other.headers == this.headers &&
          other.secretHeaderNames == this.secretHeaderNames &&
          other.enabled == this.enabled &&
          other.status == this.status &&
          other.statusAt == this.statusAt);
}

class ServersCompanion extends UpdateCompanion<ServerRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> url;
  final Value<McpTransport?> transport;
  final Value<McpTransport?> detectedTransport;
  final Value<bool> isGateway;
  final Value<Map<String, Object?>> headers;
  final Value<List<String>> secretHeaderNames;
  final Value<bool> enabled;
  final Value<ServerStatus> status;
  final Value<DateTime?> statusAt;
  final Value<int> rowid;
  const ServersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.url = const Value.absent(),
    this.transport = const Value.absent(),
    this.detectedTransport = const Value.absent(),
    this.isGateway = const Value.absent(),
    this.headers = const Value.absent(),
    this.secretHeaderNames = const Value.absent(),
    this.enabled = const Value.absent(),
    this.status = const Value.absent(),
    this.statusAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServersCompanion.insert({
    required String id,
    required String name,
    required String url,
    this.transport = const Value.absent(),
    this.detectedTransport = const Value.absent(),
    required bool isGateway,
    required Map<String, Object?> headers,
    required List<String> secretHeaderNames,
    required bool enabled,
    required ServerStatus status,
    this.statusAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       url = Value(url),
       isGateway = Value(isGateway),
       headers = Value(headers),
       secretHeaderNames = Value(secretHeaderNames),
       enabled = Value(enabled),
       status = Value(status);
  static Insertable<ServerRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? url,
    Expression<String>? transport,
    Expression<String>? detectedTransport,
    Expression<bool>? isGateway,
    Expression<String>? headers,
    Expression<String>? secretHeaderNames,
    Expression<bool>? enabled,
    Expression<String>? status,
    Expression<int>? statusAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (url != null) 'url': url,
      if (transport != null) 'transport': transport,
      if (detectedTransport != null) 'detected_transport': detectedTransport,
      if (isGateway != null) 'is_gateway': isGateway,
      if (headers != null) 'headers': headers,
      if (secretHeaderNames != null) 'secret_header_names': secretHeaderNames,
      if (enabled != null) 'enabled': enabled,
      if (status != null) 'status': status,
      if (statusAt != null) 'status_at': statusAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? url,
    Value<McpTransport?>? transport,
    Value<McpTransport?>? detectedTransport,
    Value<bool>? isGateway,
    Value<Map<String, Object?>>? headers,
    Value<List<String>>? secretHeaderNames,
    Value<bool>? enabled,
    Value<ServerStatus>? status,
    Value<DateTime?>? statusAt,
    Value<int>? rowid,
  }) {
    return ServersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      transport: transport ?? this.transport,
      detectedTransport: detectedTransport ?? this.detectedTransport,
      isGateway: isGateway ?? this.isGateway,
      headers: headers ?? this.headers,
      secretHeaderNames: secretHeaderNames ?? this.secretHeaderNames,
      enabled: enabled ?? this.enabled,
      status: status ?? this.status,
      statusAt: statusAt ?? this.statusAt,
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
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (transport.present) {
      map['transport'] = Variable<String>(
        $ServersTable.$convertertransportn.toSql(transport.value),
      );
    }
    if (detectedTransport.present) {
      map['detected_transport'] = Variable<String>(
        $ServersTable.$converterdetectedTransportn.toSql(
          detectedTransport.value,
        ),
      );
    }
    if (isGateway.present) {
      map['is_gateway'] = Variable<bool>(isGateway.value);
    }
    if (headers.present) {
      map['headers'] = Variable<String>(
        $ServersTable.$converterheaders.toSql(headers.value),
      );
    }
    if (secretHeaderNames.present) {
      map['secret_header_names'] = Variable<String>(
        $ServersTable.$convertersecretHeaderNames.toSql(
          secretHeaderNames.value,
        ),
      );
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ServersTable.$converterstatus.toSql(status.value),
      );
    }
    if (statusAt.present) {
      map['status_at'] = Variable<int>(
        $ServersTable.$converterstatusAtn.toSql(statusAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('url: $url, ')
          ..write('transport: $transport, ')
          ..write('detectedTransport: $detectedTransport, ')
          ..write('isGateway: $isGateway, ')
          ..write('headers: $headers, ')
          ..write('secretHeaderNames: $secretHeaderNames, ')
          ..write('enabled: $enabled, ')
          ..write('status: $status, ')
          ..write('statusAt: $statusAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ServerCatalogsTable extends ServerCatalogs
    with TableInfo<$ServerCatalogsTable, ServerCatalogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ServerCatalogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Map<String, Object?>>($ServerCatalogsTable.$convertercontent);
  @override
  List<GeneratedColumn> get $columns => [serverId, content];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'server_catalogs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ServerCatalogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {serverId};
  @override
  ServerCatalogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ServerCatalogRow(
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
      content: $ServerCatalogsTable.$convertercontent.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}content'],
        )!,
      ),
    );
  }

  @override
  $ServerCatalogsTable createAlias(String alias) {
    return $ServerCatalogsTable(attachedDatabase, alias);
  }

  static TypeConverter<Map<String, Object?>, String> $convertercontent =
      const JsonObjectConverter();
}

class ServerCatalogRow extends DataClass
    implements Insertable<ServerCatalogRow> {
  final String serverId;
  final Map<String, Object?> content;
  const ServerCatalogRow({required this.serverId, required this.content});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server_id'] = Variable<String>(serverId);
    {
      map['content'] = Variable<String>(
        $ServerCatalogsTable.$convertercontent.toSql(content),
      );
    }
    return map;
  }

  ServerCatalogsCompanion toCompanion(bool nullToAbsent) {
    return ServerCatalogsCompanion(
      serverId: Value(serverId),
      content: Value(content),
    );
  }

  factory ServerCatalogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ServerCatalogRow(
      serverId: serializer.fromJson<String>(json['serverId']),
      content: serializer.fromJson<Map<String, Object?>>(json['content']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'serverId': serializer.toJson<String>(serverId),
      'content': serializer.toJson<Map<String, Object?>>(content),
    };
  }

  ServerCatalogRow copyWith({
    String? serverId,
    Map<String, Object?>? content,
  }) => ServerCatalogRow(
    serverId: serverId ?? this.serverId,
    content: content ?? this.content,
  );
  ServerCatalogRow copyWithCompanion(ServerCatalogsCompanion data) {
    return ServerCatalogRow(
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      content: data.content.present ? data.content.value : this.content,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ServerCatalogRow(')
          ..write('serverId: $serverId, ')
          ..write('content: $content')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(serverId, content);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ServerCatalogRow &&
          other.serverId == this.serverId &&
          other.content == this.content);
}

class ServerCatalogsCompanion extends UpdateCompanion<ServerCatalogRow> {
  final Value<String> serverId;
  final Value<Map<String, Object?>> content;
  final Value<int> rowid;
  const ServerCatalogsCompanion({
    this.serverId = const Value.absent(),
    this.content = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ServerCatalogsCompanion.insert({
    required String serverId,
    required Map<String, Object?> content,
    this.rowid = const Value.absent(),
  }) : serverId = Value(serverId),
       content = Value(content);
  static Insertable<ServerCatalogRow> custom({
    Expression<String>? serverId,
    Expression<String>? content,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (serverId != null) 'server_id': serverId,
      if (content != null) 'content': content,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ServerCatalogsCompanion copyWith({
    Value<String>? serverId,
    Value<Map<String, Object?>>? content,
    Value<int>? rowid,
  }) {
    return ServerCatalogsCompanion(
      serverId: serverId ?? this.serverId,
      content: content ?? this.content,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(
        $ServerCatalogsTable.$convertercontent.toSql(content.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ServerCatalogsCompanion(')
          ..write('serverId: $serverId, ')
          ..write('content: $content, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AiProvidersTable extends AiProviders
    with TableInfo<$AiProvidersTable, AiProviderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiProvidersTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<AiProviderType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AiProviderType>($AiProvidersTable.$convertertype);
  static const VerificationMeta _defaultModelMeta = const VerificationMeta(
    'defaultModel',
  );
  @override
  late final GeneratedColumn<String> defaultModel = GeneratedColumn<String>(
    'default_model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastTestedAt =
      GeneratedColumn<int>(
        'last_tested_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($AiProvidersTable.$converterlastTestedAtn);
  @override
  List<GeneratedColumn> get $columns => [type, defaultModel, lastTestedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiProviderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('default_model')) {
      context.handle(
        _defaultModelMeta,
        defaultModel.isAcceptableOrUnknown(
          data['default_model']!,
          _defaultModelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultModelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {type};
  @override
  AiProviderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiProviderRow(
      type: $AiProvidersTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      defaultModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_model'],
      )!,
      lastTestedAt: $AiProvidersTable.$converterlastTestedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_tested_at'],
        ),
      ),
    );
  }

  @override
  $AiProvidersTable createAlias(String alias) {
    return $AiProvidersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AiProviderType, String, String> $convertertype =
      const EnumNameConverter<AiProviderType>(AiProviderType.values);
  static TypeConverter<DateTime, int> $converterlastTestedAt =
      const TimeConverter();
  static TypeConverter<DateTime?, int?> $converterlastTestedAtn =
      NullAwareTypeConverter.wrap($converterlastTestedAt);
}

class AiProviderRow extends DataClass implements Insertable<AiProviderRow> {
  final AiProviderType type;
  final String defaultModel;
  final DateTime? lastTestedAt;
  const AiProviderRow({
    required this.type,
    required this.defaultModel,
    this.lastTestedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['type'] = Variable<String>(
        $AiProvidersTable.$convertertype.toSql(type),
      );
    }
    map['default_model'] = Variable<String>(defaultModel);
    if (!nullToAbsent || lastTestedAt != null) {
      map['last_tested_at'] = Variable<int>(
        $AiProvidersTable.$converterlastTestedAtn.toSql(lastTestedAt),
      );
    }
    return map;
  }

  AiProvidersCompanion toCompanion(bool nullToAbsent) {
    return AiProvidersCompanion(
      type: Value(type),
      defaultModel: Value(defaultModel),
      lastTestedAt: lastTestedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastTestedAt),
    );
  }

  factory AiProviderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiProviderRow(
      type: $AiProvidersTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      defaultModel: serializer.fromJson<String>(json['defaultModel']),
      lastTestedAt: serializer.fromJson<DateTime?>(json['lastTestedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'type': serializer.toJson<String>(
        $AiProvidersTable.$convertertype.toJson(type),
      ),
      'defaultModel': serializer.toJson<String>(defaultModel),
      'lastTestedAt': serializer.toJson<DateTime?>(lastTestedAt),
    };
  }

  AiProviderRow copyWith({
    AiProviderType? type,
    String? defaultModel,
    Value<DateTime?> lastTestedAt = const Value.absent(),
  }) => AiProviderRow(
    type: type ?? this.type,
    defaultModel: defaultModel ?? this.defaultModel,
    lastTestedAt: lastTestedAt.present ? lastTestedAt.value : this.lastTestedAt,
  );
  AiProviderRow copyWithCompanion(AiProvidersCompanion data) {
    return AiProviderRow(
      type: data.type.present ? data.type.value : this.type,
      defaultModel: data.defaultModel.present
          ? data.defaultModel.value
          : this.defaultModel,
      lastTestedAt: data.lastTestedAt.present
          ? data.lastTestedAt.value
          : this.lastTestedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiProviderRow(')
          ..write('type: $type, ')
          ..write('defaultModel: $defaultModel, ')
          ..write('lastTestedAt: $lastTestedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(type, defaultModel, lastTestedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiProviderRow &&
          other.type == this.type &&
          other.defaultModel == this.defaultModel &&
          other.lastTestedAt == this.lastTestedAt);
}

class AiProvidersCompanion extends UpdateCompanion<AiProviderRow> {
  final Value<AiProviderType> type;
  final Value<String> defaultModel;
  final Value<DateTime?> lastTestedAt;
  final Value<int> rowid;
  const AiProvidersCompanion({
    this.type = const Value.absent(),
    this.defaultModel = const Value.absent(),
    this.lastTestedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AiProvidersCompanion.insert({
    required AiProviderType type,
    required String defaultModel,
    this.lastTestedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       defaultModel = Value(defaultModel);
  static Insertable<AiProviderRow> custom({
    Expression<String>? type,
    Expression<String>? defaultModel,
    Expression<int>? lastTestedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (type != null) 'type': type,
      if (defaultModel != null) 'default_model': defaultModel,
      if (lastTestedAt != null) 'last_tested_at': lastTestedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AiProvidersCompanion copyWith({
    Value<AiProviderType>? type,
    Value<String>? defaultModel,
    Value<DateTime?>? lastTestedAt,
    Value<int>? rowid,
  }) {
    return AiProvidersCompanion(
      type: type ?? this.type,
      defaultModel: defaultModel ?? this.defaultModel,
      lastTestedAt: lastTestedAt ?? this.lastTestedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (type.present) {
      map['type'] = Variable<String>(
        $AiProvidersTable.$convertertype.toSql(type.value),
      );
    }
    if (defaultModel.present) {
      map['default_model'] = Variable<String>(defaultModel.value);
    }
    if (lastTestedAt.present) {
      map['last_tested_at'] = Variable<int>(
        $AiProvidersTable.$converterlastTestedAtn.toSql(lastTestedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AiProvidersCompanion(')
          ..write('type: $type, ')
          ..write('defaultModel: $defaultModel, ')
          ..write('lastTestedAt: $lastTestedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelCatalogsTable extends ModelCatalogs
    with TableInfo<$ModelCatalogsTable, ModelCatalogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelCatalogsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<AiProviderType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES ai_providers (type) ON DELETE CASCADE',
        ),
      ).withConverter<AiProviderType>($ModelCatalogsTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Map<String, Object?>>($ModelCatalogsTable.$convertercontent);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fetchedAt =
      GeneratedColumn<int>(
        'fetched_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ModelCatalogsTable.$converterfetchedAt);
  @override
  List<GeneratedColumn> get $columns => [type, content, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'model_catalogs';
  @override
  Set<GeneratedColumn> get $primaryKey => {type};
  @override
  ModelCatalogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelCatalogRow(
      type: $ModelCatalogsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      content: $ModelCatalogsTable.$convertercontent.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}content'],
        )!,
      ),
      fetchedAt: $ModelCatalogsTable.$converterfetchedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fetched_at'],
        )!,
      ),
    );
  }

  @override
  $ModelCatalogsTable createAlias(String alias) {
    return $ModelCatalogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AiProviderType, String, String> $convertertype =
      const EnumNameConverter<AiProviderType>(AiProviderType.values);
  static TypeConverter<Map<String, Object?>, String> $convertercontent =
      const JsonObjectConverter();
  static TypeConverter<DateTime, int> $converterfetchedAt =
      const TimeConverter();
}

class ModelCatalogRow extends DataClass implements Insertable<ModelCatalogRow> {
  final AiProviderType type;
  final Map<String, Object?> content;
  final DateTime fetchedAt;
  const ModelCatalogRow({
    required this.type,
    required this.content,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['type'] = Variable<String>(
        $ModelCatalogsTable.$convertertype.toSql(type),
      );
    }
    {
      map['content'] = Variable<String>(
        $ModelCatalogsTable.$convertercontent.toSql(content),
      );
    }
    {
      map['fetched_at'] = Variable<int>(
        $ModelCatalogsTable.$converterfetchedAt.toSql(fetchedAt),
      );
    }
    return map;
  }

  ModelCatalogsCompanion toCompanion(bool nullToAbsent) {
    return ModelCatalogsCompanion(
      type: Value(type),
      content: Value(content),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory ModelCatalogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelCatalogRow(
      type: $ModelCatalogsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      content: serializer.fromJson<Map<String, Object?>>(json['content']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'type': serializer.toJson<String>(
        $ModelCatalogsTable.$convertertype.toJson(type),
      ),
      'content': serializer.toJson<Map<String, Object?>>(content),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  ModelCatalogRow copyWith({
    AiProviderType? type,
    Map<String, Object?>? content,
    DateTime? fetchedAt,
  }) => ModelCatalogRow(
    type: type ?? this.type,
    content: content ?? this.content,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  ModelCatalogRow copyWithCompanion(ModelCatalogsCompanion data) {
    return ModelCatalogRow(
      type: data.type.present ? data.type.value : this.type,
      content: data.content.present ? data.content.value : this.content,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelCatalogRow(')
          ..write('type: $type, ')
          ..write('content: $content, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(type, content, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelCatalogRow &&
          other.type == this.type &&
          other.content == this.content &&
          other.fetchedAt == this.fetchedAt);
}

class ModelCatalogsCompanion extends UpdateCompanion<ModelCatalogRow> {
  final Value<AiProviderType> type;
  final Value<Map<String, Object?>> content;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const ModelCatalogsCompanion({
    this.type = const Value.absent(),
    this.content = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelCatalogsCompanion.insert({
    required AiProviderType type,
    required Map<String, Object?> content,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       content = Value(content),
       fetchedAt = Value(fetchedAt);
  static Insertable<ModelCatalogRow> custom({
    Expression<String>? type,
    Expression<String>? content,
    Expression<int>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (type != null) 'type': type,
      if (content != null) 'content': content,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelCatalogsCompanion copyWith({
    Value<AiProviderType>? type,
    Value<Map<String, Object?>>? content,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return ModelCatalogsCompanion(
      type: type ?? this.type,
      content: content ?? this.content,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (type.present) {
      map['type'] = Variable<String>(
        $ModelCatalogsTable.$convertertype.toSql(type.value),
      );
    }
    if (content.present) {
      map['content'] = Variable<String>(
        $ModelCatalogsTable.$convertercontent.toSql(content.value),
      );
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(
        $ModelCatalogsTable.$converterfetchedAt.toSql(fetchedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelCatalogsCompanion(')
          ..write('type: $type, ')
          ..write('content: $content, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, ConversationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _searchTitleMeta = const VerificationMeta(
    'searchTitle',
  );
  @override
  late final GeneratedColumn<String> searchTitle = GeneratedColumn<String>(
    'search_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AiProviderType?, String>
  provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<AiProviderType?>($ConversationsTable.$converterprovidern);
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
  );
  static const VerificationMeta _draftMeta = const VerificationMeta('draft');
  @override
  late final GeneratedColumn<String> draft = GeneratedColumn<String>(
    'draft',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ConversationsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ConversationsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    searchTitle,
    provider,
    model,
    pinned,
    draft,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversationRow> instance, {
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
    if (data.containsKey('search_title')) {
      context.handle(
        _searchTitleMeta,
        searchTitle.isAcceptableOrUnknown(
          data['search_title']!,
          _searchTitleMeta,
        ),
      );
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    } else if (isInserting) {
      context.missing(_pinnedMeta);
    }
    if (data.containsKey('draft')) {
      context.handle(
        _draftMeta,
        draft.isAcceptableOrUnknown(data['draft']!, _draftMeta),
      );
    } else if (isInserting) {
      context.missing(_draftMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      searchTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_title'],
      )!,
      provider: $ConversationsTable.$converterprovidern.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}provider'],
        ),
      ),
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      ),
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      draft: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draft'],
      )!,
      createdAt: $ConversationsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ConversationsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AiProviderType, String, String> $converterprovider =
      const EnumNameConverter<AiProviderType>(AiProviderType.values);
  static JsonTypeConverter2<AiProviderType?, String?, String?>
  $converterprovidern = JsonTypeConverter2.asNullable($converterprovider);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const TimeConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const TimeConverter();
}

class ConversationRow extends DataClass implements Insertable<ConversationRow> {
  final String id;
  final String title;

  /// Titre et texte pour la recherche, voir `foldText`.
  final String searchTitle;
  final AiProviderType? provider;
  final String? model;
  final bool pinned;
  final String draft;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ConversationRow({
    required this.id,
    required this.title,
    required this.searchTitle,
    this.provider,
    this.model,
    required this.pinned,
    required this.draft,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['search_title'] = Variable<String>(searchTitle);
    if (!nullToAbsent || provider != null) {
      map['provider'] = Variable<String>(
        $ConversationsTable.$converterprovidern.toSql(provider),
      );
    }
    if (!nullToAbsent || model != null) {
      map['model'] = Variable<String>(model);
    }
    map['pinned'] = Variable<bool>(pinned);
    map['draft'] = Variable<String>(draft);
    {
      map['created_at'] = Variable<int>(
        $ConversationsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ConversationsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      id: Value(id),
      title: Value(title),
      searchTitle: Value(searchTitle),
      provider: provider == null && nullToAbsent
          ? const Value.absent()
          : Value(provider),
      model: model == null && nullToAbsent
          ? const Value.absent()
          : Value(model),
      pinned: Value(pinned),
      draft: Value(draft),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ConversationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      searchTitle: serializer.fromJson<String>(json['searchTitle']),
      provider: $ConversationsTable.$converterprovidern.fromJson(
        serializer.fromJson<String?>(json['provider']),
      ),
      model: serializer.fromJson<String?>(json['model']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      draft: serializer.fromJson<String>(json['draft']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'searchTitle': serializer.toJson<String>(searchTitle),
      'provider': serializer.toJson<String?>(
        $ConversationsTable.$converterprovidern.toJson(provider),
      ),
      'model': serializer.toJson<String?>(model),
      'pinned': serializer.toJson<bool>(pinned),
      'draft': serializer.toJson<String>(draft),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ConversationRow copyWith({
    String? id,
    String? title,
    String? searchTitle,
    Value<AiProviderType?> provider = const Value.absent(),
    Value<String?> model = const Value.absent(),
    bool? pinned,
    String? draft,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ConversationRow(
    id: id ?? this.id,
    title: title ?? this.title,
    searchTitle: searchTitle ?? this.searchTitle,
    provider: provider.present ? provider.value : this.provider,
    model: model.present ? model.value : this.model,
    pinned: pinned ?? this.pinned,
    draft: draft ?? this.draft,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ConversationRow copyWithCompanion(ConversationsCompanion data) {
    return ConversationRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      searchTitle: data.searchTitle.present
          ? data.searchTitle.value
          : this.searchTitle,
      provider: data.provider.present ? data.provider.value : this.provider,
      model: data.model.present ? data.model.value : this.model,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      draft: data.draft.present ? data.draft.value : this.draft,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('searchTitle: $searchTitle, ')
          ..write('provider: $provider, ')
          ..write('model: $model, ')
          ..write('pinned: $pinned, ')
          ..write('draft: $draft, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    searchTitle,
    provider,
    model,
    pinned,
    draft,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.searchTitle == this.searchTitle &&
          other.provider == this.provider &&
          other.model == this.model &&
          other.pinned == this.pinned &&
          other.draft == this.draft &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ConversationsCompanion extends UpdateCompanion<ConversationRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> searchTitle;
  final Value<AiProviderType?> provider;
  final Value<String?> model;
  final Value<bool> pinned;
  final Value<String> draft;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConversationsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.searchTitle = const Value.absent(),
    this.provider = const Value.absent(),
    this.model = const Value.absent(),
    this.pinned = const Value.absent(),
    this.draft = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationsCompanion.insert({
    required String id,
    required String title,
    this.searchTitle = const Value.absent(),
    this.provider = const Value.absent(),
    this.model = const Value.absent(),
    required bool pinned,
    required String draft,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       pinned = Value(pinned),
       draft = Value(draft),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ConversationRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? searchTitle,
    Expression<String>? provider,
    Expression<String>? model,
    Expression<bool>? pinned,
    Expression<String>? draft,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (searchTitle != null) 'search_title': searchTitle,
      if (provider != null) 'provider': provider,
      if (model != null) 'model': model,
      if (pinned != null) 'pinned': pinned,
      if (draft != null) 'draft': draft,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? searchTitle,
    Value<AiProviderType?>? provider,
    Value<String?>? model,
    Value<bool>? pinned,
    Value<String>? draft,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ConversationsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      searchTitle: searchTitle ?? this.searchTitle,
      provider: provider ?? this.provider,
      model: model ?? this.model,
      pinned: pinned ?? this.pinned,
      draft: draft ?? this.draft,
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
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (searchTitle.present) {
      map['search_title'] = Variable<String>(searchTitle.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(
        $ConversationsTable.$converterprovidern.toSql(provider.value),
      );
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (draft.present) {
      map['draft'] = Variable<String>(draft.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ConversationsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ConversationsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('searchTitle: $searchTitle, ')
          ..write('provider: $provider, ')
          ..write('model: $model, ')
          ..write('pinned: $pinned, ')
          ..write('draft: $draft, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversationServersTable extends ConversationServers
    with TableInfo<$ConversationServersTable, ConversationServerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationServersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conversations (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [conversationId, serverId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversation_servers';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversationServerRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {conversationId, serverId};
  @override
  ConversationServerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversationServerRow(
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
    );
  }

  @override
  $ConversationServersTable createAlias(String alias) {
    return $ConversationServersTable(attachedDatabase, alias);
  }
}

class ConversationServerRow extends DataClass
    implements Insertable<ConversationServerRow> {
  final String conversationId;
  final String serverId;
  const ConversationServerRow({
    required this.conversationId,
    required this.serverId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['conversation_id'] = Variable<String>(conversationId);
    map['server_id'] = Variable<String>(serverId);
    return map;
  }

  ConversationServersCompanion toCompanion(bool nullToAbsent) {
    return ConversationServersCompanion(
      conversationId: Value(conversationId),
      serverId: Value(serverId),
    );
  }

  factory ConversationServerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversationServerRow(
      conversationId: serializer.fromJson<String>(json['conversationId']),
      serverId: serializer.fromJson<String>(json['serverId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'conversationId': serializer.toJson<String>(conversationId),
      'serverId': serializer.toJson<String>(serverId),
    };
  }

  ConversationServerRow copyWith({String? conversationId, String? serverId}) =>
      ConversationServerRow(
        conversationId: conversationId ?? this.conversationId,
        serverId: serverId ?? this.serverId,
      );
  ConversationServerRow copyWithCompanion(ConversationServersCompanion data) {
    return ConversationServerRow(
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversationServerRow(')
          ..write('conversationId: $conversationId, ')
          ..write('serverId: $serverId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(conversationId, serverId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversationServerRow &&
          other.conversationId == this.conversationId &&
          other.serverId == this.serverId);
}

class ConversationServersCompanion
    extends UpdateCompanion<ConversationServerRow> {
  final Value<String> conversationId;
  final Value<String> serverId;
  final Value<int> rowid;
  const ConversationServersCompanion({
    this.conversationId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationServersCompanion.insert({
    required String conversationId,
    required String serverId,
    this.rowid = const Value.absent(),
  }) : conversationId = Value(conversationId),
       serverId = Value(serverId);
  static Insertable<ConversationServerRow> custom({
    Expression<String>? conversationId,
    Expression<String>? serverId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (conversationId != null) 'conversation_id': conversationId,
      if (serverId != null) 'server_id': serverId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationServersCompanion copyWith({
    Value<String>? conversationId,
    Value<String>? serverId,
    Value<int>? rowid,
  }) {
    return ConversationServersCompanion(
      conversationId: conversationId ?? this.conversationId,
      serverId: serverId ?? this.serverId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationServersCompanion(')
          ..write('conversationId: $conversationId, ')
          ..write('serverId: $serverId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages
    with TableInfo<$MessagesTable, MessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES conversations (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<MessageRole, String> role =
      GeneratedColumn<String>(
        'role',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MessageRole>($MessagesTable.$converterrole);
  @override
  late final GeneratedColumnWithTypeConverter<MessageStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MessageStatus>($MessagesTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Map<String, Object?>>($MessagesTable.$convertercontent);
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _pendingMeta = const VerificationMeta(
    'pending',
  );
  @override
  late final GeneratedColumn<bool> pending = GeneratedColumn<bool>(
    'pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MessagesTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    conversationId,
    role,
    status,
    content,
    searchText,
    pending,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    }
    if (data.containsKey('pending')) {
      context.handle(
        _pendingMeta,
        pending.isAcceptableOrUnknown(data['pending']!, _pendingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      role: $MessagesTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}role'],
        )!,
      ),
      status: $MessagesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      content: $MessagesTable.$convertercontent.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}content'],
        )!,
      ),
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      pending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pending'],
      )!,
      createdAt: $MessagesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MessageRole, String, String> $converterrole =
      const EnumNameConverter<MessageRole>(MessageRole.values);
  static JsonTypeConverter2<MessageStatus, String, String> $converterstatus =
      const EnumNameConverter<MessageStatus>(MessageStatus.values);
  static TypeConverter<Map<String, Object?>, String> $convertercontent =
      const JsonObjectConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const TimeConverter();
}

class MessageRow extends DataClass implements Insertable<MessageRow> {
  final String id;
  final String conversationId;
  final MessageRole role;
  final MessageStatus status;

  /// Texte, appels d'outils et résultats, dans un JSON versionné.
  final Map<String, Object?> content;
  final String searchText;

  /// Coupé si l'app s'arrête, voir `Message.isPending`.
  final bool pending;
  final DateTime createdAt;
  const MessageRow({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.status,
    required this.content,
    required this.searchText,
    required this.pending,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['conversation_id'] = Variable<String>(conversationId);
    {
      map['role'] = Variable<String>($MessagesTable.$converterrole.toSql(role));
    }
    {
      map['status'] = Variable<String>(
        $MessagesTable.$converterstatus.toSql(status),
      );
    }
    {
      map['content'] = Variable<String>(
        $MessagesTable.$convertercontent.toSql(content),
      );
    }
    map['search_text'] = Variable<String>(searchText);
    map['pending'] = Variable<bool>(pending);
    {
      map['created_at'] = Variable<int>(
        $MessagesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      id: Value(id),
      conversationId: Value(conversationId),
      role: Value(role),
      status: Value(status),
      content: Value(content),
      searchText: Value(searchText),
      pending: Value(pending),
      createdAt: Value(createdAt),
    );
  }

  factory MessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageRow(
      id: serializer.fromJson<String>(json['id']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      role: $MessagesTable.$converterrole.fromJson(
        serializer.fromJson<String>(json['role']),
      ),
      status: $MessagesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      content: serializer.fromJson<Map<String, Object?>>(json['content']),
      searchText: serializer.fromJson<String>(json['searchText']),
      pending: serializer.fromJson<bool>(json['pending']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'conversationId': serializer.toJson<String>(conversationId),
      'role': serializer.toJson<String>(
        $MessagesTable.$converterrole.toJson(role),
      ),
      'status': serializer.toJson<String>(
        $MessagesTable.$converterstatus.toJson(status),
      ),
      'content': serializer.toJson<Map<String, Object?>>(content),
      'searchText': serializer.toJson<String>(searchText),
      'pending': serializer.toJson<bool>(pending),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MessageRow copyWith({
    String? id,
    String? conversationId,
    MessageRole? role,
    MessageStatus? status,
    Map<String, Object?>? content,
    String? searchText,
    bool? pending,
    DateTime? createdAt,
  }) => MessageRow(
    id: id ?? this.id,
    conversationId: conversationId ?? this.conversationId,
    role: role ?? this.role,
    status: status ?? this.status,
    content: content ?? this.content,
    searchText: searchText ?? this.searchText,
    pending: pending ?? this.pending,
    createdAt: createdAt ?? this.createdAt,
  );
  MessageRow copyWithCompanion(MessagesCompanion data) {
    return MessageRow(
      id: data.id.present ? data.id.value : this.id,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      role: data.role.present ? data.role.value : this.role,
      status: data.status.present ? data.status.value : this.status,
      content: data.content.present ? data.content.value : this.content,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      pending: data.pending.present ? data.pending.value : this.pending,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageRow(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('content: $content, ')
          ..write('searchText: $searchText, ')
          ..write('pending: $pending, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    conversationId,
    role,
    status,
    content,
    searchText,
    pending,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageRow &&
          other.id == this.id &&
          other.conversationId == this.conversationId &&
          other.role == this.role &&
          other.status == this.status &&
          other.content == this.content &&
          other.searchText == this.searchText &&
          other.pending == this.pending &&
          other.createdAt == this.createdAt);
}

class MessagesCompanion extends UpdateCompanion<MessageRow> {
  final Value<String> id;
  final Value<String> conversationId;
  final Value<MessageRole> role;
  final Value<MessageStatus> status;
  final Value<Map<String, Object?>> content;
  final Value<String> searchText;
  final Value<bool> pending;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MessagesCompanion({
    this.id = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.role = const Value.absent(),
    this.status = const Value.absent(),
    this.content = const Value.absent(),
    this.searchText = const Value.absent(),
    this.pending = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String id,
    required String conversationId,
    required MessageRole role,
    required MessageStatus status,
    required Map<String, Object?> content,
    this.searchText = const Value.absent(),
    this.pending = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       conversationId = Value(conversationId),
       role = Value(role),
       status = Value(status),
       content = Value(content),
       createdAt = Value(createdAt);
  static Insertable<MessageRow> custom({
    Expression<String>? id,
    Expression<String>? conversationId,
    Expression<String>? role,
    Expression<String>? status,
    Expression<String>? content,
    Expression<String>? searchText,
    Expression<bool>? pending,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (conversationId != null) 'conversation_id': conversationId,
      if (role != null) 'role': role,
      if (status != null) 'status': status,
      if (content != null) 'content': content,
      if (searchText != null) 'search_text': searchText,
      if (pending != null) 'pending': pending,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? id,
    Value<String>? conversationId,
    Value<MessageRole>? role,
    Value<MessageStatus>? status,
    Value<Map<String, Object?>>? content,
    Value<String>? searchText,
    Value<bool>? pending,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      role: role ?? this.role,
      status: status ?? this.status,
      content: content ?? this.content,
      searchText: searchText ?? this.searchText,
      pending: pending ?? this.pending,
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
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(
        $MessagesTable.$converterrole.toSql(role.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $MessagesTable.$converterstatus.toSql(status.value),
      );
    }
    if (content.present) {
      map['content'] = Variable<String>(
        $MessagesTable.$convertercontent.toSql(content.value),
      );
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (pending.present) {
      map['pending'] = Variable<bool>(pending.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $MessagesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('id: $id, ')
          ..write('conversationId: $conversationId, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('content: $content, ')
          ..write('searchText: $searchText, ')
          ..write('pending: $pending, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ToolRulesTable extends ToolRules
    with TableInfo<$ToolRulesTable, ToolRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ToolRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES servers (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _toolNameMeta = const VerificationMeta(
    'toolName',
  );
  @override
  late final GeneratedColumn<String> toolName = GeneratedColumn<String>(
    'tool_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ToolDecision, String> decision =
      GeneratedColumn<String>(
        'decision',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ToolDecision>($ToolRulesTable.$converterdecision);
  static const VerificationMeta _toolFingerprintMeta = const VerificationMeta(
    'toolFingerprint',
  );
  @override
  late final GeneratedColumn<String> toolFingerprint = GeneratedColumn<String>(
    'tool_fingerprint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _invalidatedMeta = const VerificationMeta(
    'invalidated',
  );
  @override
  late final GeneratedColumn<bool> invalidated = GeneratedColumn<bool>(
    'invalidated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("invalidated" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ToolRulesTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    serverId,
    toolName,
    decision,
    toolFingerprint,
    invalidated,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tool_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ToolRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    if (data.containsKey('tool_name')) {
      context.handle(
        _toolNameMeta,
        toolName.isAcceptableOrUnknown(data['tool_name']!, _toolNameMeta),
      );
    } else if (isInserting) {
      context.missing(_toolNameMeta);
    }
    if (data.containsKey('tool_fingerprint')) {
      context.handle(
        _toolFingerprintMeta,
        toolFingerprint.isAcceptableOrUnknown(
          data['tool_fingerprint']!,
          _toolFingerprintMeta,
        ),
      );
    }
    if (data.containsKey('invalidated')) {
      context.handle(
        _invalidatedMeta,
        invalidated.isAcceptableOrUnknown(
          data['invalidated']!,
          _invalidatedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_invalidatedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {serverId, toolName};
  @override
  ToolRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ToolRuleRow(
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
      toolName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool_name'],
      )!,
      decision: $ToolRulesTable.$converterdecision.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}decision'],
        )!,
      ),
      toolFingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool_fingerprint'],
      ),
      invalidated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}invalidated'],
      )!,
      createdAt: $ToolRulesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $ToolRulesTable createAlias(String alias) {
    return $ToolRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ToolDecision, String, String> $converterdecision =
      const EnumNameConverter<ToolDecision>(ToolDecision.values);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const TimeConverter();
}

class ToolRuleRow extends DataClass implements Insertable<ToolRuleRow> {
  final String serverId;
  final String toolName;
  final ToolDecision decision;
  final String? toolFingerprint;
  final bool invalidated;
  final DateTime createdAt;
  const ToolRuleRow({
    required this.serverId,
    required this.toolName,
    required this.decision,
    this.toolFingerprint,
    required this.invalidated,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server_id'] = Variable<String>(serverId);
    map['tool_name'] = Variable<String>(toolName);
    {
      map['decision'] = Variable<String>(
        $ToolRulesTable.$converterdecision.toSql(decision),
      );
    }
    if (!nullToAbsent || toolFingerprint != null) {
      map['tool_fingerprint'] = Variable<String>(toolFingerprint);
    }
    map['invalidated'] = Variable<bool>(invalidated);
    {
      map['created_at'] = Variable<int>(
        $ToolRulesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  ToolRulesCompanion toCompanion(bool nullToAbsent) {
    return ToolRulesCompanion(
      serverId: Value(serverId),
      toolName: Value(toolName),
      decision: Value(decision),
      toolFingerprint: toolFingerprint == null && nullToAbsent
          ? const Value.absent()
          : Value(toolFingerprint),
      invalidated: Value(invalidated),
      createdAt: Value(createdAt),
    );
  }

  factory ToolRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ToolRuleRow(
      serverId: serializer.fromJson<String>(json['serverId']),
      toolName: serializer.fromJson<String>(json['toolName']),
      decision: $ToolRulesTable.$converterdecision.fromJson(
        serializer.fromJson<String>(json['decision']),
      ),
      toolFingerprint: serializer.fromJson<String?>(json['toolFingerprint']),
      invalidated: serializer.fromJson<bool>(json['invalidated']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'serverId': serializer.toJson<String>(serverId),
      'toolName': serializer.toJson<String>(toolName),
      'decision': serializer.toJson<String>(
        $ToolRulesTable.$converterdecision.toJson(decision),
      ),
      'toolFingerprint': serializer.toJson<String?>(toolFingerprint),
      'invalidated': serializer.toJson<bool>(invalidated),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ToolRuleRow copyWith({
    String? serverId,
    String? toolName,
    ToolDecision? decision,
    Value<String?> toolFingerprint = const Value.absent(),
    bool? invalidated,
    DateTime? createdAt,
  }) => ToolRuleRow(
    serverId: serverId ?? this.serverId,
    toolName: toolName ?? this.toolName,
    decision: decision ?? this.decision,
    toolFingerprint: toolFingerprint.present
        ? toolFingerprint.value
        : this.toolFingerprint,
    invalidated: invalidated ?? this.invalidated,
    createdAt: createdAt ?? this.createdAt,
  );
  ToolRuleRow copyWithCompanion(ToolRulesCompanion data) {
    return ToolRuleRow(
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      toolName: data.toolName.present ? data.toolName.value : this.toolName,
      decision: data.decision.present ? data.decision.value : this.decision,
      toolFingerprint: data.toolFingerprint.present
          ? data.toolFingerprint.value
          : this.toolFingerprint,
      invalidated: data.invalidated.present
          ? data.invalidated.value
          : this.invalidated,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ToolRuleRow(')
          ..write('serverId: $serverId, ')
          ..write('toolName: $toolName, ')
          ..write('decision: $decision, ')
          ..write('toolFingerprint: $toolFingerprint, ')
          ..write('invalidated: $invalidated, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    serverId,
    toolName,
    decision,
    toolFingerprint,
    invalidated,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ToolRuleRow &&
          other.serverId == this.serverId &&
          other.toolName == this.toolName &&
          other.decision == this.decision &&
          other.toolFingerprint == this.toolFingerprint &&
          other.invalidated == this.invalidated &&
          other.createdAt == this.createdAt);
}

class ToolRulesCompanion extends UpdateCompanion<ToolRuleRow> {
  final Value<String> serverId;
  final Value<String> toolName;
  final Value<ToolDecision> decision;
  final Value<String?> toolFingerprint;
  final Value<bool> invalidated;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ToolRulesCompanion({
    this.serverId = const Value.absent(),
    this.toolName = const Value.absent(),
    this.decision = const Value.absent(),
    this.toolFingerprint = const Value.absent(),
    this.invalidated = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ToolRulesCompanion.insert({
    required String serverId,
    required String toolName,
    required ToolDecision decision,
    this.toolFingerprint = const Value.absent(),
    required bool invalidated,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : serverId = Value(serverId),
       toolName = Value(toolName),
       decision = Value(decision),
       invalidated = Value(invalidated),
       createdAt = Value(createdAt);
  static Insertable<ToolRuleRow> custom({
    Expression<String>? serverId,
    Expression<String>? toolName,
    Expression<String>? decision,
    Expression<String>? toolFingerprint,
    Expression<bool>? invalidated,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (serverId != null) 'server_id': serverId,
      if (toolName != null) 'tool_name': toolName,
      if (decision != null) 'decision': decision,
      if (toolFingerprint != null) 'tool_fingerprint': toolFingerprint,
      if (invalidated != null) 'invalidated': invalidated,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ToolRulesCompanion copyWith({
    Value<String>? serverId,
    Value<String>? toolName,
    Value<ToolDecision>? decision,
    Value<String?>? toolFingerprint,
    Value<bool>? invalidated,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ToolRulesCompanion(
      serverId: serverId ?? this.serverId,
      toolName: toolName ?? this.toolName,
      decision: decision ?? this.decision,
      toolFingerprint: toolFingerprint ?? this.toolFingerprint,
      invalidated: invalidated ?? this.invalidated,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (toolName.present) {
      map['tool_name'] = Variable<String>(toolName.value);
    }
    if (decision.present) {
      map['decision'] = Variable<String>(
        $ToolRulesTable.$converterdecision.toSql(decision.value),
      );
    }
    if (toolFingerprint.present) {
      map['tool_fingerprint'] = Variable<String>(toolFingerprint.value);
    }
    if (invalidated.present) {
      map['invalidated'] = Variable<bool>(invalidated.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ToolRulesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ToolRulesCompanion(')
          ..write('serverId: $serverId, ')
          ..write('toolName: $toolName, ')
          ..write('decision: $decision, ')
          ..write('toolFingerprint: $toolFingerprint, ')
          ..write('invalidated: $invalidated, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActionLogTable extends ActionLog
    with TableInfo<$ActionLogTable, ActionLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverNameMeta = const VerificationMeta(
    'serverName',
  );
  @override
  late final GeneratedColumn<String> serverName = GeneratedColumn<String>(
    'server_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toolNameMeta = const VerificationMeta(
    'toolName',
  );
  @override
  late final GeneratedColumn<String> toolName = GeneratedColumn<String>(
    'tool_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  arguments = GeneratedColumn<String>(
    'arguments',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Map<String, Object?>>($ActionLogTable.$converterarguments);
  @override
  late final GeneratedColumnWithTypeConverter<ActionOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ActionOrigin>($ActionLogTable.$converterorigin);
  @override
  late final GeneratedColumnWithTypeConverter<ToolCallState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ToolCallState>($ActionLogTable.$converterstate);
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ToolProblem?, String> problem =
      GeneratedColumn<String>(
        'problem',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ToolProblem?>($ActionLogTable.$converterproblemn);
  @override
  late final GeneratedColumnWithTypeConverter<ActionApproval?, String>
  approval = GeneratedColumn<String>(
    'approval',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<ActionApproval?>($ActionLogTable.$converterapprovaln);
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> startedAt =
      GeneratedColumn<int>(
        'started_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ActionLogTable.$converterstartedAt);
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    serverId,
    serverName,
    toolName,
    arguments,
    origin,
    state,
    result,
    problem,
    approval,
    conversationId,
    startedAt,
    durationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'action_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    } else if (isInserting) {
      context.missing(_serverIdMeta);
    }
    if (data.containsKey('server_name')) {
      context.handle(
        _serverNameMeta,
        serverName.isAcceptableOrUnknown(data['server_name']!, _serverNameMeta),
      );
    } else if (isInserting) {
      context.missing(_serverNameMeta);
    }
    if (data.containsKey('tool_name')) {
      context.handle(
        _toolNameMeta,
        toolName.isAcceptableOrUnknown(data['tool_name']!, _toolNameMeta),
      );
    } else if (isInserting) {
      context.missing(_toolNameMeta);
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActionLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      )!,
      serverName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_name'],
      )!,
      toolName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool_name'],
      )!,
      arguments: $ActionLogTable.$converterarguments.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}arguments'],
        )!,
      ),
      origin: $ActionLogTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
      state: $ActionLogTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      ),
      problem: $ActionLogTable.$converterproblemn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}problem'],
        ),
      ),
      approval: $ActionLogTable.$converterapprovaln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}approval'],
        ),
      ),
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      ),
      startedAt: $ActionLogTable.$converterstartedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}started_at'],
        )!,
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
    );
  }

  @override
  $ActionLogTable createAlias(String alias) {
    return $ActionLogTable(attachedDatabase, alias);
  }

  static TypeConverter<Map<String, Object?>, String> $converterarguments =
      const JsonObjectConverter();
  static JsonTypeConverter2<ActionOrigin, String, String> $converterorigin =
      const EnumNameConverter<ActionOrigin>(ActionOrigin.values);
  static JsonTypeConverter2<ToolCallState, String, String> $converterstate =
      const EnumNameConverter<ToolCallState>(ToolCallState.values);
  static JsonTypeConverter2<ToolProblem, String, String> $converterproblem =
      const EnumNameConverter<ToolProblem>(ToolProblem.values);
  static JsonTypeConverter2<ToolProblem?, String?, String?> $converterproblemn =
      JsonTypeConverter2.asNullable($converterproblem);
  static JsonTypeConverter2<ActionApproval, String, String> $converterapproval =
      const EnumNameConverter<ActionApproval>(ActionApproval.values);
  static JsonTypeConverter2<ActionApproval?, String?, String?>
  $converterapprovaln = JsonTypeConverter2.asNullable($converterapproval);
  static TypeConverter<DateTime, int> $converterstartedAt =
      const TimeConverter();
}

class ActionLogRow extends DataClass implements Insertable<ActionLogRow> {
  final String id;
  final String serverId;
  final String serverName;
  final String toolName;
  final Map<String, Object?> arguments;
  final ActionOrigin origin;
  final ToolCallState state;
  final String? result;
  final ToolProblem? problem;
  final ActionApproval? approval;

  /// Sans lien vers `conversations`, pour la même raison.
  final String? conversationId;
  final DateTime startedAt;
  final int? durationMs;
  const ActionLogRow({
    required this.id,
    required this.serverId,
    required this.serverName,
    required this.toolName,
    required this.arguments,
    required this.origin,
    required this.state,
    this.result,
    this.problem,
    this.approval,
    this.conversationId,
    required this.startedAt,
    this.durationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['server_id'] = Variable<String>(serverId);
    map['server_name'] = Variable<String>(serverName);
    map['tool_name'] = Variable<String>(toolName);
    {
      map['arguments'] = Variable<String>(
        $ActionLogTable.$converterarguments.toSql(arguments),
      );
    }
    {
      map['origin'] = Variable<String>(
        $ActionLogTable.$converterorigin.toSql(origin),
      );
    }
    {
      map['state'] = Variable<String>(
        $ActionLogTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || result != null) {
      map['result'] = Variable<String>(result);
    }
    if (!nullToAbsent || problem != null) {
      map['problem'] = Variable<String>(
        $ActionLogTable.$converterproblemn.toSql(problem),
      );
    }
    if (!nullToAbsent || approval != null) {
      map['approval'] = Variable<String>(
        $ActionLogTable.$converterapprovaln.toSql(approval),
      );
    }
    if (!nullToAbsent || conversationId != null) {
      map['conversation_id'] = Variable<String>(conversationId);
    }
    {
      map['started_at'] = Variable<int>(
        $ActionLogTable.$converterstartedAt.toSql(startedAt),
      );
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    return map;
  }

  ActionLogCompanion toCompanion(bool nullToAbsent) {
    return ActionLogCompanion(
      id: Value(id),
      serverId: Value(serverId),
      serverName: Value(serverName),
      toolName: Value(toolName),
      arguments: Value(arguments),
      origin: Value(origin),
      state: Value(state),
      result: result == null && nullToAbsent
          ? const Value.absent()
          : Value(result),
      problem: problem == null && nullToAbsent
          ? const Value.absent()
          : Value(problem),
      approval: approval == null && nullToAbsent
          ? const Value.absent()
          : Value(approval),
      conversationId: conversationId == null && nullToAbsent
          ? const Value.absent()
          : Value(conversationId),
      startedAt: Value(startedAt),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
    );
  }

  factory ActionLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionLogRow(
      id: serializer.fromJson<String>(json['id']),
      serverId: serializer.fromJson<String>(json['serverId']),
      serverName: serializer.fromJson<String>(json['serverName']),
      toolName: serializer.fromJson<String>(json['toolName']),
      arguments: serializer.fromJson<Map<String, Object?>>(json['arguments']),
      origin: $ActionLogTable.$converterorigin.fromJson(
        serializer.fromJson<String>(json['origin']),
      ),
      state: $ActionLogTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      result: serializer.fromJson<String?>(json['result']),
      problem: $ActionLogTable.$converterproblemn.fromJson(
        serializer.fromJson<String?>(json['problem']),
      ),
      approval: $ActionLogTable.$converterapprovaln.fromJson(
        serializer.fromJson<String?>(json['approval']),
      ),
      conversationId: serializer.fromJson<String?>(json['conversationId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'serverId': serializer.toJson<String>(serverId),
      'serverName': serializer.toJson<String>(serverName),
      'toolName': serializer.toJson<String>(toolName),
      'arguments': serializer.toJson<Map<String, Object?>>(arguments),
      'origin': serializer.toJson<String>(
        $ActionLogTable.$converterorigin.toJson(origin),
      ),
      'state': serializer.toJson<String>(
        $ActionLogTable.$converterstate.toJson(state),
      ),
      'result': serializer.toJson<String?>(result),
      'problem': serializer.toJson<String?>(
        $ActionLogTable.$converterproblemn.toJson(problem),
      ),
      'approval': serializer.toJson<String?>(
        $ActionLogTable.$converterapprovaln.toJson(approval),
      ),
      'conversationId': serializer.toJson<String?>(conversationId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'durationMs': serializer.toJson<int?>(durationMs),
    };
  }

  ActionLogRow copyWith({
    String? id,
    String? serverId,
    String? serverName,
    String? toolName,
    Map<String, Object?>? arguments,
    ActionOrigin? origin,
    ToolCallState? state,
    Value<String?> result = const Value.absent(),
    Value<ToolProblem?> problem = const Value.absent(),
    Value<ActionApproval?> approval = const Value.absent(),
    Value<String?> conversationId = const Value.absent(),
    DateTime? startedAt,
    Value<int?> durationMs = const Value.absent(),
  }) => ActionLogRow(
    id: id ?? this.id,
    serverId: serverId ?? this.serverId,
    serverName: serverName ?? this.serverName,
    toolName: toolName ?? this.toolName,
    arguments: arguments ?? this.arguments,
    origin: origin ?? this.origin,
    state: state ?? this.state,
    result: result.present ? result.value : this.result,
    problem: problem.present ? problem.value : this.problem,
    approval: approval.present ? approval.value : this.approval,
    conversationId: conversationId.present
        ? conversationId.value
        : this.conversationId,
    startedAt: startedAt ?? this.startedAt,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
  );
  ActionLogRow copyWithCompanion(ActionLogCompanion data) {
    return ActionLogRow(
      id: data.id.present ? data.id.value : this.id,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      serverName: data.serverName.present
          ? data.serverName.value
          : this.serverName,
      toolName: data.toolName.present ? data.toolName.value : this.toolName,
      arguments: data.arguments.present ? data.arguments.value : this.arguments,
      origin: data.origin.present ? data.origin.value : this.origin,
      state: data.state.present ? data.state.value : this.state,
      result: data.result.present ? data.result.value : this.result,
      problem: data.problem.present ? data.problem.value : this.problem,
      approval: data.approval.present ? data.approval.value : this.approval,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionLogRow(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('serverName: $serverName, ')
          ..write('toolName: $toolName, ')
          ..write('arguments: $arguments, ')
          ..write('origin: $origin, ')
          ..write('state: $state, ')
          ..write('result: $result, ')
          ..write('problem: $problem, ')
          ..write('approval: $approval, ')
          ..write('conversationId: $conversationId, ')
          ..write('startedAt: $startedAt, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    serverId,
    serverName,
    toolName,
    arguments,
    origin,
    state,
    result,
    problem,
    approval,
    conversationId,
    startedAt,
    durationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionLogRow &&
          other.id == this.id &&
          other.serverId == this.serverId &&
          other.serverName == this.serverName &&
          other.toolName == this.toolName &&
          other.arguments == this.arguments &&
          other.origin == this.origin &&
          other.state == this.state &&
          other.result == this.result &&
          other.problem == this.problem &&
          other.approval == this.approval &&
          other.conversationId == this.conversationId &&
          other.startedAt == this.startedAt &&
          other.durationMs == this.durationMs);
}

class ActionLogCompanion extends UpdateCompanion<ActionLogRow> {
  final Value<String> id;
  final Value<String> serverId;
  final Value<String> serverName;
  final Value<String> toolName;
  final Value<Map<String, Object?>> arguments;
  final Value<ActionOrigin> origin;
  final Value<ToolCallState> state;
  final Value<String?> result;
  final Value<ToolProblem?> problem;
  final Value<ActionApproval?> approval;
  final Value<String?> conversationId;
  final Value<DateTime> startedAt;
  final Value<int?> durationMs;
  final Value<int> rowid;
  const ActionLogCompanion({
    this.id = const Value.absent(),
    this.serverId = const Value.absent(),
    this.serverName = const Value.absent(),
    this.toolName = const Value.absent(),
    this.arguments = const Value.absent(),
    this.origin = const Value.absent(),
    this.state = const Value.absent(),
    this.result = const Value.absent(),
    this.problem = const Value.absent(),
    this.approval = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActionLogCompanion.insert({
    required String id,
    required String serverId,
    required String serverName,
    required String toolName,
    required Map<String, Object?> arguments,
    required ActionOrigin origin,
    required ToolCallState state,
    this.result = const Value.absent(),
    this.problem = const Value.absent(),
    this.approval = const Value.absent(),
    this.conversationId = const Value.absent(),
    required DateTime startedAt,
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       serverId = Value(serverId),
       serverName = Value(serverName),
       toolName = Value(toolName),
       arguments = Value(arguments),
       origin = Value(origin),
       state = Value(state),
       startedAt = Value(startedAt);
  static Insertable<ActionLogRow> custom({
    Expression<String>? id,
    Expression<String>? serverId,
    Expression<String>? serverName,
    Expression<String>? toolName,
    Expression<String>? arguments,
    Expression<String>? origin,
    Expression<String>? state,
    Expression<String>? result,
    Expression<String>? problem,
    Expression<String>? approval,
    Expression<String>? conversationId,
    Expression<int>? startedAt,
    Expression<int>? durationMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (serverId != null) 'server_id': serverId,
      if (serverName != null) 'server_name': serverName,
      if (toolName != null) 'tool_name': toolName,
      if (arguments != null) 'arguments': arguments,
      if (origin != null) 'origin': origin,
      if (state != null) 'state': state,
      if (result != null) 'result': result,
      if (problem != null) 'problem': problem,
      if (approval != null) 'approval': approval,
      if (conversationId != null) 'conversation_id': conversationId,
      if (startedAt != null) 'started_at': startedAt,
      if (durationMs != null) 'duration_ms': durationMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActionLogCompanion copyWith({
    Value<String>? id,
    Value<String>? serverId,
    Value<String>? serverName,
    Value<String>? toolName,
    Value<Map<String, Object?>>? arguments,
    Value<ActionOrigin>? origin,
    Value<ToolCallState>? state,
    Value<String?>? result,
    Value<ToolProblem?>? problem,
    Value<ActionApproval?>? approval,
    Value<String?>? conversationId,
    Value<DateTime>? startedAt,
    Value<int?>? durationMs,
    Value<int>? rowid,
  }) {
    return ActionLogCompanion(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      serverName: serverName ?? this.serverName,
      toolName: toolName ?? this.toolName,
      arguments: arguments ?? this.arguments,
      origin: origin ?? this.origin,
      state: state ?? this.state,
      result: result ?? this.result,
      problem: problem ?? this.problem,
      approval: approval ?? this.approval,
      conversationId: conversationId ?? this.conversationId,
      startedAt: startedAt ?? this.startedAt,
      durationMs: durationMs ?? this.durationMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (serverName.present) {
      map['server_name'] = Variable<String>(serverName.value);
    }
    if (toolName.present) {
      map['tool_name'] = Variable<String>(toolName.value);
    }
    if (arguments.present) {
      map['arguments'] = Variable<String>(
        $ActionLogTable.$converterarguments.toSql(arguments.value),
      );
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $ActionLogTable.$converterorigin.toSql(origin.value),
      );
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $ActionLogTable.$converterstate.toSql(state.value),
      );
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (problem.present) {
      map['problem'] = Variable<String>(
        $ActionLogTable.$converterproblemn.toSql(problem.value),
      );
    }
    if (approval.present) {
      map['approval'] = Variable<String>(
        $ActionLogTable.$converterapprovaln.toSql(approval.value),
      );
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(
        $ActionLogTable.$converterstartedAt.toSql(startedAt.value),
      );
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActionLogCompanion(')
          ..write('id: $id, ')
          ..write('serverId: $serverId, ')
          ..write('serverName: $serverName, ')
          ..write('toolName: $toolName, ')
          ..write('arguments: $arguments, ')
          ..write('origin: $origin, ')
          ..write('state: $state, ')
          ..write('result: $result, ')
          ..write('problem: $problem, ')
          ..write('approval: $approval, ')
          ..write('conversationId: $conversationId, ')
          ..write('startedAt: $startedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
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
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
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
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String name;
  final String value;
  const SettingRow({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(name: Value(name), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? name, String? value}) =>
      SettingRow(name: name ?? this.name, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.name == this.name &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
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
    return (StringBuffer('SettingsCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ServersTable servers = $ServersTable(this);
  late final $ServerCatalogsTable serverCatalogs = $ServerCatalogsTable(this);
  late final $AiProvidersTable aiProviders = $AiProvidersTable(this);
  late final $ModelCatalogsTable modelCatalogs = $ModelCatalogsTable(this);
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $ConversationServersTable conversationServers =
      $ConversationServersTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $ToolRulesTable toolRules = $ToolRulesTable(this);
  late final $ActionLogTable actionLog = $ActionLogTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final Index conversationsTitle = Index(
    'conversations_title',
    'CREATE INDEX conversations_title ON conversations (title)',
  );
  late final Index conversationsUpdated = Index(
    'conversations_updated',
    'CREATE INDEX conversations_updated ON conversations (updated_at)',
  );
  late final Index messagesConversation = Index(
    'messages_conversation',
    'CREATE INDEX messages_conversation ON messages (conversation_id, created_at)',
  );
  late final Index messagesPending = Index(
    'messages_pending',
    'CREATE INDEX messages_pending ON messages (pending)',
  );
  late final Index actionLogStarted = Index(
    'action_log_started',
    'CREATE INDEX action_log_started ON action_log (started_at)',
  );
  late final Index actionLogTool = Index(
    'action_log_tool',
    'CREATE INDEX action_log_tool ON action_log (server_id, tool_name)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    servers,
    serverCatalogs,
    aiProviders,
    modelCatalogs,
    conversations,
    conversationServers,
    messages,
    toolRules,
    actionLog,
    settings,
    conversationsTitle,
    conversationsUpdated,
    messagesConversation,
    messagesPending,
    actionLogStarted,
    actionLogTool,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'servers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('server_catalogs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'ai_providers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('model_catalogs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conversations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('conversation_servers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'servers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('conversation_servers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'conversations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('messages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'servers',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('tool_rules', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ServersTableCreateCompanionBuilder = ServersCompanion Function({
  required String id,
  required String name,
  required String url,
  Value<McpTransport?> transport,
  Value<McpTransport?> detectedTransport,
  required bool isGateway,
  required Map<String, Object?> headers,
  required List<String> secretHeaderNames,
  required bool enabled,
  required ServerStatus status,
  Value<DateTime?> statusAt,
  Value<int> rowid,
});
typedef $$ServersTableUpdateCompanionBuilder = ServersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> url,
  Value<McpTransport?> transport,
  Value<McpTransport?> detectedTransport,
  Value<bool> isGateway,
  Value<Map<String, Object?>> headers,
  Value<List<String>> secretHeaderNames,
  Value<bool> enabled,
  Value<ServerStatus> status,
  Value<DateTime?> statusAt,
  Value<int> rowid,
});

final class $$ServersTableReferences
    extends BaseReferences<_$AppDatabase, $ServersTable, ServerRow> {
  $$ServersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ServerCatalogsTable, List<ServerCatalogRow>>
  _serverCatalogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.serverCatalogs,
    aliasName: 'servers__id__server_catalogs__server_id',
  );

  $$ServerCatalogsTableProcessedTableManager get serverCatalogsRefs {
    final manager = $$ServerCatalogsTableTableManager(
      $_db,
      $_db.serverCatalogs,
    ).filter((f) => f.serverId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_serverCatalogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ConversationServersTable,
    List<ConversationServerRow>
  >
  _conversationServersRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.conversationServers,
        aliasName: 'servers__id__conversation_servers__server_id',
      );

  $$ConversationServersTableProcessedTableManager get conversationServersRefs {
    final manager = $$ConversationServersTableTableManager(
      $_db,
      $_db.conversationServers,
    ).filter((f) => f.serverId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _conversationServersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ToolRulesTable, List<ToolRuleRow>>
  _toolRulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.toolRules,
    aliasName: 'servers__id__tool_rules__server_id',
  );

  $$ToolRulesTableProcessedTableManager get toolRulesRefs {
    final manager = $$ToolRulesTableTableManager(
      $_db,
      $_db.toolRules,
    ).filter((f) => f.serverId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_toolRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ServersTableFilterComposer
    extends Composer<_$AppDatabase, $ServersTable> {
  $$ServersTableFilterComposer({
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

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<McpTransport?, McpTransport, String>
  get transport => $composableBuilder(
    column: $table.transport,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<McpTransport?, McpTransport, String>
  get detectedTransport => $composableBuilder(
    column: $table.detectedTransport,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isGateway => $composableBuilder(
    column: $table.isGateway,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    Map<String, Object?>,
    Map<String, Object>,
    String
  >
  get headers => $composableBuilder(
    column: $table.headers,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get secretHeaderNames => $composableBuilder(
    column: $table.secretHeaderNames,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ServerStatus, ServerStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get statusAt =>
      $composableBuilder(
        column: $table.statusAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> serverCatalogsRefs(
    Expression<bool> Function($$ServerCatalogsTableFilterComposer f) f,
  ) {
    final $$ServerCatalogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serverCatalogs,
      getReferencedColumn: (t) => t.serverId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServerCatalogsTableFilterComposer(
            $db: $db,
            $table: $db.serverCatalogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conversationServersRefs(
    Expression<bool> Function($$ConversationServersTableFilterComposer f) f,
  ) {
    final $$ConversationServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversationServers,
      getReferencedColumn: (t) => t.serverId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationServersTableFilterComposer(
            $db: $db,
            $table: $db.conversationServers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> toolRulesRefs(
    Expression<bool> Function($$ToolRulesTableFilterComposer f) f,
  ) {
    final $$ToolRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.toolRules,
      getReferencedColumn: (t) => t.serverId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ToolRulesTableFilterComposer(
            $db: $db,
            $table: $db.toolRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServersTableOrderingComposer
    extends Composer<_$AppDatabase, $ServersTable> {
  $$ServersTableOrderingComposer({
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

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transport => $composableBuilder(
    column: $table.transport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detectedTransport => $composableBuilder(
    column: $table.detectedTransport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isGateway => $composableBuilder(
    column: $table.isGateway,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get headers => $composableBuilder(
    column: $table.headers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secretHeaderNames => $composableBuilder(
    column: $table.secretHeaderNames,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get statusAt => $composableBuilder(
    column: $table.statusAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ServersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServersTable> {
  $$ServersTableAnnotationComposer({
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

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumnWithTypeConverter<McpTransport?, String> get transport =>
      $composableBuilder(column: $table.transport, builder: (column) => column);

  GeneratedColumnWithTypeConverter<McpTransport?, String>
  get detectedTransport => $composableBuilder(
    column: $table.detectedTransport,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isGateway =>
      $composableBuilder(column: $table.isGateway, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get headers =>
      $composableBuilder(column: $table.headers, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String>
  get secretHeaderNames => $composableBuilder(
    column: $table.secretHeaderNames,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ServerStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get statusAt =>
      $composableBuilder(column: $table.statusAt, builder: (column) => column);

  Expression<T> serverCatalogsRefs<T extends Object>(
    Expression<T> Function($$ServerCatalogsTableAnnotationComposer a) f,
  ) {
    final $$ServerCatalogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.serverCatalogs,
      getReferencedColumn: (t) => t.serverId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServerCatalogsTableAnnotationComposer(
            $db: $db,
            $table: $db.serverCatalogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> conversationServersRefs<T extends Object>(
    Expression<T> Function($$ConversationServersTableAnnotationComposer a) f,
  ) {
    final $$ConversationServersTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.conversationServers,
          getReferencedColumn: (t) => t.serverId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConversationServersTableAnnotationComposer(
                $db: $db,
                $table: $db.conversationServers,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> toolRulesRefs<T extends Object>(
    Expression<T> Function($$ToolRulesTableAnnotationComposer a) f,
  ) {
    final $$ToolRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.toolRules,
      getReferencedColumn: (t) => t.serverId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ToolRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.toolRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ServersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ServersTable,
          ServerRow,
          $$ServersTableFilterComposer,
          $$ServersTableOrderingComposer,
          $$ServersTableAnnotationComposer,
          $$ServersTableCreateCompanionBuilder,
          $$ServersTableUpdateCompanionBuilder,
          (ServerRow, $$ServersTableReferences),
          ServerRow,
          PrefetchHooks Function({
            bool serverCatalogsRefs,
            bool conversationServersRefs,
            bool toolRulesRefs,
          })
        > {
  $$ServersTableTableManager(_$AppDatabase db, $ServersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<McpTransport?> transport = const Value.absent(),
                Value<McpTransport?> detectedTransport = const Value.absent(),
                Value<bool> isGateway = const Value.absent(),
                Value<Map<String, Object?>> headers = const Value.absent(),
                Value<List<String>> secretHeaderNames = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<ServerStatus> status = const Value.absent(),
                Value<DateTime?> statusAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServersCompanion(
                id: id,
                name: name,
                url: url,
                transport: transport,
                detectedTransport: detectedTransport,
                isGateway: isGateway,
                headers: headers,
                secretHeaderNames: secretHeaderNames,
                enabled: enabled,
                status: status,
                statusAt: statusAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String url,
                Value<McpTransport?> transport = const Value.absent(),
                Value<McpTransport?> detectedTransport = const Value.absent(),
                required bool isGateway,
                required Map<String, Object?> headers,
                required List<String> secretHeaderNames,
                required bool enabled,
                required ServerStatus status,
                Value<DateTime?> statusAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServersCompanion.insert(
                id: id,
                name: name,
                url: url,
                transport: transport,
                detectedTransport: detectedTransport,
                isGateway: isGateway,
                headers: headers,
                secretHeaderNames: secretHeaderNames,
                enabled: enabled,
                status: status,
                statusAt: statusAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServersTable, ServerRow>(table),
                  $$ServersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                serverCatalogsRefs = false,
                conversationServersRefs = false,
                toolRulesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (serverCatalogsRefs) db.serverCatalogs,
                    if (conversationServersRefs) db.conversationServers,
                    if (toolRulesRefs) db.toolRules,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (serverCatalogsRefs)
                        await $_getPrefetchedDataByColumns<
                          ServerRow,
                          $ServersTable,
                          ServerCatalogRow,
                          $ServerCatalogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._serverCatalogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).serverCatalogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'server_id',
                          typedResults: items,
                        ),
                      if (conversationServersRefs)
                        await $_getPrefetchedDataByColumns<
                          ServerRow,
                          $ServersTable,
                          ConversationServerRow,
                          $ConversationServersTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._conversationServersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).conversationServersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'server_id',
                          typedResults: items,
                        ),
                      if (toolRulesRefs)
                        await $_getPrefetchedDataByColumns<
                          ServerRow,
                          $ServersTable,
                          ToolRuleRow,
                          $ToolRulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ServersTableReferences
                              ._toolRulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ServersTableReferences(
                                db,
                                table,
                                p0,
                              ).toolRulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'server_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ServersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ServersTable,
      ServerRow,
      $$ServersTableFilterComposer,
      $$ServersTableOrderingComposer,
      $$ServersTableAnnotationComposer,
      $$ServersTableCreateCompanionBuilder,
      $$ServersTableUpdateCompanionBuilder,
      (ServerRow, $$ServersTableReferences),
      ServerRow,
      PrefetchHooks Function({
        bool serverCatalogsRefs,
        bool conversationServersRefs,
        bool toolRulesRefs,
      })
    >;
typedef $$ServerCatalogsTableCreateCompanionBuilder =
    ServerCatalogsCompanion Function({
      required String serverId,
      required Map<String, Object?> content,
      Value<int> rowid,
    });
typedef $$ServerCatalogsTableUpdateCompanionBuilder =
    ServerCatalogsCompanion Function({
      Value<String> serverId,
      Value<Map<String, Object?>> content,
      Value<int> rowid,
    });

final class $$ServerCatalogsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ServerCatalogsTable, ServerCatalogRow> {
  $$ServerCatalogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ServersTable _serverIdTable(_$AppDatabase db) =>
      db.servers.createAlias('server_catalogs__server_id__servers__id');

  $$ServersTableProcessedTableManager get serverId {
    final $_column = $_itemColumn<String>('server_id')!;

    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_serverIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ServerCatalogsTableFilterComposer
    extends Composer<_$AppDatabase, $ServerCatalogsTable> {
  $$ServerCatalogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<
    Map<String, Object?>,
    Map<String, Object>,
    String
  >
  get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$ServersTableFilterComposer get serverId {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerCatalogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ServerCatalogsTable> {
  $$ServerCatalogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  $$ServersTableOrderingComposer get serverId {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerCatalogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ServerCatalogsTable> {
  $$ServerCatalogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  $$ServersTableAnnotationComposer get serverId {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ServerCatalogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ServerCatalogsTable,
          ServerCatalogRow,
          $$ServerCatalogsTableFilterComposer,
          $$ServerCatalogsTableOrderingComposer,
          $$ServerCatalogsTableAnnotationComposer,
          $$ServerCatalogsTableCreateCompanionBuilder,
          $$ServerCatalogsTableUpdateCompanionBuilder,
          (ServerCatalogRow, $$ServerCatalogsTableReferences),
          ServerCatalogRow,
          PrefetchHooks Function({bool serverId})
        > {
  $$ServerCatalogsTableTableManager(
    _$AppDatabase db,
    $ServerCatalogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ServerCatalogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ServerCatalogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ServerCatalogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> serverId = const Value.absent(),
                Value<Map<String, Object?>> content = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ServerCatalogsCompanion(
                serverId: serverId,
                content: content,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String serverId,
                required Map<String, Object?> content,
                Value<int> rowid = const Value.absent(),
              }) => ServerCatalogsCompanion.insert(
                serverId: serverId,
                content: content,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ServerCatalogsTable, ServerCatalogRow>(table),
                  $$ServerCatalogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({serverId = false}) {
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
                    if (serverId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.serverId,
                        referencedTable: $$ServerCatalogsTableReferences
                            ._serverIdTable(db),
                        referencedColumn: $$ServerCatalogsTableReferences
                            ._serverIdTable(db)
                            .id,
                      ) as T;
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

typedef $$ServerCatalogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ServerCatalogsTable,
      ServerCatalogRow,
      $$ServerCatalogsTableFilterComposer,
      $$ServerCatalogsTableOrderingComposer,
      $$ServerCatalogsTableAnnotationComposer,
      $$ServerCatalogsTableCreateCompanionBuilder,
      $$ServerCatalogsTableUpdateCompanionBuilder,
      (ServerCatalogRow, $$ServerCatalogsTableReferences),
      ServerCatalogRow,
      PrefetchHooks Function({bool serverId})
    >;
typedef $$AiProvidersTableCreateCompanionBuilder =
    AiProvidersCompanion Function({
      required AiProviderType type,
      required String defaultModel,
      Value<DateTime?> lastTestedAt,
      Value<int> rowid,
    });
typedef $$AiProvidersTableUpdateCompanionBuilder =
    AiProvidersCompanion Function({
      Value<AiProviderType> type,
      Value<String> defaultModel,
      Value<DateTime?> lastTestedAt,
      Value<int> rowid,
    });

final class $$AiProvidersTableReferences
    extends BaseReferences<_$AppDatabase, $AiProvidersTable, AiProviderRow> {
  $$AiProvidersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ModelCatalogsTable, List<ModelCatalogRow>>
  _modelCatalogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.modelCatalogs,
    aliasName: 'ai_providers__type__model_catalogs__type',
  );

  $$ModelCatalogsTableProcessedTableManager get modelCatalogsRefs {
    final manager = $$ModelCatalogsTableTableManager(
      $_db,
      $_db.modelCatalogs,
    ).filter((f) => f.type.type.sqlEquals($_itemColumn<String>('type')!));

    final cache = $_typedResult.readTableOrNull(_modelCatalogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AiProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<AiProviderType, AiProviderType, String>
  get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastTestedAt =>
      $composableBuilder(
        column: $table.lastTestedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> modelCatalogsRefs(
    Expression<bool> Function($$ModelCatalogsTableFilterComposer f) f,
  ) {
    final $$ModelCatalogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.type,
      referencedTable: $db.modelCatalogs,
      getReferencedColumn: (t) => t.type,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelCatalogsTableFilterComposer(
            $db: $db,
            $table: $db.modelCatalogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AiProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastTestedAt => $composableBuilder(
    column: $table.lastTestedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<AiProviderType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastTestedAt =>
      $composableBuilder(
        column: $table.lastTestedAt,
        builder: (column) => column,
      );

  Expression<T> modelCatalogsRefs<T extends Object>(
    Expression<T> Function($$ModelCatalogsTableAnnotationComposer a) f,
  ) {
    final $$ModelCatalogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.type,
      referencedTable: $db.modelCatalogs,
      getReferencedColumn: (t) => t.type,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelCatalogsTableAnnotationComposer(
            $db: $db,
            $table: $db.modelCatalogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AiProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AiProvidersTable,
          AiProviderRow,
          $$AiProvidersTableFilterComposer,
          $$AiProvidersTableOrderingComposer,
          $$AiProvidersTableAnnotationComposer,
          $$AiProvidersTableCreateCompanionBuilder,
          $$AiProvidersTableUpdateCompanionBuilder,
          (AiProviderRow, $$AiProvidersTableReferences),
          AiProviderRow,
          PrefetchHooks Function({bool modelCatalogsRefs})
        > {
  $$AiProvidersTableTableManager(_$AppDatabase db, $AiProvidersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<AiProviderType> type = const Value.absent(),
                Value<String> defaultModel = const Value.absent(),
                Value<DateTime?> lastTestedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AiProvidersCompanion(
                type: type,
                defaultModel: defaultModel,
                lastTestedAt: lastTestedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required AiProviderType type,
                required String defaultModel,
                Value<DateTime?> lastTestedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AiProvidersCompanion.insert(
                type: type,
                defaultModel: defaultModel,
                lastTestedAt: lastTestedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AiProvidersTable, AiProviderRow>(table),
                  $$AiProvidersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({modelCatalogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (modelCatalogsRefs) db.modelCatalogs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (modelCatalogsRefs)
                    await $_getPrefetchedDataByColumns<
                      AiProviderRow,
                      $AiProvidersTable,
                      ModelCatalogRow,
                      $ModelCatalogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$AiProvidersTableReferences
                          ._modelCatalogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$AiProvidersTableReferences(
                            db,
                            table,
                            p0,
                          ).modelCatalogsRefs,
                      currentColumn: 'type',
                      referencedColumn: 'type',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$AiProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AiProvidersTable,
      AiProviderRow,
      $$AiProvidersTableFilterComposer,
      $$AiProvidersTableOrderingComposer,
      $$AiProvidersTableAnnotationComposer,
      $$AiProvidersTableCreateCompanionBuilder,
      $$AiProvidersTableUpdateCompanionBuilder,
      (AiProviderRow, $$AiProvidersTableReferences),
      AiProviderRow,
      PrefetchHooks Function({bool modelCatalogsRefs})
    >;
typedef $$ModelCatalogsTableCreateCompanionBuilder =
    ModelCatalogsCompanion Function({
      required AiProviderType type,
      required Map<String, Object?> content,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$ModelCatalogsTableUpdateCompanionBuilder =
    ModelCatalogsCompanion Function({
      Value<AiProviderType> type,
      Value<Map<String, Object?>> content,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

final class $$ModelCatalogsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ModelCatalogsTable, ModelCatalogRow> {
  $$ModelCatalogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AiProvidersTable _typeTable(_$AppDatabase db) =>
      db.aiProviders.createAlias('model_catalogs__type__ai_providers__type');

  $$AiProvidersTableProcessedTableManager get type {
    final $_column = $_itemColumn<String>('type')!;

    final manager = $$AiProvidersTableTableManager(
      $_db,
      $_db.aiProviders,
    ).filter((f) => f.type.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_typeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ModelCatalogsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelCatalogsTable> {
  $$ModelCatalogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<
    Map<String, Object?>,
    Map<String, Object>,
    String
  >
  get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get fetchedAt =>
      $composableBuilder(
        column: $table.fetchedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$AiProvidersTableFilterComposer get type {
    final $$AiProvidersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.type,
      referencedTable: $db.aiProviders,
      getReferencedColumn: (t) => t.type,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AiProvidersTableFilterComposer(
            $db: $db,
            $table: $db.aiProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelCatalogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelCatalogsTable> {
  $$ModelCatalogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$AiProvidersTableOrderingComposer get type {
    final $$AiProvidersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.type,
      referencedTable: $db.aiProviders,
      getReferencedColumn: (t) => t.type,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AiProvidersTableOrderingComposer(
            $db: $db,
            $table: $db.aiProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelCatalogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelCatalogsTable> {
  $$ModelCatalogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  $$AiProvidersTableAnnotationComposer get type {
    final $$AiProvidersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.type,
      referencedTable: $db.aiProviders,
      getReferencedColumn: (t) => t.type,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AiProvidersTableAnnotationComposer(
            $db: $db,
            $table: $db.aiProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelCatalogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelCatalogsTable,
          ModelCatalogRow,
          $$ModelCatalogsTableFilterComposer,
          $$ModelCatalogsTableOrderingComposer,
          $$ModelCatalogsTableAnnotationComposer,
          $$ModelCatalogsTableCreateCompanionBuilder,
          $$ModelCatalogsTableUpdateCompanionBuilder,
          (ModelCatalogRow, $$ModelCatalogsTableReferences),
          ModelCatalogRow,
          PrefetchHooks Function({bool type})
        > {
  $$ModelCatalogsTableTableManager(_$AppDatabase db, $ModelCatalogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelCatalogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelCatalogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelCatalogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<AiProviderType> type = const Value.absent(),
                Value<Map<String, Object?>> content = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelCatalogsCompanion(
                type: type,
                content: content,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required AiProviderType type,
                required Map<String, Object?> content,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelCatalogsCompanion.insert(
                type: type,
                content: content,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ModelCatalogsTable, ModelCatalogRow>(table),
                  $$ModelCatalogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({type = false}) {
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
                    if (type) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.type,
                        referencedTable: $$ModelCatalogsTableReferences
                            ._typeTable(db),
                        referencedColumn: $$ModelCatalogsTableReferences
                            ._typeTable(db)
                            .type,
                      ) as T;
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

typedef $$ModelCatalogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelCatalogsTable,
      ModelCatalogRow,
      $$ModelCatalogsTableFilterComposer,
      $$ModelCatalogsTableOrderingComposer,
      $$ModelCatalogsTableAnnotationComposer,
      $$ModelCatalogsTableCreateCompanionBuilder,
      $$ModelCatalogsTableUpdateCompanionBuilder,
      (ModelCatalogRow, $$ModelCatalogsTableReferences),
      ModelCatalogRow,
      PrefetchHooks Function({bool type})
    >;
typedef $$ConversationsTableCreateCompanionBuilder =
    ConversationsCompanion Function({
      required String id,
      required String title,
      Value<String> searchTitle,
      Value<AiProviderType?> provider,
      Value<String?> model,
      required bool pinned,
      required String draft,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ConversationsTableUpdateCompanionBuilder =
    ConversationsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> searchTitle,
      Value<AiProviderType?> provider,
      Value<String?> model,
      Value<bool> pinned,
      Value<String> draft,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ConversationsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ConversationsTable, ConversationRow> {
  $$ConversationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $ConversationServersTable,
    List<ConversationServerRow>
  >
  _conversationServersRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.conversationServers,
        aliasName: 'conversations__id__conversation_servers__conversation_id',
      );

  $$ConversationServersTableProcessedTableManager get conversationServersRefs {
    final manager = $$ConversationServersTableTableManager(
      $_db,
      $_db.conversationServers,
    ).filter((f) => f.conversationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _conversationServersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MessagesTable, List<MessageRow>>
  _messagesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.messages,
    aliasName: 'conversations__id__messages__conversation_id',
  );

  $$MessagesTableProcessedTableManager get messagesRefs {
    final manager = $$MessagesTableTableManager(
      $_db,
      $_db.messages,
    ).filter((f) => f.conversationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_messagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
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

  ColumnFilters<String> get searchTitle => $composableBuilder(
    column: $table.searchTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AiProviderType?, AiProviderType, String>
  get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get draft => $composableBuilder(
    column: $table.draft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  Expression<bool> conversationServersRefs(
    Expression<bool> Function($$ConversationServersTableFilterComposer f) f,
  ) {
    final $$ConversationServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversationServers,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationServersTableFilterComposer(
            $db: $db,
            $table: $db.conversationServers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> messagesRefs(
    Expression<bool> Function($$MessagesTableFilterComposer f) f,
  ) {
    final $$MessagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableFilterComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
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

  ColumnOrderings<String> get searchTitle => $composableBuilder(
    column: $table.searchTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get draft => $composableBuilder(
    column: $table.draft,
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

class $$ConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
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

  GeneratedColumn<String> get searchTitle => $composableBuilder(
    column: $table.searchTitle,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<AiProviderType?, String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<String> get draft =>
      $composableBuilder(column: $table.draft, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> conversationServersRefs<T extends Object>(
    Expression<T> Function($$ConversationServersTableAnnotationComposer a) f,
  ) {
    final $$ConversationServersTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.conversationServers,
          getReferencedColumn: (t) => t.conversationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ConversationServersTableAnnotationComposer(
                $db: $db,
                $table: $db.conversationServers,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> messagesRefs<T extends Object>(
    Expression<T> Function($$MessagesTableAnnotationComposer a) f,
  ) {
    final $$MessagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.messages,
      getReferencedColumn: (t) => t.conversationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MessagesTableAnnotationComposer(
            $db: $db,
            $table: $db.messages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ConversationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationsTable,
          ConversationRow,
          $$ConversationsTableFilterComposer,
          $$ConversationsTableOrderingComposer,
          $$ConversationsTableAnnotationComposer,
          $$ConversationsTableCreateCompanionBuilder,
          $$ConversationsTableUpdateCompanionBuilder,
          (ConversationRow, $$ConversationsTableReferences),
          ConversationRow,
          PrefetchHooks Function({
            bool conversationServersRefs,
            bool messagesRefs,
          })
        > {
  $$ConversationsTableTableManager(_$AppDatabase db, $ConversationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> searchTitle = const Value.absent(),
                Value<AiProviderType?> provider = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<String> draft = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion(
                id: id,
                title: title,
                searchTitle: searchTitle,
                provider: provider,
                model: model,
                pinned: pinned,
                draft: draft,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> searchTitle = const Value.absent(),
                Value<AiProviderType?> provider = const Value.absent(),
                Value<String?> model = const Value.absent(),
                required bool pinned,
                required String draft,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion.insert(
                id: id,
                title: title,
                searchTitle: searchTitle,
                provider: provider,
                model: model,
                pinned: pinned,
                draft: draft,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversationsTable, ConversationRow>(table),
                  $$ConversationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({conversationServersRefs = false, messagesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (conversationServersRefs) db.conversationServers,
                    if (messagesRefs) db.messages,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (conversationServersRefs)
                        await $_getPrefetchedDataByColumns<
                          ConversationRow,
                          $ConversationsTable,
                          ConversationServerRow,
                          $ConversationServersTable
                        >(
                          currentTable: table,
                          referencedTable: $$ConversationsTableReferences
                              ._conversationServersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ConversationsTableReferences(
                                db,
                                table,
                                p0,
                              ).conversationServersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'conversation_id',
                          typedResults: items,
                        ),
                      if (messagesRefs)
                        await $_getPrefetchedDataByColumns<
                          ConversationRow,
                          $ConversationsTable,
                          MessageRow,
                          $MessagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ConversationsTableReferences
                              ._messagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ConversationsTableReferences(
                                db,
                                table,
                                p0,
                              ).messagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'conversation_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationsTable,
      ConversationRow,
      $$ConversationsTableFilterComposer,
      $$ConversationsTableOrderingComposer,
      $$ConversationsTableAnnotationComposer,
      $$ConversationsTableCreateCompanionBuilder,
      $$ConversationsTableUpdateCompanionBuilder,
      (ConversationRow, $$ConversationsTableReferences),
      ConversationRow,
      PrefetchHooks Function({bool conversationServersRefs, bool messagesRefs})
    >;
typedef $$ConversationServersTableCreateCompanionBuilder =
    ConversationServersCompanion Function({
      required String conversationId,
      required String serverId,
      Value<int> rowid,
    });
typedef $$ConversationServersTableUpdateCompanionBuilder =
    ConversationServersCompanion Function({
      Value<String> conversationId,
      Value<String> serverId,
      Value<int> rowid,
    });

final class $$ConversationServersTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ConversationServersTable,
          ConversationServerRow
        > {
  $$ConversationServersTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ConversationsTable _conversationIdTable(_$AppDatabase db) => db
      .conversations
      .createAlias('conversation_servers__conversation_id__conversations__id');

  $$ConversationsTableProcessedTableManager get conversationId {
    final $_column = $_itemColumn<String>('conversation_id')!;

    final manager = $$ConversationsTableTableManager(
      $_db,
      $_db.conversations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conversationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ServersTable _serverIdTable(_$AppDatabase db) =>
      db.servers.createAlias('conversation_servers__server_id__servers__id');

  $$ServersTableProcessedTableManager get serverId {
    final $_column = $_itemColumn<String>('server_id')!;

    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_serverIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConversationServersTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationServersTable> {
  $$ConversationServersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ConversationsTableFilterComposer get conversationId {
    final $$ConversationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableFilterComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableFilterComposer get serverId {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationServersTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationServersTable> {
  $$ConversationServersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ConversationsTableOrderingComposer get conversationId {
    final $$ConversationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableOrderingComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableOrderingComposer get serverId {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationServersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationServersTable> {
  $$ConversationServersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ConversationsTableAnnotationComposer get conversationId {
    final $$ConversationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableAnnotationComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ServersTableAnnotationComposer get serverId {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationServersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationServersTable,
          ConversationServerRow,
          $$ConversationServersTableFilterComposer,
          $$ConversationServersTableOrderingComposer,
          $$ConversationServersTableAnnotationComposer,
          $$ConversationServersTableCreateCompanionBuilder,
          $$ConversationServersTableUpdateCompanionBuilder,
          (ConversationServerRow, $$ConversationServersTableReferences),
          ConversationServerRow,
          PrefetchHooks Function({bool conversationId, bool serverId})
        > {
  $$ConversationServersTableTableManager(
    _$AppDatabase db,
    $ConversationServersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationServersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationServersTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ConversationServersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> conversationId = const Value.absent(),
                Value<String> serverId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationServersCompanion(
                conversationId: conversationId,
                serverId: serverId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String conversationId,
                required String serverId,
                Value<int> rowid = const Value.absent(),
              }) => ConversationServersCompanion.insert(
                conversationId: conversationId,
                serverId: serverId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversationServersTable, ConversationServerRow>(
                    table,
                  ),
                  $$ConversationServersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conversationId = false, serverId = false}) {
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
                    if (conversationId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.conversationId,
                        referencedTable: $$ConversationServersTableReferences
                            ._conversationIdTable(db),
                        referencedColumn: $$ConversationServersTableReferences
                            ._conversationIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (serverId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.serverId,
                        referencedTable: $$ConversationServersTableReferences
                            ._serverIdTable(db),
                        referencedColumn: $$ConversationServersTableReferences
                            ._serverIdTable(db)
                            .id,
                      ) as T;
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

typedef $$ConversationServersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationServersTable,
      ConversationServerRow,
      $$ConversationServersTableFilterComposer,
      $$ConversationServersTableOrderingComposer,
      $$ConversationServersTableAnnotationComposer,
      $$ConversationServersTableCreateCompanionBuilder,
      $$ConversationServersTableUpdateCompanionBuilder,
      (ConversationServerRow, $$ConversationServersTableReferences),
      ConversationServerRow,
      PrefetchHooks Function({bool conversationId, bool serverId})
    >;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String id,
  required String conversationId,
  required MessageRole role,
  required MessageStatus status,
  required Map<String, Object?> content,
  Value<String> searchText,
  Value<bool> pending,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> id,
  Value<String> conversationId,
  Value<MessageRole> role,
  Value<MessageStatus> status,
  Value<Map<String, Object?>> content,
  Value<String> searchText,
  Value<bool> pending,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$MessagesTableReferences
    extends BaseReferences<_$AppDatabase, $MessagesTable, MessageRow> {
  $$MessagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ConversationsTable _conversationIdTable(_$AppDatabase db) => db
      .conversations
      .createAlias('messages__conversation_id__conversations__id');

  $$ConversationsTableProcessedTableManager get conversationId {
    final $_column = $_itemColumn<String>('conversation_id')!;

    final manager = $$ConversationsTableTableManager(
      $_db,
      $_db.conversations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_conversationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MessagesTableFilterComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<MessageRole, MessageRole, String> get role =>
      $composableBuilder(
        column: $table.role,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<MessageStatus, MessageStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<
    Map<String, Object?>,
    Map<String, Object>,
    String
  >
  get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$ConversationsTableFilterComposer get conversationId {
    final $$ConversationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableFilterComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableOrderingComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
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

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ConversationsTableOrderingComposer get conversationId {
    final $$ConversationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableOrderingComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get pending =>
      $composableBuilder(column: $table.pending, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ConversationsTableAnnotationComposer get conversationId {
    final $$ConversationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.conversationId,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableAnnotationComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MessagesTable,
          MessageRow,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (MessageRow, $$MessagesTableReferences),
          MessageRow,
          PrefetchHooks Function({bool conversationId})
        > {
  $$MessagesTableTableManager(_$AppDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<MessageRole> role = const Value.absent(),
                Value<MessageStatus> status = const Value.absent(),
                Value<Map<String, Object?>> content = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<bool> pending = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                id: id,
                conversationId: conversationId,
                role: role,
                status: status,
                content: content,
                searchText: searchText,
                pending: pending,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String conversationId,
                required MessageRole role,
                required MessageStatus status,
                required Map<String, Object?> content,
                Value<String> searchText = const Value.absent(),
                Value<bool> pending = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                id: id,
                conversationId: conversationId,
                role: role,
                status: status,
                content: content,
                searchText: searchText,
                pending: pending,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessagesTable, MessageRow>(table),
                  $$MessagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({conversationId = false}) {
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
                    if (conversationId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.conversationId,
                        referencedTable: $$MessagesTableReferences
                            ._conversationIdTable(db),
                        referencedColumn: $$MessagesTableReferences
                            ._conversationIdTable(db)
                            .id,
                      ) as T;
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

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MessagesTable,
      MessageRow,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (MessageRow, $$MessagesTableReferences),
      MessageRow,
      PrefetchHooks Function({bool conversationId})
    >;
typedef $$ToolRulesTableCreateCompanionBuilder = ToolRulesCompanion Function({
  required String serverId,
  required String toolName,
  required ToolDecision decision,
  Value<String?> toolFingerprint,
  required bool invalidated,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$ToolRulesTableUpdateCompanionBuilder = ToolRulesCompanion Function({
  Value<String> serverId,
  Value<String> toolName,
  Value<ToolDecision> decision,
  Value<String?> toolFingerprint,
  Value<bool> invalidated,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$ToolRulesTableReferences
    extends BaseReferences<_$AppDatabase, $ToolRulesTable, ToolRuleRow> {
  $$ToolRulesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ServersTable _serverIdTable(_$AppDatabase db) =>
      db.servers.createAlias('tool_rules__server_id__servers__id');

  $$ServersTableProcessedTableManager get serverId {
    final $_column = $_itemColumn<String>('server_id')!;

    final manager = $$ServersTableTableManager(
      $_db,
      $_db.servers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_serverIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ToolRulesTableFilterComposer
    extends Composer<_$AppDatabase, $ToolRulesTable> {
  $$ToolRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get toolName => $composableBuilder(
    column: $table.toolName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ToolDecision, ToolDecision, String>
  get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get toolFingerprint => $composableBuilder(
    column: $table.toolFingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get invalidated => $composableBuilder(
    column: $table.invalidated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$ServersTableFilterComposer get serverId {
    final $$ServersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableFilterComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ToolRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $ToolRulesTable> {
  $$ToolRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get toolName => $composableBuilder(
    column: $table.toolName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decision => $composableBuilder(
    column: $table.decision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toolFingerprint => $composableBuilder(
    column: $table.toolFingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get invalidated => $composableBuilder(
    column: $table.invalidated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ServersTableOrderingComposer get serverId {
    final $$ServersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableOrderingComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ToolRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ToolRulesTable> {
  $$ToolRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get toolName =>
      $composableBuilder(column: $table.toolName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ToolDecision, String> get decision =>
      $composableBuilder(column: $table.decision, builder: (column) => column);

  GeneratedColumn<String> get toolFingerprint => $composableBuilder(
    column: $table.toolFingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get invalidated => $composableBuilder(
    column: $table.invalidated,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ServersTableAnnotationComposer get serverId {
    final $$ServersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.serverId,
      referencedTable: $db.servers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ServersTableAnnotationComposer(
            $db: $db,
            $table: $db.servers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ToolRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ToolRulesTable,
          ToolRuleRow,
          $$ToolRulesTableFilterComposer,
          $$ToolRulesTableOrderingComposer,
          $$ToolRulesTableAnnotationComposer,
          $$ToolRulesTableCreateCompanionBuilder,
          $$ToolRulesTableUpdateCompanionBuilder,
          (ToolRuleRow, $$ToolRulesTableReferences),
          ToolRuleRow,
          PrefetchHooks Function({bool serverId})
        > {
  $$ToolRulesTableTableManager(_$AppDatabase db, $ToolRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ToolRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ToolRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ToolRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> serverId = const Value.absent(),
                Value<String> toolName = const Value.absent(),
                Value<ToolDecision> decision = const Value.absent(),
                Value<String?> toolFingerprint = const Value.absent(),
                Value<bool> invalidated = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ToolRulesCompanion(
                serverId: serverId,
                toolName: toolName,
                decision: decision,
                toolFingerprint: toolFingerprint,
                invalidated: invalidated,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String serverId,
                required String toolName,
                required ToolDecision decision,
                Value<String?> toolFingerprint = const Value.absent(),
                required bool invalidated,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ToolRulesCompanion.insert(
                serverId: serverId,
                toolName: toolName,
                decision: decision,
                toolFingerprint: toolFingerprint,
                invalidated: invalidated,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ToolRulesTable, ToolRuleRow>(table),
                  $$ToolRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({serverId = false}) {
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
                    if (serverId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.serverId,
                        referencedTable: $$ToolRulesTableReferences
                            ._serverIdTable(db),
                        referencedColumn: $$ToolRulesTableReferences
                            ._serverIdTable(db)
                            .id,
                      ) as T;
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

typedef $$ToolRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ToolRulesTable,
      ToolRuleRow,
      $$ToolRulesTableFilterComposer,
      $$ToolRulesTableOrderingComposer,
      $$ToolRulesTableAnnotationComposer,
      $$ToolRulesTableCreateCompanionBuilder,
      $$ToolRulesTableUpdateCompanionBuilder,
      (ToolRuleRow, $$ToolRulesTableReferences),
      ToolRuleRow,
      PrefetchHooks Function({bool serverId})
    >;
typedef $$ActionLogTableCreateCompanionBuilder = ActionLogCompanion Function({
  required String id,
  required String serverId,
  required String serverName,
  required String toolName,
  required Map<String, Object?> arguments,
  required ActionOrigin origin,
  required ToolCallState state,
  Value<String?> result,
  Value<ToolProblem?> problem,
  Value<ActionApproval?> approval,
  Value<String?> conversationId,
  required DateTime startedAt,
  Value<int?> durationMs,
  Value<int> rowid,
});
typedef $$ActionLogTableUpdateCompanionBuilder = ActionLogCompanion Function({
  Value<String> id,
  Value<String> serverId,
  Value<String> serverName,
  Value<String> toolName,
  Value<Map<String, Object?>> arguments,
  Value<ActionOrigin> origin,
  Value<ToolCallState> state,
  Value<String?> result,
  Value<ToolProblem?> problem,
  Value<ActionApproval?> approval,
  Value<String?> conversationId,
  Value<DateTime> startedAt,
  Value<int?> durationMs,
  Value<int> rowid,
});

class $$ActionLogTableFilterComposer
    extends Composer<_$AppDatabase, $ActionLogTable> {
  $$ActionLogTableFilterComposer({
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

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toolName => $composableBuilder(
    column: $table.toolName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    Map<String, Object?>,
    Map<String, Object>,
    String
  >
  get arguments => $composableBuilder(
    column: $table.arguments,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ActionOrigin, ActionOrigin, String>
  get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ToolCallState, ToolCallState, String>
  get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ToolProblem?, ToolProblem, String>
  get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ActionApproval?, ActionApproval, String>
  get approval => $composableBuilder(
    column: $table.approval,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get startedAt =>
      $composableBuilder(
        column: $table.startedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActionLogTableOrderingComposer
    extends Composer<_$AppDatabase, $ActionLogTable> {
  $$ActionLogTableOrderingComposer({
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

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toolName => $composableBuilder(
    column: $table.toolName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get arguments => $composableBuilder(
    column: $table.arguments,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get problem => $composableBuilder(
    column: $table.problem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approval => $composableBuilder(
    column: $table.approval,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActionLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActionLogTable> {
  $$ActionLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get toolName =>
      $composableBuilder(column: $table.toolName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String>
  get arguments =>
      $composableBuilder(column: $table.arguments, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ActionOrigin, String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ToolCallState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ToolProblem?, String> get problem =>
      $composableBuilder(column: $table.problem, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ActionApproval?, String> get approval =>
      $composableBuilder(column: $table.approval, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );
}

class $$ActionLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActionLogTable,
          ActionLogRow,
          $$ActionLogTableFilterComposer,
          $$ActionLogTableOrderingComposer,
          $$ActionLogTableAnnotationComposer,
          $$ActionLogTableCreateCompanionBuilder,
          $$ActionLogTableUpdateCompanionBuilder,
          (
            ActionLogRow,
            BaseReferences<_$AppDatabase, $ActionLogTable, ActionLogRow>,
          ),
          ActionLogRow,
          PrefetchHooks Function()
        > {
  $$ActionLogTableTableManager(_$AppDatabase db, $ActionLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActionLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActionLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> serverId = const Value.absent(),
                Value<String> serverName = const Value.absent(),
                Value<String> toolName = const Value.absent(),
                Value<Map<String, Object?>> arguments = const Value.absent(),
                Value<ActionOrigin> origin = const Value.absent(),
                Value<ToolCallState> state = const Value.absent(),
                Value<String?> result = const Value.absent(),
                Value<ToolProblem?> problem = const Value.absent(),
                Value<ActionApproval?> approval = const Value.absent(),
                Value<String?> conversationId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionLogCompanion(
                id: id,
                serverId: serverId,
                serverName: serverName,
                toolName: toolName,
                arguments: arguments,
                origin: origin,
                state: state,
                result: result,
                problem: problem,
                approval: approval,
                conversationId: conversationId,
                startedAt: startedAt,
                durationMs: durationMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String serverId,
                required String serverName,
                required String toolName,
                required Map<String, Object?> arguments,
                required ActionOrigin origin,
                required ToolCallState state,
                Value<String?> result = const Value.absent(),
                Value<ToolProblem?> problem = const Value.absent(),
                Value<ActionApproval?> approval = const Value.absent(),
                Value<String?> conversationId = const Value.absent(),
                required DateTime startedAt,
                Value<int?> durationMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionLogCompanion.insert(
                id: id,
                serverId: serverId,
                serverName: serverName,
                toolName: toolName,
                arguments: arguments,
                origin: origin,
                state: state,
                result: result,
                problem: problem,
                approval: approval,
                conversationId: conversationId,
                startedAt: startedAt,
                durationMs: durationMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionLogTable, ActionLogRow>(table),
                  BaseReferences<_$AppDatabase, $ActionLogTable, ActionLogRow>(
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

typedef $$ActionLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActionLogTable,
      ActionLogRow,
      $$ActionLogTableFilterComposer,
      $$ActionLogTableOrderingComposer,
      $$ActionLogTableAnnotationComposer,
      $$ActionLogTableCreateCompanionBuilder,
      $$ActionLogTableUpdateCompanionBuilder,
      (
        ActionLogRow,
        BaseReferences<_$AppDatabase, $ActionLogTable, ActionLogRow>,
      ),
      ActionLogRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String name,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> name,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String name,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                name: name,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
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

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ServersTableTableManager get servers =>
      $$ServersTableTableManager(_db, _db.servers);
  $$ServerCatalogsTableTableManager get serverCatalogs =>
      $$ServerCatalogsTableTableManager(_db, _db.serverCatalogs);
  $$AiProvidersTableTableManager get aiProviders =>
      $$AiProvidersTableTableManager(_db, _db.aiProviders);
  $$ModelCatalogsTableTableManager get modelCatalogs =>
      $$ModelCatalogsTableTableManager(_db, _db.modelCatalogs);
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$ConversationServersTableTableManager get conversationServers =>
      $$ConversationServersTableTableManager(_db, _db.conversationServers);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$ToolRulesTableTableManager get toolRules =>
      $$ToolRulesTableTableManager(_db, _db.toolRules);
  $$ActionLogTableTableManager get actionLog =>
      $$ActionLogTableTableManager(_db, _db.actionLog);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
