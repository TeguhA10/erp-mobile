import 'package:dio/dio.dart';
import 'api_client.dart';
import 'position_service.dart';
import '../models/employee.dart';
import '../utils/error_handler.dart';

class EmployeeService {
  final ApiClient _client = ApiClient();
  final PositionService _positionService = PositionService();

  Future<Map<String, dynamic>> getAll({
    int? page,
    int? limit,
    int? branchId,
    String? status,
    String? division,
    String? level,
    String? search,
  }) async {
    try {
      final Map<String, dynamic> query = {};
      if (page != null) query['page'] = page;
      if (limit != null) query['limit'] = limit;
      if (branchId != null) query['branch_id'] = branchId;
      if (status != null && status.isNotEmpty) query['status'] = status.toLowerCase();
      if (division != null && division.isNotEmpty) query['division'] = division;
      
      if (level != null && level.isNotEmpty) {
        final Map<String, int> levelMap = {
          'Director': 1,
          'Manager': 2,
          'Supervisor': 3,
          'Staff': 4,
        };
        query['level'] = levelMap[level] ?? level;
      }
      
      if (search != null && search.isNotEmpty) query['search'] = search;

      final response = await _client.dio.get('/api/employee/employees', queryParameters: query);
      
      if (response.statusCode == 200) {
        final List rawEmployees = response.data is List
            ? response.data
            : (response.data['data'] ?? response.data ?? []);
        final Map<String, dynamic> rawMeta = (response.data is Map && response.data['meta'] != null)
            ? response.data['meta']
            : {
                'page': 1,
                'limit': 10,
                'total': rawEmployees.length,
                'total_pages': 1,
              };

        // Replicate attachSupervisors logic from employeeService.js
        final positions = await _positionService.getAll();
        List<Employee> mapped = rawEmployees.map((e) => Employee.fromJson(e as Map<String, dynamic>)).toList();
        
        final employeesWithSupervisors = mapped.map((emp) {
          final currentPos = positions.where((p) => p.id == emp.positionId).firstOrNull;
          final parentPosId = currentPos?.parentId;
          int? supervisorId;
          if (parentPosId != null) {
            final supervisor = mapped.where((e) => e.positionId == parentPosId).firstOrNull;
            supervisorId = supervisor?.id;
          }
          
          return Employee(
            id: emp.id,
            userId: emp.userId,
            name: emp.name,
            nomorIndukKaryawan: emp.nomorIndukKaryawan,
            email: emp.email,
            alamat: emp.alamat,
            branchId: emp.branchId,
            branchName: emp.branchName,
            positionId: emp.positionId,
            positionName: emp.positionName,
            division: emp.division,
            level: emp.level,
            status: emp.status,
            photo: emp.photo,
            contractStart: emp.contractStart,
            contractEnd: emp.contractEnd,
            tanggalGabung: emp.tanggalGabung,
            supervisorId: supervisorId,
          );
        }).toList();

        return {
          'data': employeesWithSupervisors,
          'meta': {
            'page': rawMeta['page'] ?? 1,
            'limit': rawMeta['limit'] ?? 10,
            'total': rawMeta['total'] ?? 0,
            'totalPages': rawMeta['total_pages'] ?? 1,
          }
        };
      }
      
      return {'data': <Employee>[], 'meta': {'page': 1, 'limit': 10, 'total': 0, 'totalPages': 1}};
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat karyawan'));
    }
  }

  Future<Employee> getById(int id) async {
    try {
      final response = await _client.dio.get('/api/employee/employees/$id');
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        final singleMapped = Employee.fromJson(data as Map<String, dynamic>);
        
        // Fetch supervisorId by loading flat list matching React getById
        final listData = await getAll();
        final List<Employee> allEmps = listData['data'] as List<Employee>;
        final found = allEmps.where((e) => e.id == id).firstOrNull;
        return found ?? singleMapped;
      }
      throw Exception('Karyawan tidak ditemukan');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat detail karyawan'));
    }
  }

  Future<Map<String, dynamic>> getOrgTree(int id) async {
    try {
      final response = await _client.dio.get('/api/employee/employees/$id/org-tree');
      if (response.statusCode == 200) {
        return response.data['data'] ?? response.data as Map<String, dynamic>;
      }
      throw Exception('Gagal memuat struktur organisasi');
    } catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memuat struktur organisasi'));
    }
  }

  Future<Employee> create(Map<String, dynamic> employeeData) async {
    try {
      final payload = {
        'user_id': int.tryParse(employeeData['userId'].toString()),
        'nama_lengkap': employeeData['nama_lengkap'],
        'nomor_induk_karyawan': employeeData['nomor_induk_karyawan'],
        'alamat': employeeData['alamat'],
        'branch_id': int.tryParse(employeeData['branchId'].toString()),
        'position_id': int.tryParse(employeeData['positionId'].toString()),
        'tanggal_gabung': employeeData['tanggal_gabung'],
        'tanggal_mulai_kontrak': employeeData['tanggal_mulai_kontrak'],
        'tanggal_akhir_kontrak': employeeData['tanggal_akhir_kontrak'],
        'status': employeeData['status'],
      };

      final response = await _client.dio.post('/api/employee/employees', data: payload);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data['data'] ?? response.data;
        return Employee.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal membuat karyawan');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal membuat karyawan'));
    }
  }

  Future<Employee> update(int id, Map<String, dynamic> employeeData) async {
    try {
      final payload = {
        'user_id': int.tryParse(employeeData['userId'].toString()),
        'nama_lengkap': employeeData['nama_lengkap'],
        'nomor_induk_karyawan': employeeData['nomor_induk_karyawan'],
        'alamat': employeeData['alamat'],
        'branch_id': int.tryParse(employeeData['branchId'].toString()),
        'position_id': int.tryParse(employeeData['positionId'].toString()),
        'tanggal_gabung': employeeData['tanggal_gabung'],
        'tanggal_mulai_kontrak': employeeData['tanggal_mulai_kontrak'],
        'tanggal_akhir_kontrak': employeeData['tanggal_akhir_kontrak'],
        'status': employeeData['status'],
      };

      final response = await _client.dio.put('/api/employee/employees/$id', data: payload);
      if (response.statusCode == 200) {
        final data = response.data['data'] ?? response.data;
        return Employee.fromJson(data as Map<String, dynamic>);
      }
      throw Exception('Gagal memperbarui karyawan');
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal memperbarui karyawan'));
    }
  }

  Future<void> delete(int id) async {
    try {
      final response = await _client.dio.delete('/api/employee/employees/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Gagal menghapus karyawan');
      }
    } on DioException catch (e) {
      throw AppException(ErrorHandler.getFriendlyMessage(e, fallback: 'Gagal menghapus karyawan'));
    }
  }
}
