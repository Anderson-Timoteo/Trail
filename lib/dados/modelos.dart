// Modelos de dados. Todas as tabelas sincronizadas têm id, grupo_id e atualizado.

double _d(Object? v) => v == null ? 0 : (v as num).toDouble();
double? _dn(Object? v) => v == null ? null : (v as num).toDouble();
int _i(Object? v) => v == null ? 0 : (v as num).toInt();
int? _in(Object? v) => v == null ? null : (v as num).toInt();
bool _b(Object? v) => v != null && (v as num).toInt() == 1;
int _bi(bool b) => b ? 1 : 0;

const niveis = ['iniciante', 'intermediario', 'avancado'];
const nomesNivel = {'iniciante': 'Iniciante', 'intermediario': 'Intermediário', 'avancado': 'Avançado'};

double fatorDoNivel(String nivel) => switch (nivel) {
      'iniciante' => 0.7,
      'avancado' => 1.15,
      _ => 1.0,
    };

const papeis = {'organizador': 'Organizador', 'coorganizador': 'Co-organizador', 'membro': 'Membro'};

/// Perfil do dono do celular (não sincroniza diretamente; vira um Membro no grupo).
class Perfil {
  String id;
  String nome;
  String nivel;
  double longaoKm;
  double kmSemana;
  List<int> dias; // 1 = segunda ... 7 = domingo
  int diaLongao;
  String lesao;
  bool detalhes; // compartilhar FC, calorias e cadência com o grupo

  Perfil({
    required this.id,
    required this.nome,
    this.nivel = 'intermediario',
    this.longaoKm = 8,
    this.kmSemana = 20,
    this.dias = const [2, 3, 4, 5, 6, 7],
    this.diaLongao = 7,
    this.lesao = '',
    this.detalhes = true,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'nome': nome,
        'nivel': nivel,
        'longao_km': longaoKm,
        'km_semana': kmSemana,
        'dias': dias.join(','),
        'dia_longao': diaLongao,
        'lesao': lesao,
        'detalhes': _bi(detalhes),
      };

  factory Perfil.fromMap(Map<String, Object?> m) => Perfil(
        id: m['id'] as String,
        nome: m['nome'] as String,
        nivel: m['nivel'] as String,
        longaoKm: _d(m['longao_km']),
        kmSemana: _d(m['km_semana']),
        dias: (m['dias'] as String).isEmpty
            ? <int>[]
            : (m['dias'] as String).split(',').map(int.parse).toList(),
        diaLongao: _i(m['dia_longao']),
        lesao: (m['lesao'] as String?) ?? '',
        detalhes: _b(m['detalhes']),
      );
}

class Grupo {
  String id;
  String nome;
  String organizadorId;
  String codigo;
  int atualizado;

  Grupo({required this.id, required this.nome, required this.organizadorId, required this.codigo, required this.atualizado});

  Map<String, Object?> toMap() =>
      {'id': id, 'grupo_id': id, 'nome': nome, 'organizador_id': organizadorId, 'codigo': codigo, 'atualizado': atualizado};

  factory Grupo.fromMap(Map<String, Object?> m) => Grupo(
        id: m['id'] as String,
        nome: m['nome'] as String,
        organizadorId: m['organizador_id'] as String,
        codigo: m['codigo'] as String,
        atualizado: _i(m['atualizado']),
      );
}

class Membro {
  String id; // = id do perfil do celular dele
  String grupoId;
  String nome;
  String nivel;
  double fator;
  String papel;
  bool detalhes;
  int atualizado;

  Membro({
    required this.id,
    required this.grupoId,
    required this.nome,
    required this.nivel,
    required this.fator,
    required this.papel,
    required this.detalhes,
    required this.atualizado,
  });

  bool get organiza => papel == 'organizador' || papel == 'coorganizador';

