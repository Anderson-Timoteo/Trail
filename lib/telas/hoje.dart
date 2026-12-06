import 'package:flutter/material.dart';

import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';
import 'objetivo.dart';
import 'qr.dart';
import 'registrar.dart';

class TelaHoje extends StatelessWidget {
  final void Function(int) irPara;
  const TelaHoje({super.key, required this.irPara});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    final p = est.perfil!;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Olá, ${p.nome.split(' ').first}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(est.grupo?.nome ?? '', style: const TextStyle(fontSize: 12, color: Cores.textoSuave)),
          ],
        ),
      ),
      floatingActionButton: est.plano == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Cores.petroleo,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaRegistrar())),
              icon: const Icon(Icons.add),
              label: const Text('Treino extra'),
            ),
      body: est.plano == null ? _semPlano(context) : _comPlano(context),
    );
  }

  Widget _semPlano(BuildContext context) {
    final est = Estado.i;
    return Center(
      child: SingleChildScrollView(
        child: Vazio(
          icone: Icons.flag_outlined,
          titulo: est.organizo ? 'Qual é o próximo desafio?' : 'Aguardando o plano do grupo',
          texto: est.organizo
              ? 'Cadastre a trilha ou prova que o grupo vai fazer e o app monta o plano de treino até lá.'
              : 'Sincronize com o organizador por QR code para receber o plano.',
          acoes: [
            if (est.organizo)
              FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaObjetivo())),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Criar objetivo e plano'),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaLerQr())),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Entrar num grupo (ler QR)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _comPlano(BuildContext context) {
    final est = Estado.i;
    final h = hoje();
    final doDia = est.sessoesDoDia(h);
    final dias = est.diasParaProva();
    final sem = est.semanaDoDia(h);
    final resumoSem = sem == null ? null : est.resumo(est.meuId, semana: sem.numero);
    final proximas = est.sessoes.where((s) => s.dia.isAfter(h) && s.categoria != 'descanso').take(3).toList();
    final avisos = est.avisosPendentes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        Cartao(
          cor: Cores.ardosia,
          child: Row(
            children: [
              const Icon(Icons.terrain, color: Cores.ciano, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(est.objetivo?.nome ?? 'Objetivo', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                      est.objetivo == null
                          ? ''
                          : '${fmtNum(est.objetivo!.distancia)} km · D+ ${est.objetivo!.dmais} m · ${fmtCompleta(parseIso(est.objetivo!.data))}',
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(dias < 0 ? '✓' : (dias == 0 ? 'HOJE' : '$dias'),
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Cores.ciano)),
                  Text(dias < 0 ? 'concluída' : (dias == 0 ? 'é a prova!' : 'dias'),
                      style: const TextStyle(fontSize: 11, color: Cores.textoSuave)),
                ],
              ),
            ],
          ),
        ),
        if (avisos > 0) ...[
          const SizedBox(height: 12),
          Cartao(
            cor: Cores.parcial.withValues(alpha: 0.15),
            onTap: () => irPara(1),
            child: Row(children: [
              const Icon(Icons.info_outline, color: Cores.parcial),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'O organizador alterou $avisos treino(s) que você tinha personalizado. Toque para revisar no calendário.',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ]),
          ),
        ],
        Titulo('Treino de hoje · ${fmtCurta(h)}'),
        if (doDia.isEmpty)
          const Cartao(
            child: Text('Nenhum treino do plano para hoje.', style: TextStyle(color: Cores.textoSuave)),
          ),
        for (final s in doDia) ...[
          CartaoSessao(base: s, mostrarData: false, destaque: true),
          const SizedBox(height: 8),
          if (s.categoria != 'descanso')
            _BotaoRegistro(sessaoId: s.id),
          const SizedBox(height: 8),
        ],
        if (resumoSem != null && sem != null) ...[
          Titulo('Semana ${sem.numero} · ${sem.fase}'),
          Cartao(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Kpi('Km', '${fmtNum(resumoSem.kmReal)} / ${fmtNum(resumoSem.kmPlan)}')),
                  Expanded(child: Kpi('D+ (m)', '${resumoSem.dmReal} / ${resumoSem.dmPlan}')),
                  Expanded(child: Kpi('Execução', '${(resumoSem.execucao * 100).round()}%', cor: Cores.ciano)),
                ]),
                const SizedBox(height: 12),
                Barra(resumoSem.kmPlan == 0 ? 0.0 : resumoSem.kmReal / resumoSem.kmPlan),
              ],
            ),
          ),
        ],
        if (proximas.isNotEmpty) ...[
          const Titulo('Próximos treinos'),
          for (final s in proximas) ...[
            CartaoSessao(base: s),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _BotaoRegistro extends StatelessWidget {
  final String sessaoId;
  const _BotaoRegistro({required this.sessaoId});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final s = est.sessaoPorId(sessaoId)!;
    final a = est.atividadeDa(est.meuId, sessaoId);
    if (a == null) {
      return FilledButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaRegistrar(sessao: s))),
        icon: const Icon(Icons.edit_note),
        label: const Text('Registrar treino'),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => abrirSessao(context, s),
      icon: Icon(iconeStatus(a.status), color: Cores.status(a.status)),
      label: Text('Registrado — ${resumoNumeros(km: a.km, dmais: a.dmais)}${a.km == null ? 'ver detalhes' : ''}'),
    );
  }
}
