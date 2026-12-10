import '../core/network/api_client.dart';
import '../models/cinema.dart';

class EmployeeMember {
  final int id;
  final String email;
  final String displayName;
  final String createdAt;

  const EmployeeMember({
    required this.id,
    required this.email,
    required this.displayName,
    required this.createdAt,
  });

  factory EmployeeMember.fromJson(Map<String, dynamic> json) {
    return EmployeeMember(
      id: (json['id'] as num?)?.toInt() ?? 0,
      email: (json['email'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Empleado',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

class EmployeeInvitationItem {
  final int id;
  final String email;
  final String status;
  final String createdAt;

  const EmployeeInvitationItem({
    required this.id,
    required this.email,
    required this.status,
    required this.createdAt,
  });

  factory EmployeeInvitationItem.fromJson(Map<String, dynamic> json) {
    return EmployeeInvitationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      email: (json['email'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pending',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

class EmployeeDirectory {
  final List<EmployeeMember> employees;
  final List<EmployeeInvitationItem> pendingInvitations;

  const EmployeeDirectory({
    required this.employees,
    required this.pendingInvitations,
  });
}

class QrScanResult {
  final bool valid;
  final String status; // 'registered' | 'already_used' | 'not_found'
  final String message;
  final String? checkedInAt;
  final String? checkedInByName;
  final DigitalTicket? ticket;

  const QrScanResult({
    required this.valid,
    required this.status,
    required this.message,
    this.checkedInAt,
    this.checkedInByName,
    this.ticket,
  });

  factory QrScanResult.fromJson(Map<String, dynamic> json) {
    return QrScanResult(
      valid: json['valid'] == true,
      status: (json['status'] as String?) ?? 'not_found',
      message: (json['message'] as String?) ?? '',
      checkedInAt: json['checkedInAt'] as String?,
      checkedInByName: json['checkedInByName'] as String?,
      ticket: json['ticket'] is Map
          ? DigitalTicket.fromJson(
              Map<String, dynamic>.from(json['ticket'] as Map),
            )
          : null,
    );
  }
}

class StaffService {
  final ApiClient _api;

  StaffService(this._api);

  Future<QrScanResult> scanTicket(String code) async {
    try {
      final data = await _api.post(
        '/staff/tickets/scan',
        body: {'code': code.trim()},
      );
      if (data is Map) {
        return QrScanResult.fromJson(Map<String, dynamic>.from(data));
      }
      return const QrScanResult(
        valid: false,
        status: 'not_found',
        message: 'Respuesta inesperada del servidor.',
      );
    } on ApiException catch (err) {
      if ((err.statusCode == 404 || err.statusCode == 409) && err.data is Map) {
        return QrScanResult.fromJson(
          Map<String, dynamic>.from(err.data as Map),
        );
      }
      rethrow;
    }
  }

  Future<({int todayCount, List<DigitalTicket> scans})> fetchRecentScans() async {
    final data = await _api.get('/staff/tickets/scans');
    if (data is Map) {
      final todayCount = (data['todayCount'] as num?)?.toInt() ?? 0;
      final list = (data['scans'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => DigitalTicket.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return (todayCount: todayCount, scans: list);
    }
    return (todayCount: 0, scans: <DigitalTicket>[]);
  }

  Future<EmployeeDirectory> fetchEmployees() async {
    final data = await _api.get('/admin/employees');
    if (data is Map) {
      final employees = (data['employees'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => EmployeeMember.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final pending = (data['pendingInvitations'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => EmployeeInvitationItem.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
      return EmployeeDirectory(
        employees: employees,
        pendingInvitations: pending,
      );
    }
    return const EmployeeDirectory(employees: [], pendingInvitations: []);
  }

  Future<({bool promoted, String message})> inviteEmployee(String email) async {
    final data = await _api.post(
      '/admin/employees',
      body: {'email': email.trim().toLowerCase()},
    );
    if (data is Map) {
      return (
        promoted: data['promoted'] == true,
        message: (data['message'] as String?) ?? 'Empleado autorizado.',
      );
    }
    return (promoted: false, message: 'Empleado autorizado.');
  }

  Future<void> removeEmployee(int id, {required bool isInvitation}) async {
    final type = isInvitation ? 'invitation' : 'employee';
    await _api.delete('/admin/employees/$id?type=$type');
  }
}
