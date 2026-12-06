import 'package:flutter/material.dart';

import '../dados/modelos.dart';
import '../estado.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'sessao.dart';

/// Linha de números do treino: km · D+ · tempo · RPE.
String resumoNumeros({double? km, int? dmais, int? duracaoMin, int? rpe}) {
  final p = <String>[];
  if (km != null && km > 0) p.add('${fmtNum(km)} km');
  if (dmais != null && dmais > 0) p.add('D+ $dmais m');
  if (duracaoMin != null && duracaoMin > 0) p.add('~${fmtDuracaoMin(duracaoMin)}');
  if (rpe != null) p.add('RPE $rpe');
  return p.join('  ·  ');
}

void abrirSessao(BuildContext context, SessaoBase s, {String? membroId}) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => TelaSessao(sessaoId: s.id, membroId: membroId)));
}

/// Cartão de uma sessão do plano, já ajustada ao membro.
class CartaoSessao extends StatelessWidget {
  final SessaoBase base;
  final String? membroId;
  final bool mostrarData;
  final bool destaque;
  const CartaoSessao({super.key, required this.base, this.membroId, this.mostrarData = true, this.destaque = false});

  @override
  Widget build(BuildContext context) {
    final est = Estado.i;
    final mid = membroId ?? est.meuId;
    final e = est.efetiva(base, mid);
    final a = est.atividadeDa(mid, base.id);
    final cor = Cores.categoria(base.categoria);
    return Cartao(
      cor: destaque ? Cores.superficie2 : null,
      onTap: () => abrirSessao(context, base, membroId: mid),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: cor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(iconeCategoria(base.categoria), color: cor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mostrarData)
                  Text('${fmtLonga(base.dia)} · Semana ${base.semana}',
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                Text(e.tipo.replaceFirst('Corrida - ', '').replaceFirst('Academia - ', 'Academia: '),
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: destaque ? 18 : 15)),
                const SizedBox(height: 2),
                if (base.categoria != 'descanso')
                  Text(resumoNumeros(km: e.km, dmais: e.dmais, duracaoMin: e.duracaoMin, rpe: e.rpe),
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 13)),
                if (destaque) ...[
                  const SizedBox(height: 8),
                  Text(e.detalhe, style: const TextStyle(fontSize: 14, height: 1.35)),
                ],
                if (base.emGrupo || e.personalizada || e.aviso) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    if (base.emGrupo)
                      Etiqueta(base.localHora.isEmpty ? 'Treino em grupo' : 'Em grupo · ${base.localHora}', icone: Icons.groups),
                    if (e.personalizada) const Etiqueta('Personalizado', cor: Cores.academia, icone: Icons.edit),
                    if (e.aviso) const Etiqueta('Organizador alterou', cor: Cores.parcial, icone: Icons.info_outline),
                  ]),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(iconeStatus(a?.status), color: Cores.status(a?.status), size: 26),
        ],
      ),
    );
  }
}
