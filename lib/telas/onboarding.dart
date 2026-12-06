import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';

/// Formulário do perfil esportivo. Usado no primeiro acesso e para editar o perfil.
class Onboarding extends StatefulWidget {
  final Perfil? editar;
  const Onboarding({super.key, this.editar});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _nome = TextEditingController();
  final _longao = TextEditingController(text: '8');
  final _kmSemana = TextEditingController(text: '20');
  final _lesao = TextEditingController();
  String _nivel = 'intermediario';
  Set<int> _dias = {2, 3, 4, 5, 6, 7};
  int _diaLongao = 7;
  bool _detalhes = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final p = widget.editar;
    if (p != null) {
      _nome.text = p.nome;
      _longao.text = fmtNum(p.longaoKm);
      _kmSemana.text = fmtNum(p.kmSemana);
      _lesao.text = p.lesao;
      _nivel = p.nivel;
      _dias = p.dias.toSet();
      _diaLongao = p.diaLongao;
      _detalhes = p.detalhes;
    }
  }

  Future<void> _salvar() async {
    if (_nome.text.trim().isEmpty) {
      avisar(context, 'Informe seu nome ou apelido.');
      return;
    }
    if (_dias.length < 2) {
      avisar(context, 'Escolha pelo menos 2 dias de treino na semana.');
      return;
    }
    setState(() => _salvando = true);
    final dias = _dias.toList()..sort();
    final p = Perfil(
      id: widget.editar?.id ?? novoId(),
      nome: _nome.text.trim(),
      nivel: _nivel,
      longaoKm: lerNum(_longao.text) ?? 8,
      kmSemana: lerNum(_kmSemana.text) ?? 20,
      dias: dias,
      diaLongao: _dias.contains(_diaLongao) ? _diaLongao : dias.last,
      lesao: _lesao.text.trim(),
      detalhes: _detalhes,
    );
    if (widget.editar == null) {
      await Estado.i.criarPerfil(p);
    } else {
      await Estado.i.salvarPerfil(p);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final novo = widget.editar == null;
    return Scaffold(
      appBar: novo ? null : AppBar(title: const Text('Meu perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (novo) ...[
              const SizedBox(height: 12),
              const Icon(Icons.terrain, size: 56, color: Cores.ciano),
              const SizedBox(height: 12),
              const Text('Trail Grupo', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text('Planejar, executar, acompanhar e evoluir — junto com a galera.',
                  style: TextStyle(color: Cores.textoSuave)),
              const SizedBox(height: 8),
            ],
            const Titulo('Quem é você'),
            TextField(controller: _nome, decoration: const InputDecoration(labelText: 'Nome ou apelido'), textCapitalization: TextCapitalization.words),
            const Titulo('Nível atual'),
            SegmentedButton<String>(
              segments: [for (final n in niveis) ButtonSegment(value: n, label: Text(nomesNivel[n]!))],
              selected: {_nivel},
              onSelectionChanged: (s) => setState(() => _nivel = s.first),
            ),
            const SizedBox(height: 6),
            Text(
              'O volume do plano do grupo é ajustado ao seu nível (${(fatorDoNivel(_nivel) * 100).round()}% do plano-base).',
              style: const TextStyle(color: Cores.textoSuave, fontSize: 12),
            ),
            const Titulo('Histórico recente'),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _longao,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Maior longão recente (km)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _kmSemana,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Km por semana hoje'),
                ),
              ),
            ]),
            const Titulo('Dias disponíveis para treinar'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(diasCurtos[d - 1]),
                    selected: _dias.contains(d),
                    onSelected: (v) => setState(() => v ? _dias.add(d) : _dias.remove(d)),
                  ),
              ],
            ),
            const Titulo('Dia do longão'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in (_dias.toList()..sort()))
                  ChoiceChip(
                    label: Text(diasSemana[d - 1]),
                    selected: _diaLongao == d,
                    onSelected: (_) => setState(() => _diaLongao = d),
                  ),
              ],
            ),
            const Titulo('Saúde'),
            TextField(
              controller: _lesao,
              decoration: const InputDecoration(labelText: 'Lesão ou ponto de atenção (opcional)', hintText: 'Ex.: tornozelo direito'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _detalhes,
              onChanged: (v) => setState(() => _detalhes = v),
              title: const Text('Compartilhar detalhes com o grupo'),
              subtitle: const Text('FC, calorias e cadência. Desligado, o grupo vê só status, km, D+ e tempo.',
                  style: TextStyle(color: Cores.textoSuave, fontSize: 12)),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: Text(novo ? 'Começar' : 'Salvar'),
            ),
            const SizedBox(height: 12),
            if (novo)
              const Text(
                'Seus dados ficam só neste celular. Para treinar em grupo, vocês sincronizam por QR code na mesma rede Wi-Fi ou no roteador do celular.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Cores.textoSuave, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}
