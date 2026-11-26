import 'dart:convert';
import 'dart:io';
import 'package:proyecto_gimnasio/features/membership/data/models/membership_model.dart';
import 'package:proyecto_gimnasio/features/plan/data/models/plan_model.dart';

Future<void> main() async {
  final login = await HttpClient();
  // login
  final req = await login.postUrl(Uri.parse('http://localhost:3000/api/auth/login'));
  req.headers.contentType = ContentType.json;
  req.write(jsonEncode({'correo': 'admin@gimnasio.com', 'password': 'admin123'}));
  final res = await req.close();
  final loginBody = jsonDecode(await res.transform(utf8.decoder).join());
  final token = loginBody['data']['token'] as String;

  // clientes
  final cReq = await login.getUrl(Uri.parse('http://localhost:3000/api/clientes'));
  cReq.headers.set('Authorization', 'Bearer $token');
  final cRes = await cReq.close();
  final cBody = jsonDecode(await cRes.transform(utf8.decoder).join());
  final clientes = (cBody['data'] is Map ? cBody['data']['clientes'] : cBody['data']) as List;
  final cid = clientes.first['_id'] ?? clientes.first['id'];
  print('cliente: $cid');

  Future<Map<String, dynamic>> get(String path) async {
    final r = await login.getUrl(Uri.parse('http://localhost:3000$path'));
    r.headers.set('Authorization', 'Bearer $token');
    final s = await r.close();
    return jsonDecode(await s.transform(utf8.decoder).join()) as Map<String, dynamic>;
  }

  try {
    final sus = await get('/api/clientes/$cid/suscripciones');
    print('suscripciones keys: ${sus['data'].keys}');
    final data = sus['data'] as Map<String, dynamic>;
    final lista = (data['suscripciones'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MembershipModel.suscripcionFromJson)
        .toList();
    print('suscripciones parseadas: ${lista.length}');
    final mem = MembershipModel.membresiaFromJson(
        data['membresia'] as Map<String, dynamic>? ?? const {});
    print('membresia: ${mem.estado}');
  } catch (e, st) {
    print('ERROR suscripciones: $e\n$st');
  }

  try {
    final pagos = await get('/api/clientes/$cid/pagos');
    final data = pagos['data'];
    print('pagos data type: ${data.runtimeType}');
    if (data is List) {
      final lista = data
          .whereType<Map<String, dynamic>>()
          .map(MembershipModel.suscripcionFromJson)
          .toList();
      print('pagos parseados: ${lista.length}');
    }
  } catch (e, st) {
    print('ERROR pagos: $e\n$st');
  }

  try {
    final planes = await get('/api/planes');
    final data = planes['data'];
    print('planes data type: ${data.runtimeType}');
    if (data is List) {
      final lista = data.whereType<Map<String, dynamic>>().map(PlanModel.fromJson).toList();
      print('planes parseados: ${lista.length}');
    }
  } catch (e, st) {
    print('ERROR planes: $e\n$st');
  }
  login.close();
}
