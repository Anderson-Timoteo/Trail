import 'dart:convert';

import 'package:flutter/services.dart';

class TipoTreino {
  final String nome;
  final String categoria;
  final String descricao;
  const TipoTreino(this.nome, this.categoria, this.descricao);
}

class NivelRpe {
  final int rpe;
  final String nome;
  final String ref;
  const NivelRpe(this.rpe, this.nome, this.ref);
}

class Dica {
  final String titulo;
  final String texto;
  const Dica(this.titulo, this.texto);
}

/// Conteúdo de apoio: tipos de treino, escala RPE e dicas (vindos da planilha original).
class Biblioteca {
  static List<TipoTreino> tipos = [];
  static List<NivelRpe> rpe = [];
  static Map<String, List<Dica>> dicas = {};

  static const _extras = [
    TipoTreino('Corrida - Ritmo Leve', 'corrida', 'Corrida contínua confortável (Z2). Base aeróbia.'),
    TipoTreino('Corrida - Ativação Leve', 'corrida', 'Corrida curta com acelerações leves, para manter o corpo ativo no polimento.'),
    TipoTreino('Corrida - Ativação com Ritmo', 'corrida', 'Corrida curta com trechos curtos no ritmo de prova.'),
    TipoTreino('Corrida - Rodagem', 'corrida', 'Corrida contínua em ritmo confortável no asfalto.'),
    TipoTreino('Corrida - Fartlek', 'corrida', 'Variações livres de ritmo durante a corrida contínua.'),
    TipoTreino('Corrida - Intervalado', 'corrida', 'Tiros curtos em ritmo forte com recuperação. Velocidade e VO2.'),
    TipoTreino('Corrida - Intervalado Longo', 'corrida', 'Tiros de 1 a 2 km próximos do ritmo de prova.'),
    TipoTreino('Corrida - Ritmo de Prova', 'corrida', 'Trechos contínuos no ritmo-alvo da prova.'),
    TipoTreino('Corrida - Educativos', 'corrida', 'Rodagem leve + exercícios de técnica de corrida.'),
    TipoTreino('Corrida - Longão', 'corrida', 'Corrida mais longa da semana no asfalto.'),
    TipoTreino('Academia - Mobilidade e Estabilidade', 'academia', 'Mobilidade e estabilidade leve, para manutenção.'),
  ];

  static Future<void> carregar() async {
    final j = jsonDecode(await rootBundle.loadString('assets/biblioteca.json')) as Map<String, dynamic>;
    final vistos = <String>{};
    tipos = [];
    for (final l in (j['legenda'] as List)) {
      final nome = l['tipo'] as String;
      vistos.add(nome);
      tipos.add(TipoTreino(nome, categoriaDoTipo(nome), l['descricao'] as String));
    }
    for (final t in _extras) {
      if (!vistos.contains(t.nome)) tipos.add(t);
    }
    rpe = [for (final r in (j['rpe'] as List)) NivelRpe((r['rpe'] as num).toInt(), r['nome'] as String, r['ref'] as String)];
    dicas = {
      for (final e in (j['dicas'] as Map<String, dynamic>).entries)
        e.key: [for (final d in (e.value as List)) Dica(d['t'] as String, d['d'] as String)],
    };
  }

  static String descricaoRpe(int? v) {
    if (v == null) return '';
    for (final r in rpe) {
      if (r.rpe == v) return '${r.nome} — ${r.ref}';
    }
    return '';
  }

  static String? descricaoTipo(String nome) {
    for (final t in tipos) {
      if (nome.startsWith(t.nome)) return t.descricao;
    }
    return null;
  }
}

String categoriaDoTipo(String tipo) {
  final t = tipo.toLowerCase();
  if (t.startsWith('academia')) return 'academia';
  if (t.startsWith('descanso')) return 'descanso';
  if (t.startsWith('prova')) return 'prova';
  return 'corrida';
}