  Map<String, Object?> toMap() => {
        'id': '${grupoId}_$id',
        'membro_id': id,
        'grupo_id': grupoId,
        'nome': nome,
        'nivel': nivel,
        'fator': fator,
        'papel': papel,
        'detalhes': _bi(detalhes),
        'atualizado': atualizado,
      };

  factory Membro.fromMap(Map<String, Object?> m) => Membro(
        id: m['membro_id'] as String,
        grupoId: m['grupo_id'] as String,
        nome: m['nome'] as String,
        nivel: m['nivel'] as String,
        fator: _d(m['fator']),
        papel: m['papel'] as String,
        detalhes: _b(m['detalhes']),
        atualizado: _i(m['atualizado']),
      );
}

class Objetivo {
  String id;
  String grupoId;
  String nome;
  String data; // aaaa-mm-dd
  String modalidade; // trail | rua
  double distancia;
  int dmais;
  String tempoAlvo;
  int atualizado;

  Objetivo({
    required this.id,
    required this.grupoId,
    required this.nome,
    required this.data,
    required this.modalidade,
    required this.distancia,
    required this.dmais,
    this.tempoAlvo = '',
    required this.atualizado,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'grupo_id': grupoId,
        'nome': nome,
        'data': data,
        'modalidade': modalidade,
        'distancia': distancia,
        'dmais': dmais,
        'tempo_alvo': tempoAlvo,
        'atualizado': atualizado,
      };

  factory Objetivo.fromMap(Map<String, Object?> m) => Objetivo(
        id: m['id'] as String,
        grupoId: m['grupo_id'] as String,
        nome: m['nome'] as String,
        data: m['data'] as String,
        modalidade: m['modalidade'] as String,
        distancia: _d(m['distancia']),
        dmais: _i(m['dmais']),
        tempoAlvo: (m['tempo_alvo'] as String?) ?? '',
        atualizado: _i(m['atualizado']),
      );
}

class Plano {
  String id;
  String grupoId;
  String objetivoId;
  int versao;
  String origem; // gerado | modelo
  int atualizado;

  Plano({required this.id, required this.grupoId, required this.objetivoId, required this.versao, required this.origem, required this.atualizado});

  Map<String, Object?> toMap() =>
      {'id': id, 'grupo_id': grupoId, 'objetivo_id': objetivoId, 'versao': versao, 'origem': origem, 'atualizado': atualizado};

  factory Plano.fromMap(Map<String, Object?> m) => Plano(
        id: m['id'] as String,
        grupoId: m['grupo_id'] as String,
        objetivoId: m['objetivo_id'] as String,
        versao: _i(m['versao']),
        origem: m['origem'] as String,
        atualizado: _i(m['atualizado']),
      );
}

/// Sessão do plano-base do grupo (volume de referência = nível intermediário).
class SessaoBase {
  String id;
  String grupoId;
  String planoId;
  String data;
  int semana;
  String fase;
  String tipo;
  String categoria; // corrida | academia | descanso | prova
  String detalhe;
  double km;
  int dmais;
  int? rpe;
  int? duracaoMin;
  bool emGrupo;
  String localHora;
  bool removida;
  int atualizado;

  SessaoBase({
    required this.id,
    required this.grupoId,
    required this.planoId,
    required this.data,
    required this.semana,
    required this.fase,
    required this.tipo,
    required this.categoria,
    required this.detalhe,
    required this.km,
    required this.dmais,
    this.rpe,
    this.duracaoMin,
    this.emGrupo = false,
    this.localHora = '',
    this.removida = false,
    required this.atualizado,
  });

  DateTime get dia => DateTime.parse(data);

  Map<String, Object?> toMap() => {
        'id': id,
        'grupo_id': grupoId,
        'plano_id': planoId,
        'data': data,
        'semana': semana,
        'fase': fase,
        'tipo': tipo,
        'categoria': categoria,
        'detalhe': detalhe,
        'km': km,
        'dmais': dmais,
        'rpe': rpe,
        'duracao_min': duracaoMin,
        'em_grupo': _bi(emGrupo),
        'local_hora': localHora,
        'removida': _bi(removida),
        'atualizado': atualizado,
      };

