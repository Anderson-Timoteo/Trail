import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../dados/banco.dart';
import '../estado.dart';
import '../sincronia/rede.dart';
import '../sincronia/sync.dart';
import '../util/datas.dart';
import '../visual/componentes.dart';
import '../visual/tema.dart';

/// Anfitrião: liga o servidor local e mostra o QR para os amigos lerem.
class TelaMostrarQr extends StatefulWidget {
  const TelaMostrarQr({super.key});

  @override
  State<TelaMostrarQr> createState() => _TelaMostrarQrState();
}

class _TelaMostrarQrState extends State<TelaMostrarQr> {
  late final ServidorSync _srv = ServidorSync(_registrar);
  ConviteQr? _convite;
  String? _erro;
  final List<String> _log = [];

  void _registrar(String msg) {
    if (!mounted) return;
    final agora = DateTime.now();
    setState(() => _log.insert(0, '${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}  $msg'));
  }

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      final ips = await ipsLocais();
      if (ips.isEmpty) {
        setState(() => _erro = 'Este celular não está em nenhuma rede. Conecte no Wi-Fi ou ligue o roteador do celular.');
        return;
      }
      final porta = await _srv.iniciar();
      final g = Estado.i.grupo!;
      setState(() => _convite = ConviteQr(grupoId: g.id, nome: g.nome, codigo: g.codigo, ips: ips, porta: porta));
    } catch (e) {
      setState(() => _erro = 'Não consegui abrir a conexão: $e');
    }
  }

  @override
  void dispose() {
    _srv.parar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _convite;
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronizar o grupo')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_erro != null) Cartao(cor: Cores.naoFeito.withValues(alpha: 0.15), child: Text(_erro!)),
          if (c == null && _erro == null) const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())),
          if (c != null) ...[
            Text(c.nome, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Peça para os amigos abrirem Grupo → Ler QR',
                textAlign: TextAlign.center, style: TextStyle(color: Cores.textoSuave)),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: QrImageView(data: jsonEncode(c.toJson()), size: 250, backgroundColor: Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            Text('Rede: ${c.ips.join(', ')} · porta ${c.porta}',
                textAlign: TextAlign.center, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: jsonEncode(c.toJson())));
                if (context.mounted) avisar(context, 'Convite copiado. O amigo pode colar em "Ler QR → Colar convite".');
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copiar convite em texto'),
            ),
            const SizedBox(height: 8),
            const Cartao(
              cor: Cores.superficie2,
              child: Text(
                'Mantenha esta tela aberta enquanto os amigos sincronizam. Todos precisam estar na mesma rede Wi-Fi — '
                'na trilha, ligue o roteador do celular e conecte os outros nele.',
                style: TextStyle(fontSize: 13, color: Cores.textoSuave),
              ),
            ),
            const Titulo('Atividade'),
            if (_log.isEmpty) const Text('Aguardando amigos…', style: TextStyle(color: Cores.textoSuave)),
            for (final l in _log) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(l)),
          ],
        ],
      ),
    );
  }
}

/// Amigo: lê o QR do anfitrião e sincroniza.
class TelaLerQr extends StatefulWidget {
  const TelaLerQr({super.key});

  @override
  State<TelaLerQr> createState() => _TelaLerQrState();
}

class _TelaLerQrState extends State<TelaLerQr> {
  bool _ocupado = false;
  String? _status;

  Future<void> _processar(String texto) async {
    if (_ocupado) return;
    ConviteQr? c;
    try {
      c = ConviteQr.deJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      c = null;
    }
    if (c == null) {
      avisar(context, 'Este QR não é de um grupo do Trail Grupo.');
      return;
    }
    final convite = c;
    setState(() => _ocupado = true);
    final est = Estado.i;
    final jaSouMembro = est.meusGrupos.any((g) => g.id == convite.grupoId);
    if (!jaSouMembro) {
      final ok = await confirmar(
        context,
        'Entrar no grupo?',
        'Entrar em "${convite.nome}"? Ele passa a ser o seu grupo ativo. Seus grupos anteriores continuam guardados em Mais → Meus grupos.',
        ok: 'Entrar',
      );
      if (!ok) {
        setState(() => _ocupado = false);
        return;
      }
    }
    setState(() => _status = 'Conectando ao celular do anfitrião…');
    try {
      final pedido = await Sync.montarPedido(convite);
      final resp = await enviarPedido(convite, pedido);
      setState(() => _status = 'Recebendo dados do grupo…');
      final n = await Sync.mesclar(Map<String, dynamic>.from(resp['dados'] as Map), convite.grupoId);
      await Banco.setMeta('grupo_ativo', convite.grupoId);
      await est.carregar();
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, 'Sincronizado com "${convite.nome}" · $n novidades recebidas às ${fmtCurta(hoje())}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _status = null;
      });
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Não deu certo'),
          content: Text('$e'),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    }
  }

  Future<void> _colar() async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text?.trim() ?? '';
    if (t.isEmpty) {
      if (mounted) avisar(context, 'A área de transferência está vazia.');
      return;
    }
    await _processar(t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ler QR do grupo')),
      body: Column(
        children: [
          Expanded(
            child: _ocupado
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(_status ?? 'Aguarde…'),
                    ]),
                  )
                : Padding(
                    padding: const EdgeInsets.all(20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: MobileScanner(
                        onDetect: (cap) {
                          for (final b in cap.barcodes) {
                            final v = b.rawValue;
                            if (v != null && v.contains('trailgrupo')) {
                              _processar(v);
                              return;
                            }
                          }
                        },
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(children: [
              const Text('Aponte para o QR na tela do anfitrião. Vocês precisam estar na mesma rede.',
                  textAlign: TextAlign.center, style: TextStyle(color: Cores.textoSuave)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _ocupado ? null : _colar,
                icon: const Icon(Icons.content_paste),
                label: const Text('Colar convite em texto'),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
