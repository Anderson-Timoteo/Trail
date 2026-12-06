import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../gerador/biblioteca.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'comum.dart';

/// Tabela de registro manual do treino realizado.
class TelaRegistrar extends StatefulWidget {
  final SessaoBase? sessao; // null = treino extra
  final Atividade? atividade; // edição
  const TelaRegistrar({super.key, this.sessao, this.atividade});

  @override
  State<TelaRegistrar> createState() => _TelaRegistrarState();
}

class _TelaRegistrarState extends State<TelaRegistrar> {
  final _km = TextEditingController();
  final _h = TextEditingController();
  final _m = TextEditingController();
  final _s = TextEditingController();
  final _dmais = TextEditingController();
  final _dmenos = TextEditingController();
  final _fcMed = TextEditingController();
  final _fcMax = TextEditingController();
  final _kcal = TextEditingController();
  final _cad = TextEditingController();
  final _dorLocal = TextEditingController();
  final _obs = TextEditingController();
  final _tipoExtra = TextEditingController(text: 'Corrida - Treino livre');
  String _status = 'feito';
  int? _rpe;
  bool _dor = false;
  DateTime _data = hoje();
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final a = widget.atividade;
    if (widget.sessao != null) _data = widget.sessao!.dia;
    if (a != null) {
      _status = a.status;
      _km.text = a.km == null ? '' : fmtNum(a.km, 2);
      if (a.duracaoSeg != null) {
        _h.text = '${a.duracaoSeg! ~/ 3600}';
        _m.text = '${(a.duracaoSeg! % 3600) ~/ 60}';
        _s.text = '${a.duracaoSeg! % 60}';
      }
      _dmais.text = a.dmais?.toString() ?? '';
      _dmenos.text = a.dmenos?.toString() ?? '';
      _fcMed.text = a.fcMedia?.toString() ?? '';
      _fcMax.text = a.fcMax?.toString() ?? '';
      _kcal.text = a.calorias?.toString() ?? '';
      _cad.text = a.cadencia?.toString() ?? '';
      _rpe = a.rpe;
      _dor = a.dor;
      _dorLocal.text = a.dorLocal;
      _obs.text = a.obs;
      _data = parseIso(a.data);
      if (a.tipo.isNotEmpty) _tipoExtra.text = a.tipo;
    }
    for (final c in [_km, _h, _m, _s]) {
      c.addListener(() => setState(() {}));
    }
  }

  int? get _duracao {
    final h = lerInt(_h.text) ?? 0, m = lerInt(_m.text) ?? 0, s = lerInt(_s.text) ?? 0;
    final t = h * 3600 + m * 60 + s;
    return t == 0 ? null : t;
  }

  void _copiarPlanejado() {
    final b = widget.sessao;
    if (b == null) return;
    final e = Estado.i.efetiva(b, Estado.i.meuId);
    setState(() {
      if (e.km > 0) _km.text = fmtNum(e.km, 2);
      if (e.dmais > 0) _dmais.text = '${e.dmais}';
      if (e.duracaoMin != null) {
        _h.text = '${e.duracaoMin! ~/ 60}';
        _m.text = '${e.duracaoMin! % 60}';
        _s.text = '0';
      }
      _rpe ??= e.rpe;
    });
  }

  Future<void> _salvar() async {
    final est = Estado.i;
    final a = widget.atividade ??
        Atividade(id: novoId(), membroId: est.meuId, grupoId: est.grupoId, data: iso(_data), status: _status, atualizado: 0);
    a
      ..sessaoId = widget.sessao?.id ?? a.sessaoId
      ..data = iso(_data)
      ..status = _status
      ..tipo = widget.sessao?.tipo ?? _tipoExtra.text.trim()
      ..km = lerNum(_km.text)
      ..duracaoSeg = _duracao
      ..dmais = lerInt(_dmais.text)
      ..dmenos = lerInt(_dmenos.text)
      ..fcMedia = lerInt(_fcMed.text)
      ..fcMax = lerInt(_fcMax.text)
      ..calorias = lerInt(_kcal.text)
      ..cadencia = lerInt(_cad.text)
      ..rpe = _rpe
      ..dor = _dor
      ..dorLocal = _dor ? _dorLocal.text.trim() : ''
      ..obs = _obs.text.trim();
    if (a.fcMedia != null && (a.fcMedia! < 30 || a.fcMedia! > 230)) {
      avisar(context, 'FC média parece fora do normal (30–230).');
      return;
    }
    setState(() => _salvando = true);
    await est.salvarAtividade(a);
    if (mounted) {
      Navigator.pop(context);
      avisar(context, 'Treino registrado!');
    }
  }

  Future<void> _excluir() async {
    final a = widget.atividade;
    if (a == null) return;
    if (await confirmar(context, 'Excluir registro', 'Apagar este registro de treino?', ok: 'Excluir')) {
      await Estado.i.removerAtividade(a);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _num(TextEditingController c, String rotulo, {bool decimal = false, String? sufixo}) {
    return TextField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      decoration: InputDecoration(labelText: rotulo, suffixText: sufixo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.sessao;
    final e = b == null ? null : Estado.i.efetiva(b, Estado.i.meuId);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.atividade == null ? 'Registrar treino' : 'Editar registro'),
        actions: [
          if (widget.atividade != null) IconButton(onPressed: _excluir, icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (e != null)
            Cartao(
              cor: Cores.superficie2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Planejado · ${fmtLonga(b!.dia)}', style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                  Text(e.tipo, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(resumoNumeros(km: e.km, dmais: e.dmais, duracaoMin: e.duracaoMin, rpe: e.rpe),
                      style: const TextStyle(color: Cores.textoSuave)),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _copiarPlanejado,
                    icon: const Icon(Icons.content_copy, size: 18),
                    label: const Text('Preencher com o planejado'),
                  ),
                ],
              ),
            )
          else ...[
            TextField(controller: _tipoExtra, decoration: const InputDecoration(labelText: 'Tipo de treino')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _data,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (d != null) setState(() => _data = d);
              },
              icon: const Icon(Icons.event),
              label: Text('Data: ${fmtCompleta(_data)}'),
            ),
          ],
          const Titulo('Status'),
          SegmentedButton<String>(
            segments: [
              for (final s in statusNomes.entries) ButtonSegment(value: s.key, label: Text(s.value), icon: Icon(iconeStatus(s.key))),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          if (_status != 'nao') ...[
            const Titulo('Principal'),
            Row(children: [
              Expanded(child: _num(_km, 'Distância', decimal: true, sufixo: 'km')),
              const SizedBox(width: 10),
              Expanded(
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Ritmo médio'),
                  child: Text(fmtRitmo(lerNum(_km.text), _duracao)),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _num(_h, 'Horas')),
              const SizedBox(width: 8),
              Expanded(child: _num(_m, 'Min')),
              const SizedBox(width: 8),
              Expanded(child: _num(_s, 'Seg')),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _num(_dmais, 'Subida (D+)', sufixo: 'm')),
              const SizedBox(width: 10),
              Expanded(child: _num(_dmenos, 'Descida (D−)', sufixo: 'm')),
            ]),
            const Titulo('Coração e corpo'),
            Row(children: [
              Expanded(child: _num(_fcMed, 'FC média', sufixo: 'bpm')),
              const SizedBox(width: 10),
              Expanded(child: _num(_fcMax, 'FC máxima', sufixo: 'bpm')),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _num(_kcal, 'Calorias', sufixo: 'kcal')),
              const SizedBox(width: 10),
              Expanded(child: _num(_cad, 'Cadência', sufixo: 'ppm')),
            ]),
            const Titulo('Esforço percebido (RPE)'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var r = 1; r <= 10; r++)
                  ChoiceChip(
                    label: Text('$r'),
                    selected: _rpe == r,
                    onSelected: (v) => setState(() => _rpe = v ? r : null),
                  ),
              ],
            ),
            if (_rpe != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(Biblioteca.descricaoRpe(_rpe), style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
              ),
          ],
          const Titulo('Como foi'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _dor,
            onChanged: (v) => setState(() => _dor = v),
            title: const Text('Senti dor ou desconforto'),
          ),
          if (_dor) TextField(controller: _dorLocal, decoration: const InputDecoration(labelText: 'Onde? (ex.: tornozelo direito)')),
          const SizedBox(height: 10),
          TextField(controller: _obs, maxLines: 3, decoration: const InputDecoration(labelText: 'Observações')),
          const SizedBox(height: 20),
          FilledButton(onPressed: _salvando ? null : _salvar, child: const Text('Salvar')),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
