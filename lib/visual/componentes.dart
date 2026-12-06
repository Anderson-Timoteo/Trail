import 'package:flutter/material.dart';

import 'tema.dart';

class Cartao extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? cor;
  const Cartao({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.cor});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cor ?? Cores.superficie,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Titulo extends StatelessWidget {
  final String texto;
  final Widget? acao;
  const Titulo(this.texto, {super.key, this.acao});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(texto.toUpperCase(),
                style: const TextStyle(color: Cores.textoSuave, fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          ),
          if (acao != null) acao!,
        ],
      ),
    );
  }
}

/// Indicador grande (valor + rótulo).
class Kpi extends StatelessWidget {
  final String rotulo;
  final String valor;
  final String? sub;
  final Color? cor;
  const Kpi(this.rotulo, this.valor, {super.key, this.sub, this.cor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
        const SizedBox(height: 2),
        Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: cor ?? Cores.texto)),
        if (sub != null) Text(sub!, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
      ],
    );
  }
}

class Barra extends StatelessWidget {
  final double valor; // 0..1
  final Color cor;
  final double altura;
  const Barra(this.valor, {super.key, this.cor = Cores.ciano, this.altura = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(altura),
      child: LinearProgressIndicator(
        value: valor.isNaN ? 0.0 : valor.clamp(0.0, 1.0).toDouble(),
        minHeight: altura,
        backgroundColor: Cores.superficie2,
        color: cor,
      ),
    );
  }
}

class Etiqueta extends StatelessWidget {
  final String texto;
  final Color cor;
  final IconData? icone;
  const Etiqueta(this.texto, {super.key, this.cor = Cores.ciano, this.icone});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: cor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[Icon(icone, size: 13, color: cor), const SizedBox(width: 4)],
          Text(texto, style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class Vazio extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String texto;
  final List<Widget> acoes;
  const Vazio({super.key, required this.icone, required this.titulo, required this.texto, this.acoes = const []});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 56, color: Cores.petroleo),
          const SizedBox(height: 12),
          Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Cores.textoSuave)),
          const SizedBox(height: 20),
          for (final a in acoes) Padding(padding: const EdgeInsets.only(bottom: 10), child: SizedBox(width: double.infinity, child: a)),
        ],
      ),
    );
  }
}

void avisar(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirmar(BuildContext context, String titulo, String texto, {String ok = 'Confirmar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok)),
      ],
    ),
  );
  return r ?? false;
}
