import 'package:flutter/material.dart';

import '../core/theme.dart';

enum ParcelStatus { pickedUp, transit, delivering, awaitingPickup, signed, exception }

/// 短信里能拿到的标识类型。真实快递短信很多没有运单号，只有取件码。
enum IdentifierType { tracking, pickupCode, fingerprint }

extension IdentifierTypeX on IdentifierType {
  String get label => switch (this) {
        IdentifierType.tracking => '运单号',
        IdentifierType.pickupCode => '取件码',
        IdentifierType.fingerprint => '短信指纹',
      };

  static IdentifierType fromString(String value) => switch (value) {
        'pickupCode' => IdentifierType.pickupCode,
        'fingerprint' => IdentifierType.fingerprint,
        _ => IdentifierType.tracking,
      };
}

extension ParcelStatusX on ParcelStatus {
  String get label => switch (this) {
        ParcelStatus.pickedUp => '已揽收',
        ParcelStatus.transit => '运输中',
        ParcelStatus.delivering => '派送中',
        ParcelStatus.awaitingPickup => '待取件',
        ParcelStatus.signed => '已签收',
        ParcelStatus.exception => '异常',
      };

  double get progress => switch (this) {
        ParcelStatus.pickedUp => 0.12,
        ParcelStatus.transit => 0.48,
        ParcelStatus.delivering => 0.75,
        ParcelStatus.awaitingPickup => 0.9,
        ParcelStatus.signed => 1.0,
        ParcelStatus.exception => 0.6,
      };

  Color get color => switch (this) {
        ParcelStatus.transit || ParcelStatus.pickedUp => AppColors.transit,
        ParcelStatus.delivering => AppColors.deliver,
        ParcelStatus.awaitingPickup => AppColors.pickup,
        ParcelStatus.signed => AppColors.signed,
        ParcelStatus.exception => AppColors.danger,
      };

  Color get background => switch (this) {
        ParcelStatus.transit || ParcelStatus.pickedUp => AppColors.transitBg,
        ParcelStatus.delivering => AppColors.deliverBg,
        ParcelStatus.awaitingPickup => AppColors.pickupBg,
        ParcelStatus.signed => AppColors.signedBg,
        ParcelStatus.exception => AppColors.dangerBg,
      };

  static ParcelStatus fromLabel(String label) => switch (label) {
        '已揽收' => ParcelStatus.pickedUp,
        '运输中' || '已发出' || '在途' => ParcelStatus.transit,
        '派送中' || '正在派送' || '派件' => ParcelStatus.delivering,
        '待取件' || '待领取' || '到站待取' => ParcelStatus.awaitingPickup,
        '已签收' || '已取件' || '签收' => ParcelStatus.signed,
        '异常' || '滞留' => ParcelStatus.exception,
        _ => ParcelStatus.transit,
      };
}

/// 一条物流轨迹。isFuture 用于时间轴上的未完成节点。
class TrackingEvent {
  final String title;
  final String detail;
  final String time;
  final bool isFuture;

  const TrackingEvent({
    required this.title,
    required this.detail,
    required this.time,
    this.isFuture = false,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'detail': detail,
        'time': time,
        'isFuture': isFuture ? 1 : 0,
      };

  factory TrackingEvent.fromMap(Map<String, dynamic> map) => TrackingEvent(
        title: map['title'] as String? ?? '',
        detail: map['detail'] as String? ?? '',
        time: map['time'] as String? ?? '',
        isFuture: (map['isFuture'] as int?) == 1,
      );
}

class Parcel {
  final String id;
  final String company;
  final String companyCode;
  final IdentifierType identifierType;
  final String number;
  final String? pickupCode;
  final String? pickupLocation;
  final String dedupKey;
  final ParcelStatus status;
  final String description;
  final DateTime updatedAt;
  final DateTime createdAt;
  final List<TrackingEvent> events;
  final bool archived;
  final String rawSms;

  const Parcel({
    required this.id,
    required this.company,
    required this.companyCode,
    required this.number,
    required this.dedupKey,
    required this.status,
    required this.description,
    required this.updatedAt,
    required this.createdAt,
    required this.events,
    this.identifierType = IdentifierType.tracking,
    this.pickupCode,
    this.pickupLocation,
    this.archived = false,
    this.rawSms = '',
  });

  /// 列表主标题：有取件码时优先显示取件码，其次运单号。
  String get displayTitle {
    if (pickupCode != null && pickupCode!.isNotEmpty) return '取件码 $pickupCode';
    if (number.isNotEmpty && identifierType != IdentifierType.fingerprint) return number;
    return description;
  }

  Parcel copyWith({
    String? company,
    String? companyCode,
    IdentifierType? identifierType,
    String? number,
    String? pickupCode,
    String? pickupLocation,
    String? dedupKey,
    ParcelStatus? status,
    String? description,
    DateTime? updatedAt,
    List<TrackingEvent>? events,
    bool? archived,
    String? rawSms,
  }) =>
      Parcel(
        id: id,
        company: company ?? this.company,
        companyCode: companyCode ?? this.companyCode,
        identifierType: identifierType ?? this.identifierType,
        number: number ?? this.number,
        pickupCode: pickupCode ?? this.pickupCode,
        pickupLocation: pickupLocation ?? this.pickupLocation,
        dedupKey: dedupKey ?? this.dedupKey,
        status: status ?? this.status,
        description: description ?? this.description,
        updatedAt: updatedAt ?? this.updatedAt,
        createdAt: createdAt,
        events: events ?? this.events,
        archived: archived ?? this.archived,
        rawSms: rawSms ?? this.rawSms,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'company': company,
        'companyCode': companyCode,
        'identifierType': identifierType.name,
        'number': number,
        'pickupCode': pickupCode,
        'pickupLocation': pickupLocation,
        'dedupKey': dedupKey,
        'status': status.label,
        'description': description,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'events': events.map((e) => e.toMap()).toList(),
        'archived': archived ? 1 : 0,
        'rawSms': rawSms,
      };

  factory Parcel.fromMap(Map<String, dynamic> map) {
    final rawEvents = (map['events'] as List?) ?? const [];
    final String? pickupCode = map['pickupCode'] as String?;
    return Parcel(
      id: map['id'] as String,
      company: map['company'] as String? ?? '其他快递',
      companyCode: map['companyCode'] as String? ?? 'OTHER',
      identifierType: IdentifierTypeX.fromString(map['identifierType'] as String? ?? 'tracking'),
      number: map['number'] as String? ?? '',
      pickupCode: (pickupCode == null || pickupCode.isEmpty) ? null : pickupCode,
      pickupLocation: map['pickupLocation'] as String?,
      dedupKey: map['dedupKey'] as String? ?? map['number'] as String? ?? '',
      status: ParcelStatusX.fromLabel(map['status'] as String? ?? ''),
      description: map['description'] as String? ?? '',
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updatedAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch),
      events: rawEvents
          .map((e) => TrackingEvent.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      archived: (map['archived'] as int?) == 1,
      rawSms: map['rawSms'] as String? ?? '',
    );
  }
}
