import 'dart:math';

import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';
import 'registrar.dart';

class TelaProgresso extends StatefulWidget {
  const TelaProgresso({super.key});

  @override
  State<TelaProgresso> createState() => _TelaProgressoState();
}

class _TelaProgressoState extends State<TelaProgresso> {
  String? _membro;
  bool _dmais = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    if (_membro == null || est.membro(_membro!) == null) _membro = est.meuId;
    final mid = _membro!;
    final m = est.membro(mid);
    final h = hoje();
    final ateHoje = est.resumo(mid, ate: h);
    final ciclo = est.resumo(mid);
    final souEu = mid == est.meuId;
    final ativs = est.atividades.where((a) => a.membroId == mid).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progresso', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (est.membros.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DropdownButton<String>(
                value: mid,
                underline: const SizedBox(),
                items: [
                  for (final x in est.membros)
                    DropdownMenuItem(value: x.id, child: Text(x.id == est.meuId ? 'Eu' : x.nome)),
                ],
                onChanged: (v) => setState(() => _membro = v),
              ),
            ),
        ],
      ),
      body: est.plano == null
          ? const Center(child: Text('Sem plano ainda.', style: TextStyle(color: Cores.textoSuave)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                if (!souEu && m != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('${m.nome} · ${nomesNivel[m.nivel] ?? m.nivel} · volume ${(m.fator * 100).round()}%',
                        style: const TextStyle(color: Cores.textoSuave)),
                  ),
                Cartao(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Execução até hoje', style: TextStyle(color: Cores.textoSuave, fontSize: 12)),
                      Text('${(ateHoje.execucao * 100).round()}%',
                          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Cores.ciano)),
                      Barra(ateHoje.execucao, altura: 10),
                      const SizedBox(height: 8),
                      Text(
                        '${ateHoje.feitas} feitos · ${ateHoje.parciais} parciais · '
                        '${max(0, ateHoje.sessoes - ateHoje.feitas - ateHoje.parciais)} não feitos de ${ateHoje.sessoes} treinos (sem contar descanso)',
                        style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: Cartao(
                      child: Kpi('Km até hoje', '${fmtNum(ateHoje.kmReal)} / ${fmtNum(ateHoje.kmPlan)}',
                          sub: 'Ciclo: ${fmtNum(ciclo.kmPlan)} km'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Cartao(
                      child: Kpi('D+ até hoje (m)', '${ateHoje.dmReal} / ${ateHoje.dmPlan}', sub: 'Ciclo: ${ciclo.dmPlan} m'),
                    ),
                  ),
                ]),
                Titulo(
                  'Por semana',
                  acao: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: const [ButtonSegment(value: false, label: Text('Km')), ButtonSegment(value: true, label: Text('D+'))],
                    selected: {_dmais},
                    onSelectionChanged: (s) => setState(() => _dmais = s.first),
                  ),
                ),
                Cartao(child: _Grafico(membroId: mid, dmais: _dmais)),
                const SizedBox(height: 10),
                Cartao(padding: const EdgeInsets.symmetric(vertical: 8), child: _TabelaSemanas(membroId: mid)),
                const Titulo('Histórico de treinos'),
                if (ativs.isEmpty) const Text('Nenhum treino registrado ainda.', style: TextStyle(color: Cores.textoSuave)),
                for (final a in ativs.take(60)) _LinhaAtividade(a: a, podeEditar: souEu),
              ],
            ),
    );
  }
}

class _Grafico extends StatelessWidget {
  final String membroId;
  final bool dmais;
  const _Grafico({required this.membroId, required this.dmais});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final dados = [
      for (final s in est.semanas) (s, est.resumo(membroId, semana: s.numero)),
    ];
    double maxV = 1;
    for (final (_, r) in dados) {
      maxV = max(maxV, dmais ? max(r.dmPlan, r.dmReal).toDouble() : max(r.kmPlan, r.kmReal));
    }
    final semAtual = est.semanaDoDia(hoje())?.numero;
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (s, r) in dados)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Container(
                            height: max(2.0, 140 * (dmais ? r.dmPlan : r.kmPlan) / maxV),
                            decoration: BoxDecoration(
                              color: s.numero == semAtual ? Cores.petroleo : Cores.ardosia,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: max(0.0, 140 * (dmais ? r.dmReal : r.kmReal) / maxV),
                            decoration: const BoxDecoration(
                              color: Cores.ciano,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 10, height: 10, color: Cores.ardosia),
          const Text('  Planejado     ', style: TextStyle(fontSize: 12, color: Cores.textoSuave)),
          Container(width: 10, height: 10, color: Cores.ciano),
          const Text('  Realizado', style: TextStyle(fontSize: 12, color: Cores.textoSuave)),
        ]),
      ],
    );
  }
}

class _TabelaSemanas extends StatelessWidget {
  final String membroId;
  const _TabelaSemanas({required this.membroId});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final h = hoje();
    const cab = TextStyle(color: Cores.textoSuave, fontSize: 11, fontWeight: FontWeight.w700);
    Widget cel(String t, {TextStyle? st, TextAlign al = TextAlign.right}) =>
        Padding(padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4), child: Text(t, style: st, textAlign: al));
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(0.6),
        1: FlexColumnWidth(1.6),
        2: FlexColumnWidth(1.3),
        3: FlexColumnWidth(1.4),
        4: FlexColumnWidth(0.8),
      },
      children: [
        TableRow(children: [
          cel('Sem', st: cab, al: TextAlign.left),
          cel('Fase', st: cab, al: TextAlign.left),
          cel('Km R/P', st: cab),
          cel('D+ R/P', st: cab),
          cel('%', st: cab),
        ]),
        for (final s in est.semanas)
          () {
            final r = est.resumo(membroId, semana: s.numero);
            final futura = s.inicio.isAfter(h);
            final st = TextStyle(fontSize: 12, color: futura ? Cores.textoSuave : Cores.texto);
            return TableRow(children: [
              cel('${s.numero}', st: st, al: TextAlign.left),
              cel(s.fase, st: st, al: TextAlign.left),
              cel('${fmtNum(r.kmReal)}/${fmtNum(r.kmPlan)}', st: st),
              cel('${r.dmReal}/${r.dmPlan}', st: st),
              cel(futura ? '–' : '${(r.execucao * 100).round()}%',
                  st: st.copyWith(color: futura ? Cores.textoSuave : Cores.ciano, fontWeight: FontWeight.w700)),
            ]);
          }(),
      ],
    );
  }
}

class _LinhaAtividade extends StatelessWidget {
  final Atividade a;
  final bool podeEditar;
  const _LinhaAtividade({required this.a, required this.podeEditar});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final s = a.sessaoId == null ? null : est.sessaoPorId(a.sessaoId!);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(iconeStatus(a.status), color: Cores.status(a.status)),
      title: Text(a.tipo.isEmpty ? 'Treino' : a.tipo.replaceFirst('Corrida - ', ''), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${fmtCurta(parseIso(a.data))}  ·  ${resumoNumeros(km: a.km, dmais: a.dmais)}${a.duracaoSeg == null ? '' : '  ·  ${fmtDuracao(a.duracaoSeg)}'}'
        '${s == null ? '  ·  extra' : ''}',
        style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
      ),
      onTap: () {
        if (s != null) {
          abrirSessao(context, s, membroId: a.membroId);
        } else if (podeEditar) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => TelaRegistrar(atividade: a)));
        }
      },
    );
  }
}
