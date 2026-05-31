# =============================================================================
# PRODIGI — Sistema Integrado de Apoio à Gestão de Urgências Hospitalares
# Grupo 5
# Ficheiro: fix_passwords.py
#
# O que faz:
#   Este script percorre todos os utilizadores na base de dados e substitui
#   o hash temporário (placeholder) pela hash bcrypt correta da password real.
#
# Porquê é necessário:
#   O ficheiro populateDB.sql insere utilizadores com um hash falso para
#   evitar guardar passwords em texto simples num ficheiro SQL versionado.
#   Este script é o passo seguinte obrigatório — sem ele, NINGUÉM consegue
#   fazer login no sistema.
#
# Como correr:
#   python fix_passwords.py
#
# Pré-requisito:
#   pip install bcrypt psycopg2-binary python-dotenv
# =============================================================================

import bcrypt          # para criar hashes seguros das passwords
import psycopg2        # para ligar ao PostgreSQL
from dotenv import load_dotenv  # para ler as credenciais do ficheiro .env
import os

# -----------------------------------------------------------------------------
# 1. CARREGAR AS CREDENCIAIS DO FICHEIRO .env
#    O .env contém: DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD
#    Nunca escrevemos credenciais diretamente no código!
# -----------------------------------------------------------------------------
load_dotenv()

# -----------------------------------------------------------------------------
# 2. DEFINIR AS PASSWORDS DE CADA UTILIZADOR
#
#    Formato: { 'username': 'password_em_texto_simples' }
#
#    ATENÇÃO: Este dicionário só existe aqui em memória durante a execução.
#    As passwords NUNCA ficam guardadas — o script calcula o hash e guarda
#    apenas o hash na base de dados.
# -----------------------------------------------------------------------------
PASSWORDS = {
    'admin':       'admin123',
    'dr.silva':    'medico123',
    'dr.costa':    'medico123',
    'dr.ferreira': 'medico123',
    'dr.santos':   'medico123',
    'enf.ana':     'enfermeiro123',
    'enf.joao':    'enfermeiro123',
    'rececao1':    'recepcao123',
    'rececao2':    'recepcao123',
}

# -----------------------------------------------------------------------------
# 3. FUNÇÃO QUE CRIA O HASH BCRYPT
#
#    bcrypt.hashpw() recebe a password em bytes e um "salt" gerado
#    automaticamente. O salt garante que dois utilizadores com a mesma
#    password ficam com hashes diferentes — isto é uma boa prática de
#    segurança essencial.
#
#    O resultado é uma string como:
#    $2b$12$eImiTXuWVxfM37uY4JANjQ...
#    ^   ^  ^--- parte aleatória (salt + hash)
#    |   |------ fator de custo (12 = moderado, seguro)
#    |---------- versão do algoritmo
# -----------------------------------------------------------------------------
def criar_hash(password: str) -> str:
    salt = bcrypt.gensalt(rounds=12)                    # gera salt aleatório
    hash_bytes = bcrypt.hashpw(password.encode(), salt) # calcula o hash
    return hash_bytes.decode()                          # converte para string


# -----------------------------------------------------------------------------
# 4. LIGAR À BASE DE DADOS
#
#    psycopg2.connect() abre uma ligação ao PostgreSQL.
#    Usamos as variáveis do .env para não expor credenciais no código.
# -----------------------------------------------------------------------------
def ligar_bd():
    return psycopg2.connect(
        host=os.getenv('DB_HOST', 'localhost'),
        port=os.getenv('DB_PORT', 5432),
        dbname=os.getenv('DB_NAME', 'hospitalfdb'),
        user=os.getenv('DB_USER', 'postgres'),
        password=os.getenv('DB_PASSWORD', '')
    )


# -----------------------------------------------------------------------------
# 5. SCRIPT PRINCIPAL
# -----------------------------------------------------------------------------
def main():
    print("=" * 55)
    print("  PRODIGI — fix_passwords.py")
    print("  A corrigir hashes bcrypt na base de dados...")
    print("=" * 55)

    # Ligar à base de dados
    try:
        conn = ligar_bd()
        cur = conn.cursor()
        print("\n  Ligacao à base de dados: OK\n")
    except Exception as e:
        print(f"\n  ERRO ao ligar à base de dados: {e}")
        print("  Verifica se o PostgreSQL está a correr e se o .env está correto.")
        return

    atualizados = 0
    erros = 0

    # Para cada utilizador definido acima...
    for username, password in PASSWORDS.items():

        # Criar o hash bcrypt para esta password
        novo_hash = criar_hash(password)

        # Atualizar o hash na base de dados para este utilizador
        # O %s é um placeholder seguro do psycopg2 — evita SQL injection
        try:
            cur.execute(
                "UPDATE Utilizador SET PasswordHash = %s WHERE Username = %s",
                (novo_hash, username)
            )

            # cur.rowcount diz quantas linhas foram afetadas
            # Se for 0, o utilizador não existe na base de dados
            if cur.rowcount == 0:
                print(f"  AVISO: utilizador '{username}' não encontrado na BD.")
                erros += 1
            else:
                print(f"  OK  {username:15s}  →  hash atualizado")
                atualizados += 1

        except Exception as e:
            print(f"  ERRO ao atualizar '{username}': {e}")
            erros += 1

    # Confirmar todas as alterações de uma vez (transação atómica)
    # Se algo correr mal antes do commit(), nada fica gravado — segurança total
    conn.commit()

    # Fechar ligação (boa prática — liberta recursos)
    cur.close()
    conn.close()

    # Resumo final
    print("\n" + "=" * 55)
    print(f"  Concluído: {atualizados} utilizadores atualizados, {erros} erros.")
    if erros == 0:
        print("  Podes agora correr:  python app.py")
    print("=" * 55)


# Ponto de entrada do script
# Este bloco só corre quando executas diretamente: python fix_passwords.py
# Se alguém importar este ficheiro noutro módulo, o main() NÃO corre.
if __name__ == '__main__':
    main()
