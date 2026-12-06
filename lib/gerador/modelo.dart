import 'dart:convert';

import 'package:flutter/services.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';

/// Plano modelo vindo da planilha original (17 semanas, trail 21 km / 1.000 m D+).
/// As datas são recalculadas a partir da data da prova escolhida.
class PlanoModelo {
  final String nome;
  final double distancia;
  final int dmais;
  final String modalidade;
  final List<Map<String, dynamic>> sessoes;

  PlanoModelo(this.nome, this.distancia, this.dmais, this.modalidade, this.sessoes);

  static Future<PlanoModelo> carregar() async {
    final j = jsonDecode(await rootBundle.loadString('assets/plano_modelo_21k.json')) as Map<String, dynamic>;
    return PlanoModelo(
      j['nome'] as String,
      (j['distancia'] as num).toDouble(),
      (j['dmais'] as num).toInt(),
      j['modalidade'] as String,
      [for (final s in (j['sessoes'] as List)) Map<String, dynamic>.from(s as Map)],
    );
  }

  int get semanas => sessoes.map((s) => s['semana'] as int).reduce((a, b) => a > b ? a : b);

  List<SessaoBase> aplicar({required DateTime prova, required String grupoId, required String planoId, required String nomeProva}) {
    return [
      for (final s in sessoes)
        SessaoBase(
          id: novoId(),
          grupoId: grupoId,
          planoId: planoId,
          data: iso(somaDias(prova, (s['offset'] as num).toInt())),
          semana: (s['semana'] as num).toInt(),
          fase: s['fase'] as String,
          tipo: s['categoria'] == 'prova' ? 'PROVA - $nomeProva' : s['tipo'] as String,
          categoria: s['categoria'] as String,
          detalhe: s['detalhe'] as String,
          km: (s['km'] as num).toDouble(),
          dmais: (s['dmais'] as num).toInt(),
          rpe: (s['rpe'] as num?)?.toInt(),
          duracaoMin: s['categoria'] == 'academia'
              ? 45
              : ((s['km'] as num) > 0 ? ((s['km'] as num) * 8.5).round() : null),
          emGrupo: (s['tipo'] as String).contains('Longão') || s['categoria'] == 'prova',
          atualizado: 0,
        ),
    ];
  }
}
