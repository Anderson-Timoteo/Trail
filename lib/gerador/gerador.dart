import 'dart:math';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';

class ErroGerador implements Exception {
  final String msg;
  ErroGerador(this.msg);
  @override
  String toString() => msg;
}

/// Gera o plano-base do grupo por regras (sem IA).
/// O volume gerado é o de referência (nível intermediário); cada membro recebe o seu fator.
class Gerador {
  static DateTime inicioPadrao() {
    final h = hoje();
    return h.weekday <= 3 ? segundaDa(h) : somaDias(segundaDa(h), 7);
  }

  static List<SessaoBase> gerar({
    required Objetivo obj,
    required Perfil perfil,
    required String grupoId,
    required String planoId,
    DateTime? inicio,
  }) {
    final prova = parseIso(obj.data);
    var ini = segundaDa(inicio ?? inicioPadrao());
    final semProva = segundaDa(prova);
    var n = diasEntre(ini, semProva) ~/ 7 + 1;
    if (n > 40) {
      ini = somaDias(semProva, -39 * 7);
      n = 40;
    }
    if (n < 3) {
      throw ErroGerador('A prova precisa estar a pelo menos 3 semanas de distância para gerar um plano.');
    }

    final trail = obj.modalidade == 'trail';
    final dist = obj.distancia <= 0 ? 10.0 : obj.distancia;
    var mPorKm = obj.dmais / dist;
    if (!trail) mPorKm = min(mPorKm, 10.0);
    final ritmo = trail ? 7.5 + mPorKm / 20 : 6.0; // min/km estimado

    final fases = _fases(n);

    // ---- volumes semanais e longão ----
    final volIni = max(perfil.kmSemana, 8.0);
    var volPico = dist * (trail ? 1.7 : 2.0);
    volPico = min(max(volPico, volIni), max(volIni * 2.2, volIni));
    volPico = min(volPico, max(120.0, volIni));
    final longIni = max(perfil.longaoKm, 4.0);
    double longPico;
    if (trail) {
      longPico = dist <= 25 ? dist * 0.9 : (dist <= 50 ? max(dist * 0.65, 22.0) : min(dist * 0.5, 50.0));
    } else {
      longPico = dist <= 10 ? dist * 1.1 : (dist <= 21.1 ? dist * 0.9 : min(dist * 0.75, 32.0));
    }
    longPico = max(longPico, longIni);

    final construcao = <int>[];
    for (var w = 0; w < n; w++) {
      if (!_eRecuperacao(fases[w]) && !fases[w].startsWith('Taper')) construcao.add(w);
    }
    final vol = List<double>.filled(n, volIni);
    final lon = List<double>.filled(n, longIni);
    var ultVol = volIni / 1.1, ultLon = longIni / 1.12;
    for (var w = 0; w < n; w++) {
      final f = fases[w];
      if (f.startsWith('Taper')) {
        vol[w] = ultVol * (f == 'Taper' ? 0.6 : 0.35);
        lon[w] = ultLon * 0.6;
      } else if (_eRecuperacao(f)) {
        vol[w] = ultVol * 0.7;
        lon[w] = ultLon * 0.7;
      } else {
        final k = construcao.indexOf(w);
        final t = construcao.length <= 1 ? 1.0 : k / (construcao.length - 1);
        var v = volIni * pow(volPico / volIni, t);
        var l = longIni * pow(longPico / longIni, t);
        v = min(v, ultVol * 1.1);
        l = min(l, ultLon * 1.12);
        if (f.startsWith('Retomada')) {
          v *= 0.9;
          l *= 0.9;
        }
        vol[w] = v;
        lon[w] = l;
        ultVol = v;
        ultLon = l;
      }
    }

    // ---- dias da semana ----
    var dias = perfil.dias.toSet().toList()..sort();
    if (dias.isEmpty) dias = [2, 4, 6, 7];
    final diaLongao = dias.contains(perfil.diaLongao) ? perfil.diaLongao : dias.last;
    final outros = dias.where((d) => d != diaLongao).toList();
    final academia = outros.length >= 4 ? [outros[1], outros[3]] : (outros.length == 3 ? [outros[1]] : <int>[]);
    final corridas = outros.where((d) => !academia.contains(d)).toList();

    final sessoes = <SessaoBase>[];
    final idxFase = <String, int>{};

    SessaoBase nova(DateTime d, int w, String tipo, double km, int dm, int? rpe, String det, {bool emGrupo = false}) {
      final cat = tipo.startsWith('Academia')
          ? 'academia'
          : tipo.startsWith('Descanso')
              ? 'descanso'
              : tipo.startsWith('PROVA')
                  ? 'prova'
                  : 'corrida';
      int? dur;
      if (cat == 'academia') dur = 45;
      if (cat == 'corrida' || cat == 'prova') {
        dur = (km * ritmo * (tipo.contains('Regenerativa') ? 1.1 : 1.0)).round();
      }
      return SessaoBase(
        id: novoId(),
        grupoId: grupoId,
        planoId: planoId,
        data: iso(d),
        semana: w + 1,
        fase: fases[w],
        tipo: tipo,
        categoria: cat,
        detalhe: det,
        km: cat == 'corrida' || cat == 'prova' ? km : 0,
        dmais: dm,
        rpe: rpe,
        duracaoMin: dur,
        emGrupo: emGrupo,
        atualizado: 0,
      );
    }

    for (var w = 0; w < n; w++) {
      final f = fases[w];
      final semanaProva = w == n - 1;
      final pos = idxFase[f] ?? 0;
      idxFase[f] = pos + 1;
      final tiposCorrida = semanaProva ? _taperProva : _tiposDaFase(f, trail);
      final longaoHoje = !semanaProva;
      final volCorridas = max(0.0, vol[w] - (longaoHoje ? lon[w] : 0));

      // pesos para dividir o volume entre as corridas da semana
      final tiposSemana = <int, String>{};
      for (var i = 0; i < corridas.length; i++) {
        tiposSemana[corridas[i]] = tiposCorrida[i % tiposCorrida.length];
      }
      double somaPesos = 0;
      for (final t in tiposSemana.values) {
        somaPesos += _peso(t);
      }

      var iAcad = 0;
      for (var wd = 1; wd <= 7; wd++) {
        final d = somaDias(ini, w * 7 + wd - 1);
        if (d.isAfter(prova)) continue;
        if (iso(d) == iso(prova)) {
          sessoes.add(nova(d, w, 'PROVA - ${obj.nome}', dist, obj.dmais, 9,
              'Dia da prova! Largada em esforço confortável (RPE 5-6). Subidas por esforço, caminhando nas mais íngremes. '
              'Carboidrato a cada 40-45 min e hidratação regular desde o início. Atenção redobrada na técnica nos km finais.',
              emGrupo: true));
          continue;
        }
        if (semanaProva && iso(d) == iso(somaDias(prova, -1))) {
          sessoes.add(nova(d, w, 'Corrida - Shakeout Pré-prova', 3, 20, 3,
              '20 min de trote bem leve + 3 acelerações curtas e soltas. Separar equipamento e nutrição da prova. RPE 3.'));
          continue;
        }
        if (wd == diaLongao && longaoHoje) {
          final simula = f == 'Específico' && pos.isOdd;
          final km = arred(lon[w], 0.5);
          final dm = _dmais(simula ? 'Simulação' : 'Longão', km, mPorKm, f);
          final tipo = simula
              ? 'Corrida - Simulação de Prova'
              : (trail ? 'Corrida - Longão Trilha' : 'Corrida - Longão');
          sessoes.add(nova(d, w, tipo, km, dm, simula ? 7 : 6, _detalhe(tipo, km, dm, pos, trail), emGrupo: true));
          continue;
        }
        if (tiposSemana.containsKey(wd)) {
          final tipo = tiposSemana[wd]!;
          final km = max(3.0, arred(volCorridas * _peso(tipo) / (somaPesos == 0 ? 1 : somaPesos), 0.5));
          final dm = _dmais(tipo, km, mPorKm, f);
          sessoes.add(nova(d, w, tipo, km, dm, _rpe(tipo), _detalhe(tipo, km, dm, pos, trail)));
          continue;
        }
        if (academia.contains(wd) && !(semanaProva && diasEntre(d, prova) <= 2)) {
          final leve = _eRecuperacao(f) || f.startsWith('Taper') || f.startsWith('Retomada');
          final tipo = semanaProva
              ? 'Academia - Mobilidade e Estabilidade'
              : (iAcad.isEven ? 'Academia - Fortalecimento Inferiores' : 'Academia - Estabilidade de Tornozelo/Propriocepção');
          iAcad++;
          sessoes.add(nova(d, w, leve && !semanaProva ? '$tipo (leve)' : tipo, 0, 0, leve ? 4 : 5, _detalheAcademia(tipo, leve, pos)));
          continue;
        }
        sessoes.add(nova(d, w, 'Descanso', 0, 0, null, 'Descanso total. Priorizar sono, hidratação e alimentação para recuperação.'));
      }
    }
    return sessoes;
  }

