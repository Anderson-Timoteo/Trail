import 'package:flutter/material.dart';

import '../estado.dart';
import 'calendario.dart';
import 'grupo.dart';
import 'hoje.dart';
import 'mais.dart';
import 'progresso.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _aba = 0;

  void irPara(int aba) => setState(() => _aba = aba);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Estado.i, builder: (context, _) => _conteudo());
  }

  Widget _conteudo() {
    final avisos = Estado.i.avisosPendentes;
    return Scaffold(
      body: IndexedStack(
        index: _aba,
        children: [
          TelaHoje(irPara: irPara),
          const TelaCalendario(),
          const TelaProgresso(),
          const TelaGrupo(),
          const TelaMais(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: irPara,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Hoje'),
          NavigationDestination(
            icon: Badge(isLabelVisible: avisos > 0, label: Text('$avisos'), child: const Icon(Icons.calendar_month_outlined)),
            selectedIcon: const Icon(Icons.calendar_month),
            label: 'Calendário',
          ),
          const NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progresso'),
          const NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Grupo'),
          const NavigationDestination(icon: Icon(Icons.menu), label: 'Mais'),
        ],
      ),
    );
  }
}
