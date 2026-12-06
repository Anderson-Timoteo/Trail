import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Tabelas que viajam entre celulares na sincronização e no backup.
const tabelasSync = [
  'grupo',
  'membro',
  'objetivo',
  'plano',
  'sessao_base',
  'ajuste',
  'atividade',
  'historico',
  'reacao',
];

class Banco {
  static late Database db;

  static Future<void> abrir() async {
    final dir = await getDatabasesPath();
    db = await openDatabase(
      p.join(dir, 'trail_grupo.db'),
      version: 1,
      onCreate: (d, v) async {
        final b = d.batch();
        b.execute('CREATE TABLE meta (chave TEXT PRIMARY KEY, valor TEXT)');
        b.execute('''CREATE TABLE perfil (
          id TEXT PRIMARY KEY, nome TEXT, nivel TEXT, longao_km REAL, km_semana REAL,
          dias TEXT, dia_longao INTEGER, lesao TEXT, detalhes INTEGER)''');
        b.execute('''CREATE TABLE grupo (
          id TEXT PRIMARY KEY, grupo_id TEXT, nome TEXT, organizador_id TEXT, codigo TEXT,
          atualizado INTEGER)''');
        b.execute('''CREATE TABLE membro (
          id TEXT PRIMARY KEY, membro_id TEXT, grupo_id TEXT, nome TEXT, nivel TEXT, fator REAL,
          papel TEXT, detalhes INTEGER, atualizado INTEGER)''');
        b.execute('''CREATE TABLE objetivo (
          id TEXT PRIMARY KEY, grupo_id TEXT, nome TEXT, data TEXT, modalidade TEXT,
          distancia REAL, dmais INTEGER, tempo_alvo TEXT, atualizado INTEGER)''');
        b.execute('''CREATE TABLE plano (
          id TEXT PRIMARY KEY, grupo_id TEXT, objetivo_id TEXT, versao INTEGER, origem TEXT,
          atualizado INTEGER)''');
        b.execute('''CREATE TABLE sessao_base (
          id TEXT PRIMARY KEY, grupo_id TEXT, plano_id TEXT, data TEXT, semana INTEGER, fase TEXT,
          tipo TEXT, categoria TEXT, detalhe TEXT, km REAL, dmais INTEGER, rpe INTEGER,
          duracao_min INTEGER, em_grupo INTEGER, local_hora TEXT, removida INTEGER,
          atualizado INTEGER)''');
        b.execute('''CREATE TABLE ajuste (
          id TEXT PRIMARY KEY, membro_id TEXT, grupo_id TEXT, sessao_id TEXT, tipo TEXT,
          detalhe TEXT, km REAL, dmais INTEGER, rpe INTEGER, duracao_min INTEGER,
          base_atualizado INTEGER, removida INTEGER, atualizado INTEGER)''');
        b.execute('''CREATE TABLE atividade (
          id TEXT PRIMARY KEY, membro_id TEXT, grupo_id TEXT, sessao_id TEXT, data TEXT,
          status TEXT, tipo TEXT, km REAL, duracao_seg INTEGER, dmais INTEGER, dmenos INTEGER,
          fc_media INTEGER, fc_max INTEGER, rpe INTEGER, calorias INTEGER, cadencia INTEGER,
          dor INTEGER, dor_local TEXT, obs TEXT, removida INTEGER, atualizado INTEGER)''');
        b.execute('''CREATE TABLE historico (
          id TEXT PRIMARY KEY, grupo_id TEXT, autor_id TEXT, autor_nome TEXT, descricao TEXT,
          atualizado INTEGER)''');
        b.execute('''CREATE TABLE reacao (
          id TEXT PRIMARY KEY, atividade_id TEXT, membro_id TEXT, grupo_id TEXT, emoji TEXT,
          removida INTEGER, atualizado INTEGER)''');
        for (final t in ['membro', 'objetivo', 'plano', 'sessao_base', 'ajuste', 'atividade', 'historico', 'reacao']) {
          b.execute('CREATE INDEX idx_${t}_grupo ON $t (grupo_id)');
        }
        await b.commit(noResult: true);
      },
    );
  }

  static Future<String?> meta(String chave) async {
    final r = await db.query('meta', where: 'chave = ?', whereArgs: [chave]);
    return r.isEmpty ? null : r.first['valor'] as String?;
  }

  static Future<void> setMeta(String chave, String? valor) async {
    if (valor == null) {
      await db.delete('meta', where: 'chave = ?', whereArgs: [chave]);
    } else {
      await db.insert('meta', {'chave': chave, 'valor': valor}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Future<void> salvar(String tabela, Map<String, Object?> linha) =>
      db.insert(tabela, linha, conflictAlgorithm: ConflictAlgorithm.replace);

  static Future<List<Map<String, Object?>>> doGrupo(String tabela, String grupoId) =>
      db.query(tabela, where: 'grupo_id = ?', whereArgs: [grupoId]);
}
