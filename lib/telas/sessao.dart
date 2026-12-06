import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../gerador/biblioteca.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';
import 'editar_sessao.dart';
import 'registrar.dart';

/// Detalhe de uma sessão: planejado x realizado.
class TelaSessao extends StatelessWidget {
  final String sessaoId;
  final String? membroId;
  const TelaSessao({super.key, required this.sessaoId, this.membroId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    final b = est.sessaoPorId(sessaoId);
    if (b == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Este treino não está mais no plano.')));
    }
    final mid = membroId ?? est.meuId;
    final souEu = mid == est.meuId;
    final m = est.membro(mid);
    final e = est.efetiva(b, mid);
    final a = est.atividadeDa(mid, b.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(souEu ? 'Treino' : 'Treino de ${m?.nome ?? ''}'),
        actions: [
          if (souEu || est.organizo)
            PopupMenuButton<String>(
              onSelected: (v) => _menu(context, v, b),
              itemBuilder: (_) => [
                if (souEu && b.categoria != 'prova')
                  const PopupMenuItem(value: 'personalizar', child: Text('Personalizar meu treino')),
                if (souEu && e.personalizada)
                  const PopupMenuItem(value: 'voltar', child: Text('Voltar ao treino do grupo')),
                if (est.organizo) const PopupMenuItem(value: 'editar', child: Text('Editar para o grupo todo')),
                if (est.organizo) const PopupMenuItem(value: 'remover', child: Text('Remover do plano do grupo')),
              ],
            ),
        ],
      ),
      floatingActionButton: souEu && b.categoria != 'descanso'
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaRegistrar(sessao: b, atividade: a))),
              icon: Icon(a == null ? Icons.edit_note : Icons.edit),
              label: Text(a == null ? 'Registrar' : 'Editar registro'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Text('${fmtLonga(b.dia)} · Semana ${b.semana} · ${b.fase}', style: const TextStyle(color: Cores.textoSuave)),
          const SizedBox(height: 4),
          Text(e.tipo, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Etiqueta(b.categoria[0].toUpperCase() + b.categoria.substring(1),
                cor: Cores.categoria(b.categoria), icone: iconeCategoria(b.categoria)),
            if (b.emGrupo) Etiqueta(b.localHora.isEmpty ? 'Treino em grupo' : 'Em grupo · ${b.localHora}', icone: Icons.groups),
            if (e.personalizada) const Etiqueta('Personalizado', cor: Cores.academia, icone: Icons.edit),
          ]),
          if (e.aviso && souEu) ...[
            const SizedBox(height: 12),
            _Aviso(base: b, minha: e),
          ],
          const Titulo('Planejado'),
          Cartao(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (b.categoria != 'descanso')
                  Text(resumoNumeros(km: e.km, dmais: e.dmais, duracaoMin: e.duracaoMin, rpe: e.rpe),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                Text(e.detalhe, style: const TextStyle(height: 1.4)),
                if (!e.personalizada && b.categoria == 'corrida' && m != null && m.fator != 1) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Volume ajustado ao nível de ${souEu ? 'você' : m.nome}: ${(m.fator * 100).round()}% do plano do grupo '
                    '(${fmtNum(b.km)} km · D+ ${b.dmais} m).',
                    style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
                  ),
                ],
                if (e.personalizada) ...[
                  const SizedBox(height: 10),
                  Text('Plano do grupo: ${b.tipo} · ${resumoNumeros(km: b.km, dmais: b.dmais)}',
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                ],
                if (e.rpe != null) ...[
                  const SizedBox(height: 10),
                  Text('RPE ${e.rpe}: ${Biblioteca.descricaoRpe(e.rpe)}', style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                ],
                if (Biblioteca.descricaoTipo(e.tipo) != null) ...[
                  const SizedBox(height: 6),
                  Text('Objetivo: ${Biblioteca.descricaoTipo(e.tipo)}', style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                ],
              ],
            ),
          ),
          if (b.categoria != 'descanso') ...[
            const Titulo('Realizado'),
            if (a == null)
              Cartao(
                child: Text(souEu ? 'Ainda não registrado.' : 'Sem registro sincronizado.',
                    style: const TextStyle(color: Cores.textoSuave)),
              )
            else
              _Comparativo(planejado: e, atividade: a, mostrarDetalhes: souEu || (m?.detalhes ?? false)),
          ],
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext context, String v, SessaoBase b) async {
    final est = Estado.i;
    switch (v) {
      case 'personalizar':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => TelaEditarSessao.pessoal(base: b)));
      case 'voltar':
        await est.voltarParaBase(b);
      case 'editar':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => TelaEditarSessao.grupo(base: b)));
      case 'remover':
        if (await confirmar(context, 'Remover treino', 'Remover "${b.tipo}" de ${fmtCurta(b.dia)} do plano de todo o grupo?',
            ok: 'Remover')) {
          await est.removerBase(b);
          if (context.mounted) Navigator.pop(context);
        }
    }
  }
}