  static bool _eRecuperacao(String f) => f == 'Recuperação';

  static List<String> _fases(int n) {
    final f = List<String>.filled(n, 'Base');
    f[n - 1] = 'Taper / Prova';
    var fimPre = n - 1;
    if (n >= 8) {
      f[n - 2] = 'Taper';
      fimPre = n - 2;
    }
    var ini = 0;
    if (n >= 10) {
      f[0] = 'Retomada / Adaptação';
      ini = 1;
    }
    final r = fimPre - ini;
    final base = (r * 0.35).round();
    final esp = (r * 0.25).round();
    for (var k = 0; k < r; k++) {
      f[ini + k] = k < base ? 'Base' : (k < r - esp ? 'Construção' : 'Específico');
    }
    for (var k = 3; k < fimPre - 1; k += 4) {
      f[k] = 'Recuperação';
    }
    return f;
  }

  static const _taperProva = ['Corrida - Ativação Leve', 'Corrida - Ativação com Ritmo', 'Corrida - Regenerativa'];

  static List<String> _tiposDaFase(String f, bool trail) {
    if (trail) {
      if (f.startsWith('Retomada')) return ['Corrida - Ritmo Leve', 'Corrida - Regenerativa', 'Corrida - Terreno Técnico'];
      if (f == 'Base') return ['Corrida - Subidas Curtas', 'Corrida - Ritmo Leve', 'Corrida - Terreno Técnico', 'Corrida - Regenerativa'];
      if (f == 'Construção') return ['Corrida - Subidas Médias', 'Corrida - Ritmo/Tempo Run', 'Corrida - Transição', 'Corrida - Regenerativa'];
      if (f == 'Específico') return ['Corrida - Subidas Longas', 'Corrida - Descidas Técnicas', 'Corrida - Transição', 'Corrida - Regenerativa'];
      if (f == 'Recuperação') return ['Corrida - Regenerativa', 'Corrida - Ritmo Leve', 'Corrida - Terreno Técnico'];
      return ['Corrida - Ativação Leve', 'Corrida - Regenerativa', 'Corrida - Ativação com Ritmo'];
    }
    if (f.startsWith('Retomada')) return ['Corrida - Rodagem', 'Corrida - Regenerativa', 'Corrida - Educativos'];
    if (f == 'Base') return ['Corrida - Fartlek', 'Corrida - Rodagem', 'Corrida - Educativos', 'Corrida - Regenerativa'];
    if (f == 'Construção') return ['Corrida - Intervalado', 'Corrida - Ritmo/Tempo Run', 'Corrida - Rodagem', 'Corrida - Regenerativa'];
    if (f == 'Específico') return ['Corrida - Intervalado Longo', 'Corrida - Ritmo de Prova', 'Corrida - Rodagem', 'Corrida - Regenerativa'];
    if (f == 'Recuperação') return ['Corrida - Regenerativa', 'Corrida - Rodagem', 'Corrida - Educativos'];
    return ['Corrida - Ativação Leve', 'Corrida - Regenerativa', 'Corrida - Ativação com Ritmo'];
  }

