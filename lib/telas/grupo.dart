import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';
import 'qr.dart';

class TelaGrupo extends StatelessWidget {
  const TelaGrupo({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    final g = est.grupo!;
    final semAtual = est.semanaDoDia(hoje());
    final feed = est.atividades.take(40).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Grupo', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => _menu(context, v),
            itemBuilder: (_) => [
              if (est.organizo) const PopupMenuItem(value: 'renomear', child: Text('Renomear grupo')),
              const PopupMenuItem(value: 'novo', child: Text('Criar outro grupo')),
              if (est.meusGrupos.length > 1) const PopupMenuItem(value: 'trocar', child: Text('Trocar de grupo')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Cartao(
            cor: Cores.ardosia,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(g.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('${est.membros.length} ${est.membros.length == 1 ? 'membro' : 'membros'} · você é ${papeis[est.eu?.papel] ?? 'membro'}',
                    style: const TextStyle(color: Cores.textoSuave)),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaMostrarQr())),
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('Mostrar QR'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaLerQr())),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Ler QR'),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                const Text(
                  'Quem mostra o QR é o anfitrião: os outros leem e todos ficam com os mesmos dados. Mesma rede Wi-Fi ou roteador do celular.',
                  style: TextStyle(color: Cores.textoSuave, fontSize: 12),
                ),
              ],
            ),
          ),
          Titulo(semAtual == null ? 'Membros' : 'Membros · semana ${semAtual.numero}'),
          for (final m in est.membros) _LinhaMembro(m: m, semana: semAtual?.numero),
          const Titulo('Feed de treinos'),
          if (feed.isEmpty)
            const Text('Nenhum treino registrado ainda. Os treinos dos amigos aparecem aqui depois de sincronizar.',
                style: TextStyle(color: Cores.textoSuave)),
          for (final a in feed) ...[_ItemFeed(a: a), const SizedBox(height: 8)],
        ],
      ),
    );
  }

  Future<void> _menu(BuildContext context, String v) async {
    final est = Estado.i;
    switch (v) {
      case 'renomear':
        {
          final nome = await _pedirTexto(context, 'Nome do grupo', est.grupo!.nome);
          if (nome != null && nome.isNotEmpty) await est.renomearGrupo(nome);
        }
      case 'novo':
        {
          final nome = await _pedirTexto(context, 'Nome do novo grupo', '');
          if (nome != null && nome.isNotEmpty) await est.criarGrupo(nome);
        }
      case 'trocar':
        if (!context.mounted) return;
        final id = await showModalBottomSheet<String>(
          context: context,
          builder: (c) => ListView(shrinkWrap: true, children: [
            for (final g in est.meusGrupos)
              ListTile(
                leading: Icon(g.id == est.grupo!.id ? Icons.radio_button_checked : Icons.radio_button_off, color: Cores.ciano),
                title: Text(g.nome),
                onTap: () => Navigator.pop(c, g.id),
              ),
          ]),
        );
        if (id != null) await est.trocarGrupo(id);
    }
  }
}

Future<String?> _pedirTexto(BuildContext context, String titulo, String inicial) {
  final c = TextEditingController(text: inicial);
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(titulo),
      content: TextField(controller: c, autofocus: true, textCapitalization: TextCapitalization.sentences),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Salvar')),
      ],
    ),
  );
}

