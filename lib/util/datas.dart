// Utilitários de data, número e formatação em português.

const diasSemana = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
const diasCurtos = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
const meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'
];

String _2(int n) => n.toString().padLeft(2, '0');

/// Data no formato aaaa-mm-dd (usado no banco).
String iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_2(d.month)}-${_2(d.day)}';

DateTime parseIso(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime hoje() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime somaDias(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Segunda-feira da semana da data.
DateTime segundaDa(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

int diasEntre(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

String fmtCurta(DateTime d) => '${_2(d.day)}/${_2(d.month)}';
String fmtCompleta(DateTime d) => '${_2(d.day)}/${_2(d.month)}/${d.year}';
String fmtLonga(DateTime d) => '${diasSemana[d.weekday - 1]}, ${d.day} de ${meses[d.month - 1]}';
String fmtMesAno(DateTime d) => '${meses[d.month - 1][0].toUpperCase()}${meses[d.month - 1].substring(1)} ${d.year}';

int agoraMs() => DateTime.now().millisecondsSinceEpoch;

/// Número com vírgula, sem ",0" no fim.
String fmtNum(num? v, [int casas = 1]) {
  if (v == null) return '–';
  var s = v.toStringAsFixed(casas);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s.replaceAll('.', ',');
}

String fmtDuracao(int? seg) {
  if (seg == null || seg <= 0) return '–';
  final h = seg ~/ 3600, m = (seg % 3600) ~/ 60, s = seg % 60;
  return h > 0 ? '${h}h${_2(m)}' : '$m:${_2(s)}';
}

String fmtDuracaoMin(int? min) {
  if (min == null || min <= 0) return '–';
  final h = min ~/ 60, m = min % 60;
  return h > 0 ? '${h}h${_2(m)}' : '$m min';
}

/// Ritmo em min/km.
String fmtRitmo(double? km, int? seg) {
  if (km == null || seg == null || km <= 0 || seg <= 0) return '–';
  final s = (seg / km).round();
  return '${s ~/ 60}:${_2(s % 60)} /km';
}

double? lerNum(String s) {
  final t = s.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

int? lerInt(String s) {
  final v = lerNum(s);
  return v?.round();
}

double arred(double v, double passo) => (v / passo).round() * passo;
