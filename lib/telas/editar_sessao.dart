import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../gerador/biblioteca.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';

enum ModoEdicao { pessoal, grupo, nova }

/// Edita uma sessão: só para mim (personalizar) ou para o grupo (organizador).
class TelaEditarSessao extends StatefulWidget {
  final ModoEdicao modo;
  final SessaoBase? base;
  final DateTime? data;

  const TelaEditarSessao.pessoal({super.key, required SessaoBase this.base})
      : modo = ModoEdicao.pessoal,
        data = null;
  const TelaEditarSessao.grupo({super.key, required SessaoBase this.base})
      : modo = ModoEdicao.grupo,
        data = null;
  const TelaEditarSessao.nova({super.key, required DateTime this.data})
      : modo = ModoEdicao.nova,
        base = null;

  @override
  State<TelaEditarSessao> createState() => _TelaEditarSessaoState();
}

class _TelaEditarSessaoState extends State<TelaEditarSessao> {
  final _tipo = TextEditingController();
  final _detalhe = TextEditingController();
  final _km = TextEditingController();
  final _dmais = TextEditingController();
  final _dur = TextEditingController();
  final _local = TextEditingController();
  int? _rpe;
  bool _emGrupo = false;
  late DateTime _data;

  @override
  void initState() {
    super.initState();
    final est = Estado.i;
    final b = widget.base;
    _data = b?.dia ?? widget.data!;
    if (b != null) {
      // Pessoal parte da versão que eu vejo hoje; grupo parte da base.
      final e = widget.modo == ModoEdicao.pessoal ? est.efetiva(b, est.meuId) : null;
      _tipo.text = e?.tipo ?? b.tipo;
      _detalhe.text = e?.detalhe ?? b.detalhe;
      final km = e?.km ?? b.km;
      _km.text = km > 0 ? fmtNum(km, 2) : '';
      final dm = e?.dmais ?? b.dmais;
      _dmais.text = dm > 0 ? '$dm' : '';
      final dur = e?.duracaoMin ?? b.duracaoMin;
      _dur.text = dur?.toString() ?? '';
      _rpe = e?.rpe ?? b.rpe;
      _emGrupo = b.emGrupo;
      _local.text = b.localHora;
    } else {
      _tipo.text = 'Corrida - Ritmo Leve';
    }
  }

  Future<void> _escolherTipo() async {
    final t = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (c, sc) => ListView(
          controller: sc,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tipo de treino', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            ),
            for (final t in Biblioteca.tipos)
              ListTile(
                leading: Icon(iconeCategoria(t.categoria), color: Cores.categoria(t.categoria)),
                title: Text(t.nome),
                subtitle: Text(t.descricao, style: const TextStyle(fontSize: 12, color: Cores.textoSuave)),
                onTap: () => Navigator.pop(c, t.nome),
              ),
          ],
        ),
      ),
    );
    if (t != null) setState(() => _tipo.text = t);
  }

  Future<void> _salvar() async {
    final est = Estado.i;
    final tipo = _tipo.text.trim();
    if (tipo.isEmpty) {
      avisar(context, 'Informe o tipo de treino.');
      return;
    }
    final km = lerNum(_km.text) ?? 0;
    final dm = lerInt(_dmais.text) ?? 0;
    final dur = lerInt(_dur.text);
    switch (widget.modo) {
      case ModoEdicao.pessoal:
        {
          final b = widget.base!;
          await est.personalizar(Ajuste(
            membroId: est.meuId,
            grupoId: est.grupoId,
            sessaoId: b.id,
            tipo: tipo,
            detalhe: _detalhe.text.trim(),
            km: km,
            dmais: dm,
            rpe: _rpe,
            duracaoMin: dur,
            baseAtualizado: b.atualizado,
            atualizado: 0,
          ));
        }
      case ModoEdicao.grupo:
        {
          final b = widget.base!;
          final antes = '${b.tipo} ${fmtNum(b.km)} km/D+ ${b.dmais}';
          b
            ..tipo = tipo
            ..categoria = categoriaDoTipo(tipo)
            ..detalhe = _detalhe.text.trim()
            ..km = km
            ..dmais = dm
            ..rpe = _rpe
            ..duracaoMin = dur
            ..emGrupo = _emGrupo
            ..localHora = _local.text.trim()
            ..data = iso(_data);
          await est.editarBase(b, 'Treino de ${fmtCurta(_data)} alterado: $antes → $tipo ${fmtNum(km)} km/D+ $dm');
        }
      case ModoEdicao.nova:
        {
          final sem = est.semanaDoDia(_data);
          await est.adicionarBase(SessaoBase(
            id: novoId(),
            grupoId: est.grupoId,
            planoId: est.plano!.id,
            data: iso(_data),
            semana: sem?.numero ?? 0,
            fase: sem?.fase ?? '',
            tipo: tipo,
            categoria: categoriaDoTipo(tipo),
            detalhe: _detalhe.text.trim(),
            km: km,
            dmais: dm,
            rpe: _rpe,
            duracaoMin: dur,
            emGrupo: _emGrupo,
            localHora: _local.text.trim(),
            atualizado: 0,
          ));
        }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final titulo = switch (widget.modo) {
      ModoEdicao.pessoal => 'Personalizar meu treino',
      ModoEdicao.grupo => 'Editar treino do grupo',
      ModoEdicao.nova => 'Novo treino no plano',
    };
    final paraGrupo = widget.modo != ModoEdicao.pessoal;
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Cartao(
            cor: Cores.superficie2,
            child: Text(
              paraGrupo
                  ? 'Esta mudança vale para todo o grupo (volume de referência = nível intermediário). '
                      'Quem personalizou este treino vai receber um aviso na próxima sincronização.'
                  : 'Esta mudança vale só para você. O treino original do grupo continua guardado.',
              style: const TextStyle(fontSize: 13, color: Cores.textoSuave),
            ),
          ),
          const SizedBox(height: 12),
          if (paraGrupo)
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
              label: Text('Data: ${fmtLonga(_data)}'),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _tipo,
            decoration: InputDecoration(
              labelText: 'Tipo de treino',
              suffixIcon: IconButton(onPressed: _escolherTipo, icon: const Icon(Icons.list)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(controller: _detalhe, maxLines: 5, decoration: const InputDecoration(labelText: 'Detalhamento')),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _km,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Km', suffixText: 'km'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _dmais,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'D+', suffixText: 'm'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _dur,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Duração', suffixText: 'min'),
              ),
            ),
          ]),
          const Titulo('RPE alvo'),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var r = 1; r <= 10; r++)
              ChoiceChip(label: Text('$r'), selected: _rpe == r, onSelected: (v) => setState(() => _rpe = v ? r : null)),
          ]),
          if (paraGrupo) ...[
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _emGrupo,
              onChanged: (v) => setState(() => _emGrupo = v),
              title: const Text('Treino em grupo (encontro)'),
            ),
            if (_emGrupo)
              TextField(controller: _local, decoration: const InputDecoration(labelText: 'Local e horário', hintText: 'Ex.: Pico do Jaraguá, 6h30')),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: _salvar, child: const Text('Salvar')),
        ],
      ),
    );
  }
}
