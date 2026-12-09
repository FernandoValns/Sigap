class LocationModel {
  final String id;
  String name;
  String code;
  String zoneOrFloor;
  String pic;
  String referenceNote;
  bool isActive;

  LocationModel({
    required this.id,
    required this.name,
    required this.code,
    required this.zoneOrFloor,
    required this.pic,
    this.referenceNote = 'Gedung utama kampus',
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'code': code,
        'zoneOrFloor': zoneOrFloor,
        'pic': pic,
        'referenceNote': referenceNote,
        'isActive': isActive,
      };

  factory LocationModel.fromMap(Map<String, dynamic> map) => LocationModel(
        id: map['id'] ?? map['ID'] ?? '',
        name: map['name'] ?? map['NAME'] ?? '',
        code: map['code'] ?? map['CODE'] ?? '',
        zoneOrFloor: map['zoneOrFloor'] ?? map['zoneorFloor'] ?? map['zoneorfloor'] ?? map['ZONEORFLOOR'] ?? '',
        pic: map['pic'] ?? map['PIC'] ?? '',
        referenceNote: map['referenceNote'] ?? map['referencenote'] ?? 'Gedung utama kampus',
        isActive: map['isActive'] ?? true,
      );
}