  static double _peso(String t) {
    if (t.contains('Regenerativa') || t.contains('Ativação') || t.contains('Educativos')) return 0.7;
    if (t.contains('Rodagem') || t.contains('Ritmo Leve')) return 1.2;
    return 1.0;
  }

  static int _rpe(String t) {
    if (t.contains('Regenerativa')) return 3;
    if (t.contains('Ativação Leve') || t.contains('Educativos')) return 4;
    if (t.contains('Ritmo Leve') || t.contains('Rodagem') || t.contains('Terreno')) return 5;
    if (t.contains('Descidas') || t.contains('Fartlek') || t.contains('Ativação com Ritmo')) return 6;
    if (t.contains('Tempo') || t.contains('Transição') || t.contains('Longas') || t.contains('Ritmo de Prova')) return 7;
    return 8; // subidas curtas/médias, intervalados
  }

  static int _dmais(String t, double km, double mPorKm, String fase) {
    double f;
    if (t == 'Longão' || t == 'Simulação') {
      f = switch (fase) {
        'Específico' => 1.0,
        'Construção' => 0.8,
        'Base' => 0.6,
        'Retomada / Adaptação' => 0.4,
        _ => 0.6,
      };
      if (t == 'Simulação') f = 1.0;
    } else if (t.contains('Subidas')) {
      f = 1.3;
    } else if (t.contains('Descidas') || t.contains('Transição')) {
      f = 1.0;
    } else if (t.contains('Terreno') || t.contains('Tempo')) {
      f = 0.5;
    } else if (t.contains('Ritmo Leve') || t.contains('Rodagem') || t.contains('Fartlek')) {
      f = 0.4;
    } else {
      f = 0.2;
    }
    return ((km * mPorKm * f) / 10).round() * 10;
  }