class _Aviso extends StatelessWidget {
  final SessaoBase base;
  final SessaoEfetiva minha;
  const _Aviso({required this.base, required this.minha});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final m = est.eu;
    final f = base.categoria == 'corrida' ? (m?.fator ?? 1.0) : 1.0;
    return Cartao(
      cor: Cores.parcial.withValues(alpha: 0.14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('O organizador alterou este treino', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Nova versão do grupo: ${base.tipo} · ${resumoNumeros(km: arred(base.km * f, 0.5), dmais: base.dmais)}',
              style: const TextStyle(fontSize: 13)),
          Text('Sua versão: ${minha.tipo} · ${resumoNumeros(km: minha.km, dmais: minha.dmais)}',
              style: const TextStyle(fontSize: 13, color: Cores.textoSuave)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: FilledButton(onPressed: () => est.voltarParaBase(base), child: const Text('Usar a do grupo')),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(onPressed: () => est.manterMinhaVersao(base), child: const Text('Manter a minha')),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Comparativo extends StatelessWidget {
  final SessaoEfetiva planejado;
  final Atividade atividade;
  final bool mostrarDetalhes;
  const _Comparativo({required this.planejado, required this.atividade, required this.mostrarDetalhes});

  String _pct(num? p, num? r) {
    if (p == null || r == null || p == 0) return '';
    return '${(r / p * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final a = atividade;
    final p = planejado;
    final durP = p.duracaoMin == null ? null : p.duracaoMin! * 60;
    TableRow linha(String ind, String pl, String re, String pc, {bool cab = false}) {
      final st = TextStyle(
        fontWeight: cab ? FontWeight.w700 : FontWeight.w500,
        color: cab ? Cores.textoSuave : Cores.texto,
        fontSize: cab ? 12 : 14,
      );
      return TableRow(children: [
        Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(ind, style: st)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(pl, style: st, textAlign: TextAlign.right)),
        Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(re, style: st, textAlign: TextAlign.right)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(pc, style: st.copyWith(color: cab ? Cores.textoSuave : Cores.ciano), textAlign: TextAlign.right),
        ),
      ]);
    }

    final extras = <String>[];
    if (a.dmenos != null) extras.add('D− ${a.dmenos} m');
    if (mostrarDetalhes) {
      if (a.fcMedia != null) extras.add('FC média ${a.fcMedia}');
      if (a.fcMax != null) extras.add('FC máx ${a.fcMax}');
      if (a.calorias != null) extras.add('${a.calorias} kcal');
      if (a.cadencia != null) extras.add('Cadência ${a.cadencia}');
    }

    return Cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(iconeStatus(a.status), color: Cores.status(a.status)),
            const SizedBox(width: 6),
            Text(statusNomes[a.status] ?? a.status, style: TextStyle(color: Cores.status(a.status), fontWeight: FontWeight.w700)),
            const Spacer(),
            if (a.rpe != null) Text('RPE sentido ${a.rpe}', style: const TextStyle(color: Cores.textoSuave)),
          ]),
          const SizedBox(height: 8),
          Table(
            columnWidths: const {0: FlexColumnWidth(1.3), 1: FlexColumnWidth(1), 2: FlexColumnWidth(1), 3: FlexColumnWidth(0.7)},
            children: [
              linha('Indicador', 'Planejado', 'Realizado', '%', cab: true),
              linha('Distância', p.km > 0 ? '${fmtNum(p.km)} km' : '–', a.km == null ? '–' : '${fmtNum(a.km)} km', _pct(p.km, a.km)),
              linha('D+', p.dmais > 0 ? '${p.dmais} m' : '–', a.dmais == null ? '–' : '${a.dmais} m', _pct(p.dmais, a.dmais)),
              linha('Tempo', fmtDuracao(durP), fmtDuracao(a.duracaoSeg), _pct(durP, a.duracaoSeg)),
              linha('Ritmo', fmtRitmo(p.km, durP), fmtRitmo(a.km, a.duracaoSeg), ''),
            ],
          ),
          if (extras.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(extras.join('  ·  '), style: const TextStyle(color: Cores.textoSuave, fontSize: 13)),
          ],
          if (a.dor) ...[
            const SizedBox(height: 8),
            Etiqueta('Dor/desconforto${a.dorLocal.isEmpty ? '' : ': ${a.dorLocal}'}', cor: Cores.naoFeito, icone: Icons.healing),
          ],
          if (a.obs.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('“${a.obs}”', style: const TextStyle(fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }
}