  factory SessaoBase.fromMap(Map<String, Object?> m) => SessaoBase(
        id: m['id'] as String,
        grupoId: m['grupo_id'] as String,
        planoId: m['plano_id'] as String,
        data: m['data'] as String,
        semana: _i(m['semana']),
        fase: m['fase'] as String,
        tipo: m['tipo'] as String,
        categoria: m['categoria'] as String,
        detalhe: m['detalhe'] as String,
        km: _d(m['km']),
        dmais: _i(m['dmais']),
        rpe: _in(m['rpe']),
        duracaoMin: _in(m['duracao_min']),
        emGrupo: _b(m['em_grupo']),
        localHora: (m['local_hora'] as String?) ?? '',
        removida: _b(m['removida']),
        atualizado: _i(m['atualizado']),
      );
}

/// Cópia personalizada de uma sessão para um membro.
class Ajuste {
  String membroId;
  String grupoId;
  String sessaoId;
  String tipo;
  String detalhe;
  double km;
  int dmais;
  int? rpe;
  int? duracaoMin;
  int baseAtualizado; // versão da sessão-base quando foi personalizada
  bool removida;
  int atualizado;

  Ajuste({
    required this.membroId,
    required this.grupoId,
    required this.sessaoId,
    required this.tipo,
    required this.detalhe,
    required this.km,
    required this.dmais,
    this.rpe,
    this.duracaoMin,
    required this.baseAtualizado,
    this.removida = false,
    required this.atualizado,
  });

  String get id => '${membroId}_$sessaoId';

  Map<String, Object?> toMap() => {
        'id': id,
        'membro_id': membroId,
        'grupo_id': grupoId,
        'sessao_id': sessaoId,
        'tipo': tipo,
        'detalhe': detalhe,
        'km': km,
        'dmais': dmais,
        'rpe': rpe,
        'duracao_min': duracaoMin,
        'base_atualizado': baseAtualizado,
        'removida': _bi(removida),
        'atualizado': atualizado,
      };

  factory Ajuste.fromMap(Map<String, Object?> m) => Ajuste(
        membroId: m['membro_id'] as String,
        grupoId: m['grupo_id'] as String,
        sessaoId: m['sessao_id'] as String,
        tipo: m['tipo'] as String,
        detalhe: m['detalhe'] as String,
        km: _d(m['km']),
        dmais: _i(m['dmais']),
        rpe: _in(m['rpe']),
        duracaoMin: _in(m['duracao_min']),
        baseAtualizado: _i(m['base_atualizado']),
        removida: _b(m['removida']),
        atualizado: _i(m['atualizado']),
      );
}

const statusNomes = {'feito': 'Feito', 'parcial': 'Parcial', 'nao': 'Não feito'};

/// Treino realizado (registro manual).
class Atividade {
  String id;
  String membroId;
  String grupoId;
  String? sessaoId; // null = treino extra
  String data;
  String status; // feito | parcial | nao
  String tipo;
  double? km;
  int? duracaoSeg;
  int? dmais;
  int? dmenos;
  int? fcMedia;
  int? fcMax;
  int? rpe;
  int? calorias;
  int? cadencia;
  bool dor;
  String dorLocal;
  String obs;
  bool removida;
  int atualizado;

