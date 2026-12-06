import 'package:flutter/material.dart';

import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';
import 'editar_sessao.dart';

class TelaCalendario extends StatefulWidget {
  const TelaCalendario({super.key});

  @override
  State<TelaCalendario> createState() => _TelaCalendarioState();
}

class _TelaCalendarioState extends State<TelaCalendario> {
  bool _mes = false;
  DateTime? _ref;
  DateTime _sel = hoje();

  DateTime _refInicial() {
    final est = Estado.i;
    final h = hoje();
    if (est.sessoes.isEmpty) return h;
    final ini = est.sessoes.first.dia, fim = est.sessoes.last.dia;
    if (h.isBefore(ini)) return ini;
    if (h.isAfter(fim)) return fim;
    return h;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    _ref ??= _refInicial();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendário', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [ButtonSegment(value: false, label: Text('Semana')), ButtonSegment(value: true, label: Text('Mês'))],
              selected: {_mes},
              onSelectionChanged: (s) => setState(() => _mes = s.first),
            ),
          ),
        ],
      ),
      floatingActionButton: est.organizo && est.plano != null
          ? FloatingActionButton(
              tooltip: 'Adicionar treino ao plano do grupo',
              backgroundColor: Cores.petroleo,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => TelaEditarSessao.nova(data: _mes ? _sel : _ref!)),
              ),
              child: const Icon(Icons.add),
            )
          : null,
      body: est.plano == null
          ? const Center(child: Text('Sem plano ainda.', style: TextStyle(color: Cores.textoSuave)))
          : (_mes ? _visaoMes(context) : _visaoSemana(context)),
    );
  }

  Widget _navegador(String titulo, String? sub, VoidCallback ant, VoidCallback prox) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        children: [
          IconButton(onPressed: ant, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Column(children: [
              Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              if (sub != null) Text(sub, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
            ]),
          ),
          IconButton(onPressed: prox, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }

  Widget _visaoSemana(BuildContext context) {
    final est = Estado.i;
    final seg = segundaDa(_ref!);
    final dom = somaDias(seg, 6);
    final info = est.semanaDoDia(seg) ?? est.semanaDoDia(dom);
    final r = info == null ? null : est.resumo(est.meuId, semana: info.numero);
    return Column(
      children: [
        _navegador(
          '${fmtCurta(seg)} – ${fmtCurta(dom)}',
          info == null ? null : 'Semana ${info.numero} · ${info.fase}${r == null ? '' : ' · ${(r.execucao * 100).round()}% feito'}',
          () => setState(() => _ref = somaDias(seg, -7)),
          () => setState(() => _ref = somaDias(seg, 7)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              for (var i = 0; i < 7; i++) ..._dia(context, somaDias(seg, i)),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _dia(BuildContext context, DateTime d) {
    final est = Estado.i;
    final ss = est.sessoesDoDia(d);
    final eHoje = iso(d) == iso(hoje());
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(
          '${diasSemana[d.weekday - 1]} ${fmtCurta(d)}${eHoje ? '  •  hoje' : ''}',
          style: TextStyle(color: eHoje ? Cores.ciano : Cores.textoSuave, fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      if (ss.isEmpty)
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 4),
          child: Text('—', style: TextStyle(color: Cores.descanso)),
        ),
      for (final s in ss) ...[CartaoSessao(base: s, mostrarData: false), const SizedBox(height: 6)],
    ];
  }

  Widget _visaoMes(BuildContext context) {
    final est = Estado.i;
    final ref = _ref!;
    final primeiro = DateTime(ref.year, ref.month, 1);
    final inicioGrade = segundaDa(primeiro);
    final ultimo = DateTime(ref.year, ref.month + 1, 0);
    final celulas = diasEntre(inicioGrade, ultimo) + 1;
    final total = ((celulas + 6) ~/ 7) * 7;
    final selSessoes = est.sessoesDoDia(_sel);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
      children: [
        _navegador(
          fmtMesAno(ref),
          null,
          () => setState(() => _ref = DateTime(ref.year, ref.month - 1, 1)),
          () => setState(() => _ref = DateTime(ref.year, ref.month + 1, 1)),
        ),
        Row(children: [
          for (final d in diasCurtos)
            Expanded(child: Center(child: Text(d, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)))),
        ]),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (var i = 0; i < total; i++) _celula(somaDias(inicioGrade, i), ref.month),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 6, children: const [
          _Legenda(Cores.ciano, 'Corrida'),
          _Legenda(Cores.academia, 'Academia'),
          _Legenda(Cores.prova, 'Prova'),
          _Legenda(Cores.feito, 'Feito'),
          _Legenda(Cores.parcial, 'Parcial'),
        ]),
        Titulo(fmtLonga(_sel)),
        if (selSessoes.isEmpty) const Text('Sem treino neste dia.', style: TextStyle(color: Cores.textoSuave)),
        for (final s in selSessoes) ...[CartaoSessao(base: s, mostrarData: false), const SizedBox(height: 6)],
      ],
    );
  }

  Widget _celula(DateTime d, int mes) {
    final est = Estado.i;
    final ss = est.sessoesDoDia(d).where((s) => s.categoria != 'descanso').toList();
    final foraMes = d.month != mes;
    final sel = iso(d) == iso(_sel);
    final eHoje = iso(d) == iso(hoje());
    String? status;
    if (ss.isNotEmpty) {
      final a = est.atividadeDa(est.meuId, ss.first.id);
      status = a?.status;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _sel = d),
      child: Container(
        decoration: BoxDecoration(
          color: sel ? Cores.ardosia : Cores.superficie,
          borderRadius: BorderRadius.circular(10),
          border: eHoje ? Border.all(color: Cores.ciano, width: 1.5) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${d.day}', style: TextStyle(color: foraMes ? Cores.descanso : Cores.texto, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final s in ss.take(2))
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(color: Cores.categoria(s.categoria), shape: BoxShape.circle),
                  ),
                if (status == 'feito' || status == 'parcial')
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Icon(Icons.check, size: 10, color: Cores.status(status)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  final Color cor;
  final String texto;
  const _Legenda(this.cor, this.texto);

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: cor, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(texto, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
    ]);
  }
}
