import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'dados/banco.dart';
import 'estado.dart';
import 'gerador/biblioteca.dart';
import 'telas/onboarding.dart';
import 'telas/shell.dart';
import 'visual/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Banco.abrir();
  await Biblioteca.carregar();
  await Estado.i.carregar();
  runApp(const TrailGrupoApp());
}

class TrailGrupoApp extends StatelessWidget {
  const TrailGrupoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trail Grupo',
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: Estado.i,
        builder: (context, _) => Estado.i.perfil == null ? const Onboarding() : const Shell(),
      ),
    );
  }
}