  Atividade({
    required this.id,
    required this.membroId,
    required this.grupoId,
    this.sessaoId,
    required this.data,
    required this.status,
    this.tipo = '',
    this.km,
    this.duracaoSeg,
    this.dmais,
    this.dmenos,
    this.fcMedia,
    this.fcMax,
    this.rpe,
    this.calorias,
    this.cadencia,
    this.dor = false,
    this.dorLocal = '',
    this.obs = '',
    this.removida = false,
    required this.atualizado,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'membro_id': membroId,
        'grupo_id': grupoId,
        'sessao_id': sessaoId,
        'data': data,
        'status': status,
        'tipo': tipo,
        'km': km,
        'duracao_seg': duracaoSeg,
        'dmais': dmais,
        'dmenos': dmenos,
        'fc_media': fcMedia,
        'fc_max': fcMax,
        'rpe': rpe,
        'calorias': calorias,
        'cadencia': cadencia,
        'dor': _bi(dor),
        'dor_local': dorLocal,
        'obs': obs,
        'removida': _bi(removida),
        'atualizado': atualizado,
      };

  factory Atividade.fromMap(Map<String, Object?> m) => Atividade(
        id: m['id'] as String,
        membroId: m['membro_id'] as String,
        grupoId: m['grupo_id'] as String,
        sessaoId: m['sessao_id'] as String?,
        data: m['data'] as String,
        status: m['status'] as String,
        tipo: (m['tipo'] as String?) ?? '',
        km: _dn(m['km']),
        duracaoSeg: _in(m['duracao_seg']),
        dmais: _in(m['dmais']),
        dmenos: _in(m['dmenos']),
        fcMedia: _in(m['fc_media']),
        fcMax: _in(m['fc_max']),
        rpe: _in(m['rpe']),
        calorias: _in(m['calorias']),
        cadencia: _in(m['cadencia']),
        dor: _b(m['dor']),
        dorLocal: (m['dor_local'] as String?) ?? '',
        obs: (m['obs'] as String?) ?? '',
        removida: _b(m['removida']),
        atualizado: _i(m['atualizado']),
      );
}

class Historico {
  String id;
  String grupoId;
  String autorId;
  String autorNome;
  String descricao;
  int atualizado; // = quando

  Historico({required this.id, required this.grupoId, required this.autorId, required this.autorNome, required this.descricao, required this.atualizado});

  Map<String, Object?> toMap() =>
      {'id': id, 'grupo_id': grupoId, 'autor_id': autorId, 'autor_nome': autorNome, 'descricao': descricao, 'atualizado': atualizado};

  factory Historico.fromMap(Map<String, Object?> m) => Historico(
        id: m['id'] as String,
        grupoId: m['grupo_id'] as String,
        autorId: m['autor_id'] as String,
        autorNome: (m['autor_nome'] as String?) ?? '',
        descricao: m['descricao'] as String,
        atualizado: _i(m['atualizado']),
      );
}

const emojisReacao = ['👏', '🔥', '💪'];

class Reacao {
  String atividadeId;
  String membroId;
  String grupoId;
  String emoji;
  bool removida;
  int atualizado;

  Reacao({required this.atividadeId, required this.membroId, required this.grupoId, required this.emoji, this.removida = false, required this.atualizado});

  String get id => '${atividadeId}_$membroId';

  Map<String, Object?> toMap() => {
        'id': id,
        'atividade_id': atividadeId,
        'membro_id': membroId,
        'grupo_id': grupoId,
        'emoji': emoji,
        'removida': _bi(removida),
        'atualizado': atualizado,
      };

  factory Reacao.fromMap(Map<String, Object?> m) => Reacao(
        atividadeId: m['atividade_id'] as String,
        membroId: m['membro_id'] as String,
        grupoId: m['grupo_id'] as String,
        emoji: m['emoji'] as String,
        removida: _b(m['removida']),
        atualizado: _i(m['atualizado']),
      );
}

/// Sessão como o membro deve executar: base × fator do nível, ou a cópia personalizada.
class SessaoEfetiva {
  final SessaoBase base;
  final String tipo;
  final String detalhe;
  final double km;
  final int dmais;
  final int? rpe;
  final int? duracaoMin;
  final bool personalizada;
  final bool aviso; // organizador mudou a base depois da personalização

  SessaoEfetiva({
    required this.base,
    required this.tipo,
    required this.detalhe,
    required this.km,
    required this.dmais,
    this.rpe,
    this.duracaoMin,
    this.personalizada = false,
    this.aviso = false,
  });

  String get categoria => base.categoria;
  DateTime get dia => base.dia;
}
