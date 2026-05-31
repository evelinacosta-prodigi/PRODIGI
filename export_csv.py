"""
PRODIGI — Export de Dados Anonimizados em CSV
Autora: Evelina Costa

Este script exporta dados de episódios de forma anonimizada para análise
e treino do modelo de IA, cumprindo os requisitos do RGPD.

O que é removido (dados identificativos):
  - NumeroUtente (substituído por ID sintético)
  - Localidade do utente

O que é mantido (dados analíticos):
  - Duração do episódio em minutos
  - Hora e dia de entrada
  - Prioridade de triagem
  - Estado final
  - Hospital (sem dados do doente)

Como correr:
  python export_csv.py

Gera dois ficheiros:
  episodios_anonimos.csv  — para análise e treino da IA
  relatorio_stats.csv     — estatísticas agregadas por hospital
"""

import psycopg2
from psycopg2.extras import RealDictCursor
import csv
import hashlib
import os
import json
from datetime import datetime
from dotenv import load_dotenv

load_dotenv()

# ── Ligação à base de dados ───────────────────────────────────
DB_CONFIG = {
    'host':     os.getenv('DB_HOST',     'localhost'),
    'port':     os.getenv('DB_PORT',     5432),
    'dbname':   os.getenv('DB_NAME',     'hospitalfdb'),
    'user':     os.getenv('DB_USER',     'postgres'),
    'password': os.getenv('DB_PASSWORD', '')
}

def get_conn():
    return psycopg2.connect(**DB_CONFIG, cursor_factory=RealDictCursor)

def pseudonimizar(numero_utente):
    """
    Substitui o número de utente real por um ID sintético.
    Usa SHA-256 com um salt fixo para garantir consistência
    (o mesmo utente tem sempre o mesmo ID sintético).
    Desta forma podemos contar episódios por utente sem saber quem é.
    """
    salt = "prodigi-anon-2026"
    h = hashlib.sha256(f"{salt}{numero_utente}".encode()).hexdigest()
    return "UID-" + h[:12].upper()

def exportar_episodios_csv():
    """
    Exporta episódios concluídos em formato anonimizado.
    Só inclui episódios com DataHoraSaida preenchida.
    """
    print("A exportar episódios anonimizados...")

    conn = get_conn()
    cur = conn.cursor()

    cur.execute("""
        SELECT
            e.CodEpisodio,
            e.NomeHospital,
            e.Estado,
            e.DataHoraEntrada,
            e.DataHoraSaida,
            EXTRACT(EPOCH FROM (e.DataHoraSaida - e.DataHoraEntrada)) / 60
                                                    AS duracao_minutos,
            EXTRACT(HOUR FROM e.DataHoraEntrada)    AS hora_entrada,
            EXTRACT(DOW  FROM e.DataHoraEntrada)    AS dia_semana,
            u.Sexo,
            u.IdadeAtual,
            e.NumeroUtente,
            a.Prioridade,
            COUNT(a2.dataentrada)                   AS num_atos
        FROM Episodio e
        JOIN Utente u ON e.NumeroUtente = u.NumeroUtente
        LEFT JOIN Ato a ON a.codepisodio = e.CodEpisodio
                       AND a.nometipo = 'Triagem'
                       AND a.nomehospital = e.NomeHospital
        LEFT JOIN Ato a2 ON a2.codepisodio = e.CodEpisodio
        WHERE e.DataHoraSaida IS NOT NULL
        GROUP BY e.CodEpisodio, e.NomeHospital, e.Estado,
                 e.DataHoraEntrada, e.DataHoraSaida,
                 u.Sexo, u.IdadeAtual, e.NumeroUtente, a.Prioridade
        ORDER BY e.CodEpisodio
    """)

    episodios = cur.fetchall()

    if not episodios:
        print("Sem episódios concluídos para exportar.")
        conn.close()
        return 0

    # Nomes das colunas no CSV — sem campos identificativos
    campos = [
        'id_anonimo',          # ID sintético (hash do NumeroUtente)
        'hospital',            # Nome do hospital
        'estado_final',        # Alta / Internado / Transferido
        'hora_entrada',        # Hora do dia (0-23)
        'dia_semana',          # 0=Domingo ... 6=Sábado
        'duracao_minutos',     # Variável alvo para IA
        'sexo',                # H / M
        'idade',               # Idade do utente
        'prioridade_triagem',  # 1-5 Manchester (NULL se sem triagem)
        'num_atos',            # Número de atos clínicos no episódio
    ]

    nome_ficheiro = f"episodios_anonimos_{datetime.now().strftime('%Y%m%d_%H%M')}.csv"

    with open(nome_ficheiro, 'w', newline='', encoding='utf-8') as f:
        writer = csv.writer(f)
        writer.writerow(campos)

        for ep in episodios:
            writer.writerow([
                pseudonimizar(ep['numeroutente']),
                ep['nomehospital'],
                ep['estado'],
                int(ep['hora_entrada'] or 0),
                int(ep['dia_semana'] or 0),
                round(float(ep['duracao_minutos'] or 0), 1),
                ep['sexo'] or '',
                ep['idadeatual'] or '',
                ep['prioridade'] or '',
                int(ep['num_atos'] or 0),
            ])

    print(f"✓ {len(episodios)} episódios exportados → {nome_ficheiro}")
    conn.close()
    return len(episodios), nome_ficheiro

