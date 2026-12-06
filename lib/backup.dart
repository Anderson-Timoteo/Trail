import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'dados/banco.dart';
import 'estado.dart';
import 'util/datas.dart';

/// Backup completo em arquivo JSON (para guardar no Drive, WhatsApp etc.).
class Backup {
  static Future<void> exportar() async {
    final dados = <String, dynamic>{'app': 'trailgrupo-backup', 'v': 1, 'criado': agoraMs()};
    dados['perfil'] = await Banco.db.query('perfil');
    dados['meta'] = await Banco.db.query('meta');
    for (final t in tabelasSync) {
      dados[t] = await Banco.db.query(t);
    }
    final dir = await getTemporaryDirectory();
    final h = DateTime.now();
    final nome = 'trailgrupo_backup_${iso(h)}_${h.hour}${h.minute.toString().padLeft(2, '0')}.json';
    final f = File('${dir.path}/$nome');
    await f.writeAsString(jsonEncode(dados));
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/json')], text: 'Backup do Trail Grupo');
  }

  /// Escolhe o arquivo; devolve os dados lidos (ou null se cancelado).
  static Future<Map<String, dynamic>?> escolher() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (r == null || r.files.isEmpty) return null;
    final f = r.files.first;
    final bytes = f.bytes ?? (f.path == null ? null : await File(f.path!).readAsBytes());
    if (bytes == null) return null;
    final j = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (j['app'] != 'trailgrupo-backup') throw const FormatException('Este arquivo não é um backup do Trail Grupo.');
    return j;
  }

  static Future<void> restaurar(Map<String, dynamic> j) async {
    await Banco.db.transaction((txn) async {
      final perfis = (j['perfil'] as List?) ?? [];
      if (perfis.isNotEmpty) {
        await txn.delete('perfil');
        await txn.insert('perfil', Map<String, Object?>.from(perfis.first as Map));
      }
      for (final m in ((j['meta'] as List?) ?? [])) {
        await txn.insert('meta', Map<String, Object?>.from(m as Map), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final t in tabelasSync) {
        for (final l in ((j[t] as List?) ?? [])) {
          final r = Map<String, Object?>.from(l as Map);
          final ex = await txn.query(t, where: 'id = ?', whereArgs: [r['id']]);
          final novo = ((r['atualizado'] as num?) ?? 0).toInt();
          if (ex.isNotEmpty && novo <= ((ex.first['atualizado'] as num?) ?? 0).toInt()) continue;
          await txn.insert(t, r, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
    await Estado.i.carregar();
  }
}
