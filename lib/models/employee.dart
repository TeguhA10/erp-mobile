import '../utils/type_parser.dart';

class Employee {
  final int id;
  final int? userId;
  final String name;
  final String nomorIndukKaryawan;
  final String email;
  final String alamat;
  final int branchId;
  final String branchName;
  final int positionId;
  final String positionName;
  final String division;
  final String level;
  final String status;
  final String photo;
  final String? contractStart;
  final String? contractEnd;
  final String? tanggalGabung;
  final int? supervisorId;

  Employee({
    required this.id,
    this.userId,
    required this.name,
    required this.nomorIndukKaryawan,
    required this.email,
    required this.alamat,
    required this.branchId,
    required this.branchName,
    required this.positionId,
    required this.positionName,
    required this.division,
    required this.level,
    required this.status,
    required this.photo,
    this.contractStart,
    this.contractEnd,
    this.tanggalGabung,
    this.supervisorId,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    final rawPosition = json['position'] as Map<String, dynamic>?;
    final rawBranch = json['branch'] as Map<String, dynamic>?;

    dynamic levelVal = json['level'] ?? rawPosition?['level'];
    String levelStr = 'Staff';
    if (levelVal != null) {
      final levels = {1: 'Director', 2: 'Manager', 3: 'Supervisor', 4: 'Staff'};
      levelStr = levels[TypeParser.asInt(levelVal)] ?? TypeParser.asString(levelVal);
    }

    return Employee(
      id: TypeParser.asInt(json['id']),
      userId: TypeParser.asIntOrNull(json['user_id'] ?? json['userId']),
      name: TypeParser.asString(json['name'] ?? json['nama_lengkap']),
      nomorIndukKaryawan: TypeParser.asString(json['nomor_induk_karyawan']),
      email: TypeParser.asString(json['email'] ?? json['user']?['email']),
      alamat: TypeParser.asString(json['alamat'] ?? json['phone']),
      branchId: TypeParser.asInt(json['branchId'] ?? json['branch_id']),
      branchName: TypeParser.asString(json['branchName'] ?? json['branch_name'] ?? rawBranch?['name'] ?? '-'),
      positionId: TypeParser.asInt(json['positionId'] ?? json['position_id']),
      positionName: TypeParser.asString(json['positionName'] ?? json['position_name'] ?? rawPosition?['name'] ?? '-'),
      division: TypeParser.asString(json['division'] ?? rawPosition?['division'] ?? '-'),
      level: levelStr,
      status: TypeParser.asString(json['status'] ?? 'aktif'),
      photo: TypeParser.asString(json['photo'] ?? 'https://plus.unsplash.com/premium_vector-1682269287900-d96e9a6c188b?auto=format&fit=crop&w=256&h=256&q=80'),
      contractStart: TypeParser.asString(json['contractStart'] ?? json['tanggal_mulai_kontrak']),
      contractEnd: TypeParser.asString(json['contractEnd'] ?? json['tanggal_akhir_kontrak']),
      tanggalGabung: TypeParser.asString(json['tanggal_gabung'] ?? json['tanggal_mulai_kontrak']),
      supervisorId: TypeParser.asIntOrNull(json['supervisorId'] ?? json['supervisor_id']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'nama_lengkap': name,
      'nomor_induk_karyawan': nomorIndukKaryawan,
      'alamat': alamat,
      'branch_id': branchId,
      'position_id': positionId,
      'tanggal_gabung': tanggalGabung,
      'tanggal_mulai_kontrak': contractStart,
      'tanggal_akhir_kontrak': contractEnd,
      'status': status,
    };
  }
}