class _LinhaMembro extends StatelessWidget {
  final Membro m;
  final int? semana;
  const _LinhaMembro({required this.m, this.semana});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final rs = semana == null ? null : est.resumo(m.id, semana: semana, ate: hoje());
    final rc = est.resumo(m.id, ate: hoje());
    final eu = m.id == est.meuId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Cartao(
        onTap: () => _detalhes(context),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: eu ? Cores.ciano : Cores.ardosia,
              foregroundColor: eu ? Cores.preto : Cores.texto,
              child: Text(m.nome.isEmpty ? '?' : m.nome[0].toUpperCase()),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(eu ? '${m.nome} (você)' : m.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${papeis[m.papel]} · ${nomesNivel[m.nivel] ?? m.nivel} · volume ${(m.fator * 100).round()}%',
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                  const SizedBox(height: 6),
                  Barra(rs?.execucao ?? rc.execucao, altura: 6),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${((rs?.execucao ?? rc.execucao) * 100).round()}%',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Cores.ciano)),
                Text('ciclo ${(rc.execucao * 100).round()}%', style: const TextStyle(color: Cores.textoSuave, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _detalhes(BuildContext context) {
    final est = Estado.i;
    if (!est.organizo || m.id == est.meuId) {
      final r = est.resumo(m.id, ate: hoje());
      showModalBottomSheet<void>(
        context: context,
        builder: (c) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('${r.feitas} treinos feitos e ${r.parciais} parciais de ${r.sessoes} até hoje.'),
            Text('${fmtNum(r.kmReal)} km e ${r.dmReal} m de D+ realizados.'),
            const SizedBox(height: 8),
            const Text('Veja o detalhe na aba Progresso, escolhendo o membro no topo.',
                style: TextStyle(color: Cores.textoSuave, fontSize: 12)),
          ]),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (c) => _AjustesMembro(m: m));
  }
}

/// Organizador ajusta o volume e o papel de um membro.
class _AjustesMembro extends StatefulWidget {
  final Membro m;
  const _AjustesMembro({required this.m});

  @override
  State<_AjustesMembro> createState() => _AjustesMembroState();
}

class _AjustesMembroState extends State<_AjustesMembro> {
  late double _fator = widget.m.fator;
  late String _papel = widget.m.papel == 'organizador' ? 'coorganizador' : widget.m.papel;

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final m = widget.m;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text('Nível informado: ${nomesNivel[m.nivel] ?? m.nivel}', style: const TextStyle(color: Cores.textoSuave)),
          const Titulo('Volume em relação ao plano do grupo'),
          Row(children: [
            Expanded(
              child: Slider(
                value: _fator,
                min: 0.4,
                max: 1.4,
                divisions: 20,
                label: '${(_fator * 100).round()}%',
                onChanged: (v) => setState(() => _fator = v),
              ),
            ),
            Text('${(_fator * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ]),
          TextButton(
            onPressed: () => setState(() => _fator = fatorDoNivel(m.nivel)),
            child: Text('Usar padrão do nível (${(fatorDoNivel(m.nivel) * 100).round()}%)'),
          ),
          if (m.papel != 'organizador') ...[
            const Titulo('Papel'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'membro', label: Text('Membro')),
                ButtonSegment(value: 'coorganizador', label: Text('Co-organizador')),
              ],
              selected: {_papel},
              onSelectionChanged: (s) => setState(() => _papel = s.first),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await est.alterarMembro(m, fator: _fator, papel: m.papel == 'organizador' ? null : _papel);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
          if (est.souDono && m.papel != 'organizador') ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () async {
                if (await confirmar(context, 'Transferir organização',
                    '${m.nome} passa a ser o organizador principal e você vira co-organizador.',
                    ok: 'Transferir')) {
                  await est.transferirOrganizacao(m);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Tornar organizador principal'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemFeed extends StatelessWidget {
  final Atividade a;
  const _ItemFeed({required this.a});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final m = est.membro(a.membroId);
    final s = a.sessaoId == null ? null : est.sessaoPorId(a.sessaoId!);
    final reacoes = est.reacoes.where((r) => r.atividadeId == a.id).toList();
    String? minha;
    for (final r in reacoes) {
      if (r.membroId == est.meuId) minha = r.emoji;
    }
    final contagem = <String, int>{};
    for (final r in reacoes) {
      contagem[r.emoji] = (contagem[r.emoji] ?? 0) + 1;
    }
    final pct = s == null ? null : _pct(est.efetiva(s, a.membroId).km, a.km);

    return Cartao(
      onTap: s == null ? null : () => abrirSessao(context, s, membroId: a.membroId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(iconeStatus(a.status), color: Cores.status(a.status), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text('${m?.nome ?? 'Alguém'} · ${fmtCurta(parseIso(a.data))}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (pct != null) Etiqueta(pct),
          ]),
          const SizedBox(height: 4),
          Text(a.tipo.replaceFirst('Corrida - ', ''), style: const TextStyle(color: Cores.textoSuave)),
          if (a.status != 'nao')
            Text(
              [
                resumoNumeros(km: a.km, dmais: a.dmais),
                if (a.duracaoSeg != null) fmtDuracao(a.duracaoSeg),
                if (a.km != null && a.duracaoSeg != null) fmtRitmo(a.km, a.duracaoSeg),
              ].where((x) => x.isNotEmpty).join('  ·  '),
            ),
          if (a.obs.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('“${a.obs}”', style: const TextStyle(fontStyle: FontStyle.italic))),
          const SizedBox(height: 6),
          Row(children: [
            for (final e in emojisReacao)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('$e ${contagem[e] ?? ''}'.trim()),
                  selected: minha == e,
                  onSelected: (_) => est.reagir(a, e),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ]),
        ],
      ),
    );
  }

  String? _pct(double plan, double? real) {
    if (plan <= 0 || real == null) return null;
    return '${(real / plan * 100).round()}% do plano';
  }
}