  static String _detalhe(String t, double km, int dm, int pos, bool trail) {
    final k = fmtNum(km);
    final r = pos; // progressão dentro da fase
    if (t.contains('Longão')) {
      return trail
          ? '$k km em trilha, D+ aproximado $dm m, ritmo confortável (Z2). Praticar alimentação a cada 40-45 min. RPE 6.'
          : '$k km em ritmo confortável (Z2), constante do início ao fim. Praticar hidratação. RPE 6.';
    }
    if (t.contains('Simulação')) {
      return '$k km simulando a prova: terreno parecido, mesmo equipamento, nutrição e hidratação. '
          'Subidas por esforço (RPE 7-8), descidas controladas. RPE 7.';
    }
    if (t.contains('Subidas Curtas')) {
      return 'Aquecimento 15 min trote leve + ${6 + min(r, 4)}x20s subida forte (RPE 8) com volta trotando + '
          'desaquecimento 10 min. Foco: potência e técnica de subida.';
    }
    if (t.contains('Subidas Médias')) {
      return 'Aquecimento 15 min + ${5 + min(r, 4)}x1 min subida forte (RPE 8) com volta trotando em recuperação completa + '
          'desaquecimento 10 min.';
    }
    if (t.contains('Subidas Longas')) {
      return 'Aquecimento 15 min + ${3 + min(r, 3)}x4 min subida sustentada (RPE 7), descendo trotando + desaquecimento 10 min. '
          'Cadência constante; caminhar forte se ficar muito íngreme.';
    }
    if (t.contains('Descidas Técnicas')) {
      return 'Aquecimento 15 min + ${4 + min(r, 3)}x2 min de descida controlada: tronco levemente à frente, passadas curtas '
          'e rápidas, olhar à frente. Subir caminhando. RPE 6.';
    }
    if (t.contains('Transição')) {
      return 'Aquecimento 15 min + ${3 + min(r, 2)}x(4 min subida RPE 7 + 4 min plano/descida forte RPE 7) com 2 min de '
          'trote entre blocos + desaquecimento 10 min.';
    }
    if (t.contains('Tempo')) {
      return 'Aquecimento 10 min + ${20 + min(r, 4) * 5} min contínuos em ritmo moderado-forte (Z3, conversa difícil) + '
          'desaquecimento 10 min. RPE 7.';
    }
    if (t.contains('Terreno Técnico')) {
      return '$k km em trilha com raízes e pedras, ritmo fácil, atenção ao solo e passadas curtas. RPE 5.';
    }
    if (t.contains('Ritmo Leve') || t.contains('Rodagem')) {
      return '$k km contínuos em ritmo confortável (Z2), conversando. RPE 5.';
    }
    if (t.contains('Regenerativa')) {
      return '$k km de trote muito leve em terreno plano + 2x15 m de skipping. RPE 3.';
    }
    if (t.contains('Fartlek')) {
      return '$k km com ${6 + min(r, 4)} variações de 1 min forte / 1 min leve no meio do percurso. RPE 6.';
    }
    if (t.contains('Intervalado Longo')) {
      return 'Aquecimento 15 min + ${3 + min(r, 2)}x1,5 km no ritmo de prova (ou levemente mais rápido) com 3 min de trote + '
          'desaquecimento 10 min. RPE 7-8.';
    }
    if (t.contains('Intervalado')) {
      return 'Aquecimento 15 min + ${6 + min(r, 4)}x400 m forte (RPE 8) com 200 m trotando + desaquecimento 10 min.';
    }
    if (t.contains('Ritmo de Prova')) {
      return 'Aquecimento 10 min + ${15 + min(r, 3) * 5} min no ritmo-alvo da prova + desaquecimento 10 min. RPE 7.';
    }
    if (t.contains('Educativos')) {
      return '$k km leves + educativos: skipping, anfersen, dribling e 4 acelerações de 80 m. RPE 4.';
    }
    if (t.contains('Ativação com Ritmo')) {
      return '$k km leves com 3x2 min no ritmo/esforço de prova no meio. RPE 6.';
    }
    if (t.contains('Ativação')) {
      return '$k km bem leves + 4 acelerações curtas de 15 s. Manter o corpo ativo sem gerar fadiga. RPE 4.';
    }
    return '$k km em ritmo confortável.';
  }

  static String _detalheAcademia(String tipo, bool leve, int pos) {
    final s = leve ? 2 : 3;
    if (tipo.contains('Mobilidade')) {
      return 'Mobilidade de tornozelo e quadril, equilíbrio unipodal 2x30 s/perna, core básico 2x30 s. Bem leve. RPE 3.';
    }
    if (tipo.contains('Estabilidade')) {
      final prog = ['piso estável', 'olhos fechados', 'superfície instável (almofada)', 'com perturbação de braço'][min(pos, 3)];
      return 'Equilíbrio unipodal ($prog) ${s}x30 s/perna, panturrilha unipodal excêntrica ${s}x12/perna, '
          'dorsiflexão com elástico ${s}x15, core antirrotação ${s}x12/lado. RPE ${leve ? 4 : 5}.';
    }
    return 'Agachamento ${s}x12, afundo ${s}x10/perna, ponte glútea unilateral ${s}x12/perna, panturrilha unipodal '
        '${s}x15/perna, prancha ${s}x40 s. ${leve ? 'Volume reduzido. ' : ''}RPE ${leve ? 4 : 6}.';
  }
}