def exportar_stats_csv():
    """
    Exporta estatísticas agregadas por hospital.
    Não contém dados de utentes — só métricas operacionais.
    """
    print("A calcular estatísticas por hospital...")

    conn = get_conn()
    cur = conn.cursor()

    cur.execute("""
        SELECT
            e.NomeHospital                                          AS hospital,
            COUNT(*)                                                AS total_episodios,
            COUNT(*) FILTER (WHERE e.Estado = 'Alta')              AS total_altas,
            COUNT(*) FILTER (WHERE e.Estado = 'Internado')         AS total_internamentos,
            COUNT(*) FILTER (WHERE e.Estado = 'Em Curso')          AS em_curso,
            ROUND(AVG(
                EXTRACT(EPOCH FROM (e.DataHoraSaida - e.DataHoraEntrada)) / 60
            )::numeric, 1)                                         AS duracao_media_min,
            ROUND(AVG(a.Prioridade)::numeric, 2)                   AS prioridade_media,
            COUNT(DISTINCT e.NumeroUtente)                         AS utentes_distintos
        FROM Episodio e
        LEFT JOIN Ato a ON a.codepisodio = e.CodEpisodio
                       AND a.nometipo = 'Triagem'
        GROUP BY e.NomeHospital
        ORDER BY total_episodios DESC
    """)


    stats = cur.fetchall()

    campos = [
        'hospital',
        'total_episodios',
        'total_altas',
        'total_internamentos',
        'em_curso',
        'duracao_media_minutos',
        'prioridade_media_triagem',
        'utentes_distintos',
    ]

    nome_ficheiro = f"relatorio_stats_{datetime.now().strftime('%Y%m%d_%H%M')}.csv"

    with open(nome_ficheiro, 'w', newline='', encoding='utf-8') as f:
        writer = csv.writer(f)
        writer.writerow(campos)
        for s in stats:
            writer.writerow([
                s['hospital'],
                s['total_episodios'],
                s['total_altas'],
                s['total_internamentos'],
                s['em_curso'],
                s['duracao_media_min'] or 'N/A',
                s['prioridade_media'] or 'N/A',
                s['utentes_distintos'],
            ])

    print(f"✓ {len(stats)} hospitais → {nome_ficheiro}")
    conn.close()
    return len(stats), nome_ficheiro

def registar_log(n_registos, tipo):
    """Regista a exportação na tabela LogAnonimizacao para auditoria RGPD."""
    try:
        conn = get_conn()
        cur = conn.cursor()
        # Usa o id 1 (admin) como utilizador do export via script
        cur.execute("""
            INSERT INTO LogAnonimizacao (IdUtilizador, TipoExportacao, NumRegistos)
            VALUES (1, %s, %s)
        """, (tipo, n_registos))
        conn.commit()
        conn.close()
        print(f"✓ Export registado em LogAnonimizacao (RGPD)")
    except Exception as e:
        print(f"  Aviso: não foi possível registar o log — {e}")

# ── MAIN ─────────────────────────────────────────────────────
if __name__ == '__main__':
    print("=" * 55)
    print("  PRODIGI — Export de Dados Anonimizados")
    print("  Autora: Evelina Costa")
    print("=" * 55)
    print()

    # 1. Export episódios anonimizados (para IA)
    resultado = exportar_episodios_csv()
    if resultado:
        n, ficheiro = resultado
        registar_log(n, 'CSV_episodios_anonimos')

    print()

    # 2. Export estatísticas por hospital
    resultado2 = exportar_stats_csv()
    if resultado2:
        n2, ficheiro2 = resultado2
        registar_log(n2, 'CSV_stats_hospitais')

    print()
    print("=" * 55)
    print("  Export concluído!")
    print("  Ficheiros gerados na pasta C:\\prodigi\\")
    print("=" * 55)
