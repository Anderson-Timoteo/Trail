import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'dados/banco.dart';
import 'dados/modelos.dart';
import 'util/datas.dart';

const _uuid = Uuid();
String novoId() => _uuid.v4();

class ResumoExec {
  final double kmPlan, kmReal;
  final int dmPlan, dmReal, sessoes, feitas, parciais;
  final double execucao; // 0..1

  ResumoExec(this.kmPlan, this.kmReal, this.dmPlan, this.dmReal, this.sessoes, this.feitas, this.parciais, this.execucao);
}

class SemanaInfo {
  final int numero;
  final String fase;
  final DateTime inicio;
  final DateTime fim;
  SemanaInfo(this.numero, this.fase, this.inicio, this.fim);
}

/// Estado global do app (carregado do SQLite).
class Estado extends ChangeNotifier {
  Estado._();
  static final Estado i = Estado._();

  Perfil? perfil;
  Grupo? grupo;
  List<Grupo> meusGrupos = [];
  List<Membro> membros = [];
  Objetivo? objetivo;
  Plano? plano;
  List<SessaoBase> sessoes = [];
  Map<String, Ajuste> ajustes = {};
  List<Atividade> atividades = [];
  List<Historico> historico = [];
  List<Reacao> reacoes = [];

  final Map<String, Atividade> _atvPorSessao = {};
  final Map<String, int> _semanaDaData = {};
  List<SemanaInfo> semanas = [];

  String get meuId => perfil!.id;
  String get grupoId => grupo!.id;

  Membro? membro(String id) {
    for (final m in membros) {
      if (m.id == id) return m;
    }
    return null;
  }

  Membro? get eu => perfil == null ? null : membro(meuId);
  bool get organizo => eu?.organiza ?? false;
  bool get souDono => grupo != null && perfil != null && grupo!.organizadorId == meuId;

