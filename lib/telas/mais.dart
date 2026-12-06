import 'package:flutter/material.dart';

import '../backup.dart';
import '../estado.dart';
import '../gerador/biblioteca.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';
import 'objetivo.dart';
import 'onboarding.dart';

const versaoApp = '0.1.0';

class TelaMais extends StatelessWidget {
  const TelaMais({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _corpo(context));
  }

  Widget _corpo(BuildContext context) {
    final est = Estado.i;
    void ir(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('Mais', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 32),
        children: [
          const Titulo('Eu'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Meu perfil'),
            subtitle: Text('${est.perfil!.nome} · dias, longão, nível'),
            onTap: () => ir(Onboarding(editar: est.perfil)),
          ),
          const Titulo('Plano'),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: const Text('Objetivo e plano do grupo'),
            subtitle: Text(est.organizo ? 'Criar, gerar de novo ou usar o modelo' : 'Somente organizadores alteram'),
            enabled: est.organizo,
            onTap: () => ir(const TelaObjetivo()),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Histórico de alterações'),
            onTap: () => ir(const _TelaHistorico()),
          ),
          const Titulo('Conteúdo'),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Tipos de treino'),
            onTap: () => ir(const _TelaBiblioteca()),
          ),
          ListTile(
            leading: const Icon(Icons.speed),
            title: const Text('Escala de esforço (RPE)'),
            onTap: () => ir(const _TelaRpe()),
          ),
          for (final d in Biblioteca.dicas.keys)
            ListTile(
              leading: const Icon(Icons.tips_and_updates_outlined),
              title: Text(d),
              onTap: () => ir(_TelaDicas(titulo: d)),
            ),
          const Titulo('Dados'),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Exportar backup'),
            subtitle: const Text('Gera um arquivo para guardar no Drive ou WhatsApp'),
            onTap: () async {
              try {
                await Backup.exportar();
              } catch (e) {
                if (context.mounted) avisar(context, 'Não consegui exportar: $e');
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Restaurar backup'),
            subtitle: const Text('Junta os dados do arquivo com os deste celular'),
            onTap: () async {
              try {
                final j = await Backup.escolher();
                if (j == null || !context.mounted) return;
                final ok = await confirmar(
                  context,
                  'Restaurar backup',
                  'Os dados do arquivo serão juntados aos deste celular (vale sempre a versão mais recente de cada registro). '
                      'O perfil do arquivo substitui o atual.',
                  ok: 'Restaurar',
                );
                if (!ok) return;
                await Backup.restaurar(j);
                if (context.mounted) avisar(context, 'Backup restaurado.');
              } catch (e) {
                if (context.mounted) avisar(context, 'Não consegui restaurar: $e');
              }
            },
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('Trail Grupo $versaoApp · offline · dados só neste celular',
                style: TextStyle(color: Cores.textoSuave, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _TelaHistorico extends StatelessWidget {
  const _TelaHistorico();

  @override
  Widget build(BuildContext context) {
    final hs = Estado.i.historico;
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de alterações')),
      body: hs.isEmpty
          ? const Center(child: Text('Nada ainda.', style: TextStyle(color: Cores.textoSuave)))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: hs.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final h = hs[i];
                final d = DateTime.fromMillisecondsSinceEpoch(h.atualizado);
                return ListTile(
                  title: Text(h.descricao),
                  subtitle: Text('${h.autorNome} · ${fmtCompleta(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
                );
              },
            ),
    );
  }
}

class _TelaBiblioteca extends StatelessWidget {
  const _TelaBiblioteca();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tipos de treino')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final t in Biblioteca.tipos)
            ListTile(
              leading: Icon(iconeCategoria(t.categoria), color: Cores.categoria(t.categoria)),
              title: Text(t.nome),
              subtitle: Text(t.descricao, style: const TextStyle(color: Cores.textoSuave)),
            ),
        ],
      ),
    );
  }
}

class _TelaRpe extends StatelessWidget {
  const _TelaRpe();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escala RPE')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final r in Biblioteca.rpe)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Color.lerp(Cores.feito, Cores.naoFeito, (r.rpe - 1) / 9),
                foregroundColor: Cores.preto,
                child: Text('${r.rpe}', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              title: Text(r.nome),
              subtitle: Text(r.ref, style: const TextStyle(color: Cores.textoSuave)),
            ),
        ],
      ),
    );
  }
}

class _TelaDicas extends StatelessWidget {
  final String titulo;
  const _TelaDicas({required this.titulo});

  @override
  Widget build(BuildContext context) {
    final ds = Biblioteca.dicas[titulo] ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final d in ds) ...[
            Cartao(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(d.texto, style: const TextStyle(height: 1.4)),
              ]),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
