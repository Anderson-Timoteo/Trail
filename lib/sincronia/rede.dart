import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'sync.dart';

const portaPadrao = 47820;

/// IPs deste celular na rede local (Wi-Fi ou roteador do celular).
Future<List<String>> ipsLocais() async {
  final out = <String>[];
  try {
    final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
    for (final i in ifs) {
      for (final a in i.addresses) {
        if (!a.isLoopback) out.add(a.address);
      }
    }
  } catch (_) {}
  int prioridade(String ip) {
    if (ip.startsWith('192.168.')) return 0;
    if (ip.startsWith('10.')) return 1;
    if (ip.startsWith('172.')) return 2;
    return 3;
  }

  out.sort((a, b) => prioridade(a).compareTo(prioridade(b)));
  return out;
}

/// Mini servidor que roda no celular do anfitrião enquanto a tela do QR está aberta.
class ServidorSync {
  HttpServer? _srv;
  final void Function(String) aoRegistrar;

  ServidorSync(this.aoRegistrar);

  int? get porta => _srv?.port;

  Future<int> iniciar() async {
    try {
      _srv = await HttpServer.bind(InternetAddress.anyIPv4, portaPadrao, shared: true);
    } catch (_) {
      _srv = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _srv!.listen(_atender, onError: (_) {});
    return _srv!.port;
  }

  Future<void> _atender(HttpRequest req) async {
    final res = req.response;
    try {
      if (req.method == 'GET' && req.uri.path == '/ping') {
        res.write('trailgrupo');
      } else if (req.method == 'POST' && req.uri.path == '/sync') {
        final corpo = await utf8.decoder.bind(req).join();
        final pedido = jsonDecode(corpo) as Map<String, dynamic>;
        final resp = await Sync.atenderPedido(pedido);
        res.headers.contentType = ContentType.json;
        res.add(utf8.encode(jsonEncode(resp)));
        if (resp['ok'] == true) {
          final nome = (pedido['membro'] as Map)['nome'];
          aoRegistrar(resp['novo'] == true ? '$nome entrou no grupo' : '$nome sincronizou (${resp['recebidos']} novidades)');
        } else {
          aoRegistrar('Pedido recusado: ${resp['erro']}');
        }
      } else {
        res.statusCode = HttpStatus.notFound;
      }
    } catch (e) {
      res.statusCode = HttpStatus.internalServerError;
      aoRegistrar('Erro ao sincronizar: $e');
    }
    await res.close();
  }

  Future<void> parar() async {
    await _srv?.close(force: true);
    _srv = null;
  }
}

class ErroSync implements Exception {
  final String msg;
  ErroSync(this.msg);
  @override
  String toString() => msg;
}

/// Lado do amigo: tenta cada IP do QR até conseguir.
Future<Map<String, dynamic>> enviarPedido(ConviteQr c, Map<String, dynamic> pedido) async {
  final corpo = utf8.encode(jsonEncode(pedido));
  Object? ultimoErro;
  for (final ip in c.ips) {
    try {
      final r = await http
          .post(Uri.parse('http://$ip:${c.porta}/sync'), headers: {'Content-Type': 'application/json'}, body: corpo)
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) {
        ultimoErro = 'resposta ${r.statusCode}';
        continue;
      }
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (j['ok'] != true) throw ErroSync((j['erro'] as String?) ?? 'Pedido recusado.');
      return j;
    } on ErroSync {
      rethrow;
    } on TimeoutException {
      ultimoErro = 'tempo esgotado';
    } catch (e) {
      ultimoErro = e;
    }
  }
  throw ErroSync(
    'Não consegui falar com o celular do anfitrião ($ultimoErro). Confirme que os dois estão na mesma rede Wi-Fi '
    '(ou no roteador do celular dele) e que a tela do QR continua aberta lá.',
  );
}
