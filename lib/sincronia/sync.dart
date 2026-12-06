import 'package:sqflite/sqflite.dart';

import '../dados/banco.dart';
import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';

const versaoProtocolo = 1;

/// Dados do QR code do anfitrião.
class ConviteQr {
  final String grupoId;
  final String nome;
  final String codigo;
  final List<String> ips;
  final int porta;

  ConviteQr({required this.grupoId, required this.nome, required this.codigo, required this.ips, required this.porta});

  Map<String, dynamic> toJson() => {'app': 'trailgrupo', 'v': versaoProtocolo, 'g': grupoId, 'n': nome, 'c': codigo, 'ips': ips, 'p': porta};

  static ConviteQr? deJson(Map<String, dynamic> j) {
    if (j['app'] != 'trailgrupo') return null;
    return ConviteQr(
      grupoId: j['g'] as String,
      nome: j['n'] as String,
      codigo: j['c'] as String,
      ips: [for (final i in (j['ips'] as List)) i as String],
      porta: (j['p'] as num).toInt(),
    );
  }
}

/// Regras de troca de dados entre celulares.
/// Cada linha tem id e "atualizado"; vale a versão mais recente.
class Sync {
  /// Tudo do grupo, para enviar. Meus detalhes (FC etc.) só saem se eu permitir.
  static Future<Map<String, List<Map<String, Object?>>>> pacote(String grupoId) async {
    final est = Estado.i;
    final out = <String, List<Map<String, Object?>>>{};
    for (final t in tabelasSync) {
      final rows = (await Banco.doGrupo(t, grupoId)).map((r) => Map<String, Object?>.from(r)).toList();
      if (t == 'atividade' && !(est.perfil?.detalhes ?? true)) {
        for (final r in rows) {
          if (r['membro_id'] == est.meuId) {
            r['fc_media'] = null;
            r['fc_max'] = null;
            r['calorias'] = null;
            r['cadencia'] = null;
          }
        }
      }
      out[t] = rows;
    }
    return out;
  }

  /// Mescla dados recebidos. [remetenteId] != null aplica as permissões do anfitrião:
  /// só organizadores mudam plano, objetivo e papéis/fatores.
  static Future<int> mesclar(Map<String, dynamic> dados, String grupoId, {String? remetenteId}) async {
    var org = remetenteId == null;
    if (remetenteId != null) {
      final r = await Banco.db.query('membro', where: 'id = ?', whereArgs: ['${grupoId}_$remetenteId']);
      if (r.isNotEmpty) org = Membro.fromMap(r.first).organiza;
    }
    var n = 0;
    await Banco.db.transaction((txn) async {
      for (final t in tabelasSync) {
        final linhas = dados[t];
        if (linhas is! List) continue;
        for (final l in linhas) {
          final r = Map<String, Object?>.from(l as Map);
          if (r['grupo_id'] != grupoId) continue;
          if (!org && (t == 'grupo' || t == 'objetivo' || t == 'plano' || t == 'sessao_base')) continue;
          if (!org && t == 'membro' && r['membro_id'] != remetenteId) continue;
          final ex = await txn.query(t, where: 'id = ?', whereArgs: [r['id']]);
          final novo = ((r['atualizado'] as num?) ?? 0).toInt();
          if (ex.isNotEmpty && novo <= ((ex.first['atualizado'] as num?) ?? 0).toInt()) continue;
          if (!org && t == 'membro' && ex.isNotEmpty) {
            r['fator'] = ex.first['fator'];
            r['papel'] = ex.first['papel'];
          }
          await txn.insert(t, r, conflictAlgorithm: ConflictAlgorithm.replace);
          n++;
        }
      }
    });
    return n;
  }

  /// Lado do anfitrião: recebe o pedido de um amigo e devolve o grupo atualizado.
  static Future<Map<String, dynamic>> atenderPedido(Map<String, dynamic> pedido) async {
    final est = Estado.i;
    final g = est.grupo!;
    if (pedido['v'] != versaoProtocolo) {
      return {'ok': false, 'erro': 'Versões diferentes do app. Atualizem os dois celulares.'};
    }
    if (pedido['c'] != g.codigo) {
      return {'ok': false, 'erro': 'Código do grupo inválido.'};
    }
    final eu = Map<String, dynamic>.from(pedido['membro'] as Map);
    final idAmigo = eu['id'] as String;
    final nomeAmigo = eu['nome'] as String;
    final existe = await Banco.db.query('membro', where: 'id = ?', whereArgs: ['${g.id}_$idAmigo']);
    var novoMembro = false;
    if (existe.isEmpty) {
      final nivel = eu['nivel'] as String;
      final m = Membro(
        id: idAmigo,
        grupoId: g.id,
        nome: nomeAmigo,
        nivel: nivel,
        fator: fatorDoNivel(nivel),
        papel: 'membro',
        detalhes: eu['detalhes'] == true,
        atualizado: agoraMs(),
      );
      await Banco.salvar('membro', m.toMap());
      await Banco.salvar(
        'historico',
        Historico(id: novoId(), grupoId: g.id, autorId: est.meuId, autorNome: est.perfil!.nome, descricao: '$nomeAmigo entrou no grupo', atualizado: agoraMs()).toMap(),
      );
      novoMembro = true;
    }
    final recebidos = await mesclar(Map<String, dynamic>.from(pedido['dados'] as Map), g.id, remetenteId: idAmigo);
    await est.carregar();
    return {
      'ok': true,
      'grupo': g.id,
      'nome': g.nome,
      'novo': novoMembro,
      'recebidos': recebidos,
      'dados': await pacote(g.id),
    };
  }

  /// Pedido que o celular do amigo envia.
  static Future<Map<String, dynamic>> montarPedido(ConviteQr c) async {
    final p = Estado.i.perfil!;
    return {
      'v': versaoProtocolo,
      'c': c.codigo,
      'membro': {'id': p.id, 'nome': p.nome, 'nivel': p.nivel, 'detalhes': p.detalhes},
      'dados': await pacote(c.grupoId),
    };
  }
}
