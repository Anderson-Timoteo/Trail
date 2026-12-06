import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../gerador/gerador.dart';
import '../gerador/modelo.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';

/// Cadastro do objetivo (trilha/prova) e geração do plano-base do grupo.
class TelaObjetivo extends StatefulWidget {
  const TelaObjetivo({super.key});

  @override
  State<TelaObjetivo> createState() => _TelaObjetivoState();
}

class _TelaObjetivoState extends State<TelaObjetivo> {
  final _nome = TextEditingController();
  final _dist = TextEditingController();
  final _dmais = TextEditingController();
  final _tempo = TextEditingController();
  String _modalidade = 'trail';
  DateTime? _data;
  DateTime _inicio = Gerador.inicioPadrao();
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    final o = Estado.i.objetivo;
    if (o != null) {
      _nome.text = o.nome;
      _dist.text = fmtNum(o.distancia);
      _dmais.text = '${o.dmais}';
      _tempo.text = o.tempoAlvo;
      _modalidade = o.modalidade;
      _data = parseIso(o.data);
    }
  }

  Objetivo? _objetivo() {
    if (_nome.text.trim().isEmpty || _data == null || (lerNum(_dist.text) ?? 0) <= 0) {
      avisar(context, 'Preencha nome, data e distância.');
      return null;
    }
    final est = Estado.i;
    final atual = est.objetivo;
    return Objetivo(
      id: atual?.id ?? novoId(),
      grupoId: est.grupoId,
      nome: _nome.text.trim(),
      data: iso(_data!),
      modalidade: _modalidade,
      distancia: lerNum(_dist.text)!,
      dmais: lerInt(_dmais.text) ?? 0,
      tempoAlvo: _tempo.text.trim(),
      atualizado: 0,
    );
  }

  Future<bool> _confirmarTroca(String resumo) async {
    final temPlano = Estado.i.plano != null;
    return confirmar(
      context,
      temPlano ? 'Substituir o plano do grupo?' : 'Criar plano',
      '$resumo${temPlano ? '\n\nO plano atual será substituído para todos na próxima sincronização. Os treinos já registrados continuam no histórico.' : ''}',
      ok: temPlano ? 'Substituir' : 'Criar',
    );
  }

  Future<void> _gerar() async {
    final o = _objetivo();
    if (o == null) return;
    final est = Estado.i;
    final planoId = novoId();
    try {
      final ss = Gerador.gerar(obj: o, perfil: est.perfil!, grupoId: est.grupoId, planoId: planoId, inicio: _inicio);
      final semanas = ss.map((s) => s.semana).reduce((a, b) => a > b ? a : b);
      final km = ss.fold<double>(0, (t, s) => t + s.km);
      final dm = ss.fold<int>(0, (t, s) => t + s.dmais);
      if (!await _confirmarTroca(
          '$semanas semanas, ${ss.where((s) => s.categoria != 'descanso').length} treinos, ${fmtNum(km, 0)} km e D+ $dm m no plano-base '
          '(nível intermediário). Cada membro recebe o volume ajustado ao seu nível.')) {
        return;
      }
      setState(() => _ocupado = true);
      await est.definirPlano(o, ss, 'gerado', planoId);
      if (mounted) Navigator.pop(context);
    } on ErroGerador catch (e) {
      if (mounted) avisar(context, e.msg);
    }
  }

  Future<void> _modelo() async {
    final m = await PlanoModelo.carregar();
    if (_nome.text.trim().isEmpty) _nome.text = 'Trail 21 km';
    if (_dist.text.trim().isEmpty) _dist.text = fmtNum(m.distancia);
    if (_dmais.text.trim().isEmpty) _dmais.text = '${m.dmais}';
    _modalidade = m.modalidade;
    if (_data == null) {
      avisar(context, 'Escolha a data da prova: o modelo é montado de trás para frente a partir dela.');
      setState(() {});
      return;
    }
    final o = _objetivo();
    if (o == null) return;
    final est = Estado.i;
    final planoId = novoId();
    final ss = m.aplicar(prova: _data!, grupoId: est.grupoId, planoId: planoId, nomeProva: o.nome);
    if (!await _confirmarTroca('${m.nome}: ${m.semanas} semanas, começando em ${fmtCompleta(parseIso(ss.first.data))}.')) return;
    setState(() => _ocupado = true);
    await est.definirPlano(o, ss, 'modelo', planoId);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _escolherData(bool prova) async {
    final d = await showDatePicker(
      context: context,
      initialDate: prova ? (_data ?? somaDias(hoje(), 112)) : _inicio,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: prova ? 'Data da prova/trilha' : 'Início do plano',
    );
    if (d == null) return;
    setState(() {
      if (prova) {
        _data = d;
      } else {
        _inicio = d;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final semanas = _data == null ? null : diasEntre(segundaDa(_inicio), segundaDa(_data!)) ~/ 7 + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Objetivo e plano')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _nome, decoration: const InputDecoration(labelText: 'Nome da trilha ou prova')),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'trail', label: Text('Trail'), icon: Icon(Icons.terrain)),
              ButtonSegment(value: 'rua', label: Text('Rua'), icon: Icon(Icons.location_city)),
            ],
            selected: {_modalidade},
            onSelectionChanged: (s) => setState(() => _modalidade = s.first),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _dist,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Distância', suffixText: 'km'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _dmais,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ganho de elevação (D+)', suffixText: 'm'),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(controller: _tempo, decoration: const InputDecoration(labelText: 'Tempo-alvo (opcional)', hintText: 'Ex.: 3h00')),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _escolherData(true),
            icon: const Icon(Icons.flag),
            label: Text(_data == null ? 'Escolher data da prova' : 'Prova: ${fmtLonga(_data!)} de ${_data!.year}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _escolherData(false),
            icon: const Icon(Icons.play_arrow),
            label: Text('Início do plano: semana de ${fmtCompleta(segundaDa(_inicio))}'),
          ),
          if (semanas != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('$semanas semanas de preparação', style: const TextStyle(color: Cores.textoSuave)),
            ),
          const Titulo('Como montar o plano'),
          Cartao(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gerar automático', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                const Text(
                  'Usa o seu perfil (dias disponíveis, longão e km atuais) para montar fases, progressão de volume e D+, '
                  'semanas de recuperação e polimento até a prova.',
                  style: TextStyle(color: Cores.textoSuave, fontSize: 13),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _ocupado ? null : _gerar,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Gerar plano'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Cartao(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Usar o plano modelo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                const Text(
                  'O plano de 17 semanas da planilha (trail 21 km / 1.000 m D+, com foco em tornozelo), '
                  'encaixado para terminar na data da prova.',
                  style: TextStyle(color: Cores.textoSuave, fontSize: 13),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _ocupado ? null : _modelo,
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Usar modelo 21 km'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Depois de criado, tudo pode ser editado no calendário. Cada mudança fica registrada no histórico.',
            style: TextStyle(color: Cores.textoSuave, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
