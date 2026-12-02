import 'package:dio/dio.dart';

class TeamRepository {
  TeamRepository(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> getTeam() async {
    final r = await _dio.get('/team');
    return Map<String, dynamic>.from(r.data['data'] as Map);
  }

  Future<void> invite(String email, String role) async {
    await _dio.post('/team/invites', data: {'email': email, 'role': role});
  }

  Future<void> accept(String token) async {
    await _dio.post('/team/invites/accept', data: {'token': token});
  }

  Future<void> setRole(String memberId, String role) async {
    await _dio.patch('/team/members/$memberId/role', data: {'role': role});
  }

  Future<void> remove(String memberId) async { await _dio.delete('/team/members/$memberId'); }
  Future<void> revoke(String inviteId) async { await _dio.delete('/team/invites/$inviteId'); }

  Future<List<Map<String, dynamic>>> getAudit() async {
    final r = await _dio.get('/team/audit', queryParameters: {'limit': 50});
    return (r.data['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