  Future<void> carregar() async {
    final pr = await Banco.db.query('perfil');
    perfil = pr.isEmpty ? null : Perfil.fromMap(pr.first);
    _limpar();
    if (perfil == null) {
      notifyListeners();
      return;
    }
    final ms = await Banco.db.query('membro', where: 'membro_id = ?', whereArgs: [meuId]);
    final ids = ms.map((m) => m['grupo_id'] as String).toSet();
    final todos = (await Banco.db.query('grupo')).map(Grupo.fromMap).toList();
    meusGrupos = todos.where((g) => ids.contains(g.id)).toList()..sort((a, b) => a.nome.compareTo(b.nome));
    final ativo = await Banco.meta('grupo_ativo');
    grupo = null;
    for (final g in meusGrupos) {
      if (g.id == ativo) grupo = g;
    }
    grupo ??= meusGrupos.isEmpty ? null : meusGrupos.first;
    if (grupo == null) {
      notifyListeners();
      return;
    }
    final gid = grupo!.id;
    membros = (await Banco.doGrupo('membro', gid)).map(Membro.fromMap).toList()
      ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));

    final ps = (await Banco.doGrupo('plano', gid)).map(Plano.fromMap).toList()
      ..sort((a, b) => b.atualizado.compareTo(a.atualizado));
    plano = ps.isEmpty ? null : ps.first;

    final os = (await Banco.doGrupo('objetivo', gid)).map(Objetivo.fromMap).toList()
      ..sort((a, b) => b.atualizado.compareTo(a.atualizado));
    objetivo = null;
    for (final o in os) {
      if (plano != null && o.id == plano!.objetivoId) objetivo = o;
    }
    objetivo ??= os.isEmpty ? null : os.first;

    if (plano != null) {
      sessoes = (await Banco.doGrupo('sessao_base', gid))
          .map(SessaoBase.fromMap)
          .where((s) => s.planoId == plano!.id && !s.removida)
          .toList()
        ..sort((a, b) => a.data.compareTo(b.data));
    }
    for (final a in (await Banco.doGrupo('ajuste', gid)).map(Ajuste.fromMap)) {
      if (!a.removida) ajustes[a.id] = a;
    }
    atividades = (await Banco.doGrupo('atividade', gid)).map(Atividade.fromMap).where((a) => !a.removida).toList()
      ..sort((a, b) {
        final c = b.data.compareTo(a.data);
        return c != 0 ? c : b.atualizado.compareTo(a.atualizado);
      });
    for (final a in atividades) {
      if (a.sessaoId == null) continue;
      final k = '${a.membroId}_${a.sessaoId}';
      final ex = _atvPorSessao[k];
      if (ex == null || a.atualizado > ex.atualizado) _atvPorSessao[k] = a;
    }
    historico = (await Banco.doGrupo('historico', gid)).map(Historico.fromMap).toList()
      ..sort((a, b) => b.atualizado.compareTo(a.atualizado));
    reacoes = (await Banco.doGrupo('reacao', gid)).map(Reacao.fromMap).where((r) => !r.removida).toList();

    // Semanas do plano
    final porSemana = <int, List<SessaoBase>>{};
    for (final s in sessoes) {
      _semanaDaData[s.data] = s.semana;
      porSemana.putIfAbsent(s.semana, () => []).add(s);
    }
    final nums = porSemana.keys.toList()..sort();
    semanas = [
      for (final n in nums)
        SemanaInfo(n, porSemana[n]!.first.fase, porSemana[n]!.first.dia, porSemana[n]!.last.dia),
    ];
    notifyListeners();
  }

  void _limpar() {
    grupo = null;
    meusGrupos = [];
    membros = [];
    objetivo = null;
    plano = null;
    sessoes = [];
    ajustes = {};
    atividades = [];
    historico = [];
    reacoes = [];
    _atvPorSessao.clear();
    _semanaDaData.clear();
    semanas = [];
  }

  // ---------- Consultas ----------

  SessaoBase? sessaoPorId(String id) {
    for (final s in sessoes) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<SessaoBase> sessoesDoDia(DateTime d) {
    final k = iso(d);
    return sessoes.where((s) => s.data == k).toList();
  }

  SemanaInfo? semanaDoDia(DateTime d) {
    for (final s in semanas) {
      if (!d.isBefore(s.inicio) && !d.isAfter(s.fim)) return s;
    }
    return null;
  }

  int? semanaDaData(String data) => _semanaDaData[data];

  SessaoEfetiva efetiva(SessaoBase b, String membroId) {
    final a = ajustes['${membroId}_${b.id}'];
    if (a != null) {
      return SessaoEfetiva(
        base: b,
        tipo: a.tipo,
        detalhe: a.detalhe,
        km: a.km,
        dmais: a.dmais,
        rpe: a.rpe,
        duracaoMin: a.duracaoMin,
        personalizada: true,
        aviso: b.atualizado > a.baseAtualizado,
      );
    }
    final f = b.categoria == 'corrida' ? (membro(membroId)?.fator ?? 1.0) : 1.0;
    return SessaoEfetiva(
      base: b,
      tipo: b.tipo,
      detalhe: b.detalhe,
      km: arred(b.km * f, 0.5),
      dmais: ((b.dmais * f) / 10).round() * 10,
      rpe: b.rpe,
      duracaoMin: b.duracaoMin == null ? null : (b.duracaoMin! * f).round(),
    );
  }

  Atividade? atividadeDa(String membroId, String sessaoId) => _atvPorSessao['${membroId}_$sessaoId'];

  /// Atividades sem sessão no plano atual (treinos extras).
  List<Atividade> extras(String membroId) {
    final ids = sessoes.map((s) => s.id).toSet();
    return atividades.where((a) => a.membroId == membroId && (a.sessaoId == null || !ids.contains(a.sessaoId))).toList();
  }

  int get avisosPendentes => sessoes.where((s) => efetiva(s, meuId).aviso).length;

  ResumoExec resumo(String membroId, {int? semana, DateTime? ate}) {
    double kmP = 0, kmR = 0, score = 0;
    int dmP = 0, dmR = 0, n = 0, feitas = 0, parciais = 0;
    for (final b in sessoes) {
      if (semana != null && b.semana != semana) continue;
      if (ate != null && b.dia.isAfter(ate)) continue;
      final e = efetiva(b, membroId);
      kmP += e.km;
      dmP += e.dmais;
      final a = atividadeDa(membroId, b.id);
      if (a != null && a.status != 'nao') {
        kmR += a.km ?? 0;
        dmR += a.dmais ?? 0;
      }
      if (b.categoria == 'descanso') continue;
      n++;
      if (a == null) continue;
      if (a.status == 'feito') {
        score += 1;
        feitas++;
      } else if (a.status == 'parcial') {
        parciais++;
        final km = a.km ?? 0;
        score += (e.km > 0 && km > 0) ? (km / e.km).clamp(0.0, 1.0).toDouble() : 0.5;
      }
    }
    for (final a in extras(membroId)) {
      if (a.status == 'nao') continue;
      if (ate != null && parseIso(a.data).isAfter(ate)) continue;
      if (semana != null && semanaDaData(a.data) != semana) continue;
      kmR += a.km ?? 0;
      dmR += a.dmais ?? 0;
    }
    return ResumoExec(kmP, kmR, dmP, dmR, n, feitas, parciais, n == 0 ? 0 : score / n);
  }

  int diasParaProva() {
    if (objetivo == null) return -1;
    return diasEntre(hoje(), parseIso(objetivo!.data));
  }

  // ---------- Ações ----------

  Future<void> _historico(String descricao) async {
    final h = Historico(
      id: novoId(),
      grupoId: grupoId,
      autorId: meuId,
      autorNome: perfil!.nome,
      descricao: descricao,
      atualizado: agoraMs(),
    );
    await Banco.salvar('historico', h.toMap());
  }

  Future<void> criarPerfil(Perfil p) async {
    await Banco.salvar('perfil', p.toMap());
    perfil = p;
    await criarGrupo('Grupo de ${p.nome}', recarregar: false);
    await carregar();
  }

  Future<void> salvarPerfil(Perfil p) async {
    await Banco.salvar('perfil', p.toMap());
    final rows = await Banco.db.query('membro', where: 'membro_id = ?', whereArgs: [p.id]);
    for (final r in rows) {
      final m = Membro.fromMap(r);
      m.nome = p.nome;
      if (m.nivel != p.nivel) {
        m.nivel = p.nivel;
        m.fator = fatorDoNivel(p.nivel);
      }
      m.detalhes = p.detalhes;
      m.atualizado = agoraMs();
      await Banco.salvar('membro', m.toMap());
    }
    await carregar();
  }

  Future<void> criarGrupo(String nome, {bool recarregar = true}) async {
    final p = perfil!;
    final g = Grupo(id: novoId(), nome: nome, organizadorId: p.id, codigo: novoId().substring(0, 8), atualizado: agoraMs());
    await Banco.salvar('grupo', g.toMap());
    final m = Membro(
      id: p.id,
      grupoId: g.id,
      nome: p.nome,
      nivel: p.nivel,
      fator: fatorDoNivel(p.nivel),
      papel: 'organizador',
      detalhes: p.detalhes,
      atualizado: agoraMs(),
    );
    await Banco.salvar('membro', m.toMap());
    await Banco.setMeta('grupo_ativo', g.id);
    if (recarregar) await carregar();
  }

  Future<void> trocarGrupo(String id) async {
    await Banco.setMeta('grupo_ativo', id);
    await carregar();
  }

  Future<void> renomearGrupo(String nome) async {
    final g = grupo!;
    g.nome = nome;
    g.atualizado = agoraMs();
    await Banco.salvar('grupo', g.toMap());
    await _historico('Grupo renomeado para "$nome"');
    await carregar();
  }

  /// Substitui o plano do grupo (o anterior fica guardado como removido).
  Future<void> definirPlano(Objetivo o, List<SessaoBase> novas, String origem, String planoId) async {
    final agora = agoraMs();
    await Banco.db.transaction((txn) async {
      for (final s in sessoes) {
        s.removida = true;
        s.atualizado = agora;
        await txn.insert('sessao_base', s.toMap(), conflictAlgorithm: _replace);
      }
      o.atualizado = agora;
      await txn.insert('objetivo', o.toMap(), conflictAlgorithm: _replace);
      final p = Plano(
        id: planoId,
        grupoId: grupoId,
        objetivoId: o.id,
        versao: (plano?.versao ?? 0) + 1,
        origem: origem,
        atualizado: agora,
      );
      await txn.insert('plano', p.toMap(), conflictAlgorithm: _replace);
      for (final s in novas) {
        s.atualizado = agora;
        await txn.insert('sessao_base', s.toMap(), conflictAlgorithm: _replace);
      }
    });
    await _historico('Novo plano (${origem == 'modelo' ? 'modelo' : 'gerado'}) para "${o.nome}" — ${novas.length} sessões');
    await carregar();
  }

  Future<void> salvarObjetivo(Objetivo o) async {
    o.atualizado = agoraMs();
    await Banco.salvar('objetivo', o.toMap());
    await carregar();
  }

  Future<void> _tocarPlano() async {
    final p = plano!;
    p.versao += 1;
    p.atualizado = agoraMs();
    await Banco.salvar('plano', p.toMap());
  }

  Future<void> editarBase(SessaoBase s, String descricao) async {
    s.atualizado = agoraMs();
    await Banco.salvar('sessao_base', s.toMap());
    await _tocarPlano();
    await _historico(descricao);
    await carregar();
  }

  Future<void> adicionarBase(SessaoBase s) async {
    s.atualizado = agoraMs();
    await Banco.salvar('sessao_base', s.toMap());
    await _tocarPlano();
    await _historico('Treino adicionado em ${fmtCurta(s.dia)}: ${s.tipo}');
    await carregar();
  }

  Future<void> removerBase(SessaoBase s) async {
    s.removida = true;
    s.atualizado = agoraMs();
    await Banco.salvar('sessao_base', s.toMap());
    await _tocarPlano();
    await _historico('Treino removido de ${fmtCurta(s.dia)}: ${s.tipo}');
    await carregar();
  }

  Future<void> personalizar(Ajuste a) async {
    a.atualizado = agoraMs();
    await Banco.salvar('ajuste', a.toMap());
    await carregar();
  }

  Future<void> voltarParaBase(SessaoBase b) async {
    final a = ajustes['${meuId}_${b.id}'];
    if (a == null) return;
    a.removida = true;
    a.atualizado = agoraMs();
    await Banco.salvar('ajuste', a.toMap());
    await carregar();
  }

  Future<void> manterMinhaVersao(SessaoBase b) async {
    final a = ajustes['${meuId}_${b.id}'];
    if (a == null) return;
    a.baseAtualizado = b.atualizado;
    a.atualizado = agoraMs();
    await Banco.salvar('ajuste', a.toMap());
    await carregar();
  }

  Future<void> salvarAtividade(Atividade a) async {
    a.atualizado = agoraMs();
    await Banco.salvar('atividade', a.toMap());
    await carregar();
  }

  Future<void> removerAtividade(Atividade a) async {
    a.removida = true;
    a.atualizado = agoraMs();
    await Banco.salvar('atividade', a.toMap());
    await carregar();
  }

  Future<void> alterarMembro(Membro m, {double? fator, String? papel}) async {
    final partes = <String>[];
    if (fator != null && fator != m.fator) {
      partes.add('volume de ${m.nome}: ${(m.fator * 100).round()}% → ${(fator * 100).round()}%');
      m.fator = fator;
    }
    if (papel != null && papel != m.papel) {
      partes.add('${m.nome} agora é ${papeis[papel]}');
      m.papel = papel;
    }
    if (partes.isEmpty) return;
    m.atualizado = agoraMs();
    await Banco.salvar('membro', m.toMap());
    await _historico(partes.join('; '));
    await carregar();
  }

  Future<void> transferirOrganizacao(Membro novo) async {
    final g = grupo!;
    g.organizadorId = novo.id;
    g.atualizado = agoraMs();
    await Banco.salvar('grupo', g.toMap());
    novo.papel = 'organizador';
    novo.atualizado = agoraMs();
    await Banco.salvar('membro', novo.toMap());
    final m = eu!;
    m.papel = 'coorganizador';
    m.atualizado = agoraMs();
    await Banco.salvar('membro', m.toMap());
    await _historico('Organização transferida para ${novo.nome}');
    await carregar();
  }

  Future<void> reagir(Atividade a, String emoji) async {
    Reacao? ex;
    for (final r in reacoes) {
      if (r.atividadeId == a.id && r.membroId == meuId) ex = r;
    }
    final r = Reacao(
      atividadeId: a.id,
      membroId: meuId,
      grupoId: grupoId,
      emoji: emoji,
      removida: ex != null && ex.emoji == emoji,
      atualizado: agoraMs(),
    );
    await Banco.salvar('reacao', r.toMap());
    await carregar();
  }
}

const _replace = ConflictAlgorithm.replace;
