# =============================================================================
# PRODIGI — Sistema Integrado de Apoio à Gestão de Urgências Hospitalares
# Autora: Evelina Costa
# Ficheiro: app.py
# Descrição: Servidor principal Flask com todos os endpoints REST.
#
# Como correr:
#   python app.py
#
# Pré-requisitos:
#   pip install flask flask-cors psycopg2-binary bcrypt pyjwt python-dotenv scikit-learn joblib cryptography
# =============================================================================


# -----------------------------------------------------------------------------
# PARTE 1 — IMPORTS E CONFIGURAÇÃO
#
# Importamos todas as bibliotecas antes de começar — como preparar as
# ferramentas em cima da bancada antes de iniciar uma cirurgia.
# -----------------------------------------------------------------------------

from flask import Flask, request, jsonify
from flask_cors import CORS
import psycopg2
from psycopg2.extras import RealDictCursor
import bcrypt

# jwt — JSON Web Token
# Aprendemos em Cryptography 102 que um MAC (Message Authentication Code)
# garante autenticidade e integridade de uma mensagem.
# O JWT usa internamente HMAC-SHA256 — que é exatamente um MAC!
# Ou seja, o "token de sessão" que emitimos após login é, na prática,
# uma mensagem assinada com um MAC para garantir que não foi adulterada.
import jwt

from datetime import datetime, timedelta, timezone
import os
from functools import wraps
from dotenv import load_dotenv
import json
import hashlib  # SHA-256 — função de hash unidirecional (Cryptography 102)
import base64   # Codificação Base64 — aprendida nas APs de cifra de bloco

# Módulo de criptografia — para cifra AES-CBC (aprendida nas APs de cifra simétrica)
# AES em modo CBC: cada bloco cifrado depende do bloco anterior (encadeamento),
# o que elimina as vulnerabilidades do modo ECB (padrões visíveis).
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives import padding


# -----------------------------------------------------------------------------
# CARREGAR O FICHEIRO .env
# -----------------------------------------------------------------------------
load_dotenv()


# -----------------------------------------------------------------------------
# CRIAR A APLICAÇÃO FLASK
# -----------------------------------------------------------------------------
app = Flask(__name__)
CORS(app)


# -----------------------------------------------------------------------------
# CHAVE SECRETA PARA O JWT (MAC)
#
# Esta chave é o "segredo partilhado" usado pelo HMAC-SHA256 para assinar
# os tokens JWT. Quem tiver esta chave pode criar tokens válidos —
# por isso deve ser longa, aleatória e guardada apenas no servidor.
# Nunca deve aparecer no código nem ser partilhada!
# -----------------------------------------------------------------------------
JWT_SECRET = os.getenv('JWT_SECRET', 'prodigi-evelina-2026-secret')
JWT_EXPIRY_HOURS = 8  # duração de um turno hospitalar completo


# -----------------------------------------------------------------------------
# CHAVE AES PARA CIFRA DOS EXPORTS (AES-CBC — 256 bits)
#
# Aprendemos nas aulas que AES-256-CBC é o standard atual para cifra simétrica.
# Esta chave cifra os ficheiros de dados exportados para análise,
# protegendo os dados dos utentes mesmo que o ficheiro caia em mãos erradas.
#
# Em produção esta chave deveria ser gerada com os.urandom(32) e guardada
# num gestor de segredos — nunca em texto no código!
# -----------------------------------------------------------------------------
AES_KEY_HEX = os.getenv('AES_EXPORT_KEY', '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff')
AES_KEY = bytes.fromhex(AES_KEY_HEX)  # 32 bytes = 256 bits


# -----------------------------------------------------------------------------
# CONFIGURAÇÃO DA BASE DE DADOS
# -----------------------------------------------------------------------------
DB_CONFIG = {
    'host':     os.getenv('DB_HOST',     'localhost'),
    'port':     os.getenv('DB_PORT',     5432),
    'dbname':   os.getenv('DB_NAME',     'hospitalfdb'),
    'user':     os.getenv('DB_USER',     'postgres'),
    'password': os.getenv('DB_PASSWORD', '')
}


def get_db_connection():
    """
    Abre uma ligação à base de dados e devolve-a.
    Usamos RealDictCursor para que os resultados venham como
    dicionários {coluna: valor} em vez de tuplos — muito mais legível.
    Abrimos uma ligação por pedido HTTP e fechamos no final.
    """
    conn = psycopg2.connect(**DB_CONFIG, cursor_factory=RealDictCursor)
    return conn


# -----------------------------------------------------------------------------
# FUNÇÕES DE CRIPTOGRAFIA
#
# Estas funções implementam o que aprendemos nas aulas de cifra simétrica
# e funções de hash. São usadas no endpoint de exportação de dados.
# -----------------------------------------------------------------------------

def cifrar_aes_cbc(dados_json: str) -> dict:
    """
    Cifra uma string JSON com AES-256-CBC.

    Aprendemos nas aulas que o modo CBC (Cipher Block Chaining) é seguro
    porque cada bloco cifrado depende do bloco anterior — ao contrário
    do modo ECB onde blocos iguais produzem cifras iguais (vulnerabilidade!).

    O IV (Initialization Vector) é gerado aleatoriamente para cada cifra,
    garantindo que a mesma mensagem cifrada duas vezes produz resultados
    diferentes — isto chama-se "freshness" (Authenticity w/freshness).

    Retorna um dicionário com:
      - iv:      o IV em Base64 (necessário para decifrar)
      - dados:   os dados cifrados em Base64
      - hash_sha256: hash SHA-256 dos dados originais (para verificar integridade)
    """
    # Calcular hash SHA-256 dos dados ANTES de cifrar
    # O destinatário pode verificar a integridade após decifrar
    hash_original = hashlib.sha256(dados_json.encode()).hexdigest()

    # Gerar IV aleatório de 16 bytes (128 bits)
    # Nunca reutilizar o mesmo IV com a mesma chave!
    iv = os.urandom(16)

    # Aplicar padding PKCS7 (AES trabalha com blocos de 16 bytes)
    padder = padding.PKCS7(128).padder()
    dados_padded = padder.update(dados_json.encode()) + padder.finalize()

    # Criar cifra AES-256-CBC e cifrar
    cipher = Cipher(algorithms.AES(AES_KEY), modes.CBC(iv), backend=default_backend())
    encryptor = cipher.encryptor()
    dados_cifrados = encryptor.update(dados_padded) + encryptor.finalize()

    return {
        'iv':          base64.b64encode(iv).decode(),
        'dados':       base64.b64encode(dados_cifrados).decode(),
        'hash_sha256': hash_original,
        'algoritmo':   'AES-256-CBC',
        'nota':        'IV gerado aleatoriamente por exportação (freshness garantida)'
    }


def hash_sha256(texto: str) -> str:
    """
    Calcula o hash SHA-256 de um texto.
    Usado para verificar integridade dos dados exportados.
    Aprendemos em Cryptography 102 que funções de hash são unidirecionais:
    dado o hash, é computacionalmente inviável obter o texto original.
    """
    return hashlib.sha256(texto.encode()).hexdigest()


# -----------------------------------------------------------------------------
# PARTE 2 — AUTENTICAÇÃO E AUTORIZAÇÃO
#
# O fluxo de autenticação usa o que aprendemos nas aulas:
#   1. bcrypt para guardar passwords de forma segura (hash com salt)
#   2. JWT assinado com HMAC-SHA256 (um MAC) para gerir sessões
#
# Fluxo:
#   Frontend → POST /login → bcrypt verifica password → JWT emitido
#   Frontend → GET /episodios (JWT no header) → HMAC valida token → resposta
# -----------------------------------------------------------------------------

def requer_auth(f):
    """
    Decorador que protege um endpoint — só deixa passar pedidos com JWT válido.

    O JWT é verificado com HMAC-SHA256 (MAC):
    se alguém tentar alterar o payload do token, a verificação falha
    porque o MAC já não bate certo com o conteúdo modificado.

    O token vem no header HTTP:
        Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
    """
    @wraps(f)
    def verificar(*args, **kwargs):
        auth_header = request.headers.get('Authorization', '')

        if not auth_header.startswith('Bearer '):
            return jsonify({'erro': 'Acesso negado — é necessário fazer login primeiro'}), 401

        token = auth_header.split(' ')[1]

        try:
            # jwt.decode() verifica a assinatura HMAC-SHA256 e o prazo de validade
            payload = jwt.decode(token, JWT_SECRET, algorithms=['HS256'])
            request.utilizador = payload

        except jwt.ExpiredSignatureError:
            return jsonify({'erro': 'A sessão expirou — por favor faz login novamente'}), 401
        except jwt.InvalidTokenError:
            return jsonify({'erro': 'Token de sessão inválido'}), 401

        return f(*args, **kwargs)

    return verificar


def requer_role(*roles_permitidos):
    """
    Decorador que restringe um endpoint a perfis específicos.

    Uso: @requer_role('admin', 'medico')
    Só administradores e médicos podem aceder.
    """
    def decorador(f):
        @wraps(f)
        @requer_auth
        def verificar_role(*args, **kwargs):
            role_utilizador = request.utilizador.get('role')
            if role_utilizador not in roles_permitidos:
                return jsonify({
                    'erro': f'O teu perfil ({role_utilizador}) não tem permissão para esta operação'
                }), 403
            return f(*args, **kwargs)
        return verificar_role
    return decorador


# -----------------------------------------------------------------------------
# ENDPOINT: POST /login
#
# Autenticação com passwords:
#   - bcrypt.checkpw() verifica a password contra o hash guardado na BD
#   - bcrypt usa salt automático, logo a mesma password produz hashes
#     diferentes em cada utilizador — aprendemos isto em "Authentication
#     with passwords"
#   - Nunca guardamos a password em texto simples!
# -----------------------------------------------------------------------------
@app.route('/login', methods=['POST'])
def login():
    """
    Faz login no sistema.

    Recebe: { "username": "evelina", "password": "minhapassword" }
    Devolve: { "token": "eyJ...", "role": "admin", "username": "evelina" }
    """
    dados = request.get_json()

    if not dados or 'username' not in dados or 'password' not in dados:
        return jsonify({'erro': 'Por favor indica o username e a password'}), 400

    username = dados['username'].strip()
    password = dados['password']

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute(
            "SELECT * FROM Utilizador WHERE Username = %s AND Ativo = TRUE",
            (username,)
        )
        utilizador = cur.fetchone()

        # Damos a mesma mensagem de erro em ambos os casos (utilizador não existe
        # ou password errada) — não revelamos qual dos dois falhou.
        # Isto evita ataques de enumeração de utilizadores.
        if not utilizador:
            return jsonify({'erro': 'Credenciais incorretas'}), 401

        # bcrypt.checkpw() — função de hash com salt (Cryptography 102)
        # Compara a password introduzida com o hash guardado na base de dados
        password_correta = bcrypt.checkpw(
            password.encode(),
            utilizador['passwordhash'].encode()
        )

        if not password_correta:
            return jsonify({'erro': 'Credenciais incorretas'}), 401

        # Login bem-sucedido — emitir token JWT assinado com HMAC-SHA256
        # O payload contém os dados do utilizador e a data de expiração
        payload = {
            'id':       utilizador['idutilizador'],
            'username': utilizador['username'],
            'role':     utilizador['role'],
            'num_func': utilizador['numfuncionario'],
            'exp':      datetime.now(timezone.utc) + timedelta(hours=JWT_EXPIRY_HOURS)
        }

        token = jwt.encode(payload, JWT_SECRET, algorithm='HS256')

        return jsonify({
            'token':    token,
            'username': utilizador['username'],
            'role':     utilizador['role'],
            'mensagem': f'Bem-vinda, {utilizador["username"]}!'
        }), 200

    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 3 — ENDPOINTS DE UTENTES
# -----------------------------------------------------------------------------

@app.route('/utentes', methods=['GET'])
@requer_auth
def listar_utentes():
    """Lista todos os utentes registados no sistema."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute("SELECT * FROM Utente ORDER BY NumeroUtente")
        utentes = cur.fetchall()
        return jsonify([dict(u) for u in utentes]), 200
    finally:
        conn.close()


@app.route('/utentes/<int:numero_utente>', methods=['GET'])
@requer_auth
def ver_utente(numero_utente):
    """Ver os dados de um utente pelo número SNS."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT * FROM Utente WHERE NumeroUtente = %s",
            (numero_utente,)
        )
        utente = cur.fetchone()

        if not utente:
            return jsonify({'erro': 'Utente não encontrado no sistema'}), 404

        return jsonify(dict(utente)), 200
    finally:
        conn.close()


@app.route('/utentes', methods=['POST'])
@requer_role('admin', 'rececionista')
def criar_utente():
    """
    Registar novo utente no sistema.
    Apenas administradores e rececionistas podem registar utentes.

    Body esperado:
    {
        "numero_utente": 99999,
        "sexo": "F",
        "localidade": "Lisboa",
        "idade_atual": 32
    }
    """
    dados = request.get_json()

    if not dados or 'numero_utente' not in dados:
        return jsonify({'erro': 'O número de utente SNS é obrigatório'}), 400

    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            """INSERT INTO Utente (NumeroUtente, Sexo, Localidade, IdadeAtual)
               VALUES (%s, %s, %s, %s)""",
            (
                dados['numero_utente'],
                dados.get('sexo'),
                dados.get('localidade'),
                dados.get('idade_atual')
            )
        )
        conn.commit()
        return jsonify({'mensagem': 'Utente registado com sucesso'}), 201

    except psycopg2.IntegrityError:
        conn.rollback()
        return jsonify({'erro': 'Já existe um utente com esse número SNS'}), 409
    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 4 — ENDPOINTS DE EPISÓDIOS
# -----------------------------------------------------------------------------

@app.route('/episodios', methods=['GET'])
@requer_auth
def listar_episodios():
    """
    Lista episódios com filtros opcionais.

    Exemplos:
        GET /episodios                  → todos os episódios
        GET /episodios?estado=Em Curso  → episódios em curso
        GET /episodios?hospital=José    → filtrar por hospital
    """
    estado   = request.args.get('estado')
    hospital = request.args.get('hospital')

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        query  = "SELECT * FROM Episodio WHERE 1=1"
        params = []

        if estado:
            query += " AND Estado = %s"
            params.append(estado)

        if hospital:
            query += " AND NomeHospital ILIKE %s"
            params.append(f'%{hospital}%')

        query += " ORDER BY DataHoraEntrada DESC"

        cur.execute(query, params)
        episodios = cur.fetchall()

        resultado = []
        for ep in episodios:
            ep_dict = dict(ep)
            for campo in ['datahoraentrada', 'datahorasaida']:
                if ep_dict.get(campo):
                    ep_dict[campo] = ep_dict[campo].isoformat()
            resultado.append(ep_dict)

        return jsonify(resultado), 200
    finally:
        conn.close()


@app.route('/episodios/<int:cod_episodio>', methods=['GET'])
@requer_auth
def ver_episodio(cod_episodio):
    """Ver um episódio completo com todos os atos clínicos associados."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute(
            "SELECT * FROM Episodio WHERE CodEpisodio = %s",
            (cod_episodio,)
        )
        episodio = cur.fetchone()

        if not episodio:
            return jsonify({'erro': 'Episódio não encontrado'}), 404

        ep_dict = dict(episodio)
        for campo in ['datahoraentrada', 'datahorasaida']:
            if ep_dict.get(campo):
                ep_dict[campo] = ep_dict[campo].isoformat()

        cur.execute(
            "SELECT * FROM Ato WHERE codepisodio = %s ORDER BY dataentrada",
            (cod_episodio,)
        )
        atos = cur.fetchall()
        atos_lista = []
        for ato in atos:
            a = dict(ato)
            for campo in ['dataentrada', 'datahorafim', 'datahoraprescreve']:
                if a.get(campo):
                    a[campo] = a[campo].isoformat()
            atos_lista.append(a)

        ep_dict['atos'] = atos_lista
        return jsonify(ep_dict), 200
    finally:
        conn.close()


@app.route('/episodios', methods=['POST'])
@requer_role('admin', 'rececionista', 'medico', 'enfermeiro')
def criar_episodio():
    """
    Registar entrada de um utente na urgência.

    Usa nextval('seq_codepisodio') para gerar o código do episódio
    de forma atómica — sem race conditions quando dois utentes entram
    ao mesmo tempo.

    Body esperado:
    {
        "numero_utente":   1,
        "nome_hospital":   "Hospital de Santa Maria",
        "motivo_admissao": "Dores no peito"
    }
    """
    dados = request.get_json()

    for campo in ['numero_utente', 'nome_hospital']:
        if campo not in dados:
            return jsonify({'erro': f'Campo obrigatório em falta: {campo}'}), 400

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute("SELECT nextval('seq_codepisodio') AS cod")
        cod_episodio = cur.fetchone()['cod']

        cur.execute(
            """INSERT INTO Episodio
               (CodEpisodio, NumeroUtente, NomeHospital, DataHoraEntrada,
                Estado, MotivoAdmissao)
               VALUES (%s, %s, %s, NOW(), 'Em Curso', %s)""",
            (
                cod_episodio,
                dados['numero_utente'],
                dados['nome_hospital'],
                dados.get('motivo_admissao')
            )
        )
        conn.commit()

        return jsonify({
            'mensagem':     'Episódio criado — utente registado na urgência',
            'cod_episodio': cod_episodio
        }), 201

    except psycopg2.IntegrityError as e:
        conn.rollback()
        return jsonify({'erro': f'Erro ao criar episódio: {str(e)}'}), 409
    finally:
        conn.close()


@app.route('/episodios/<int:cod_episodio>/estado', methods=['PUT'])
@requer_role('admin', 'medico')
def atualizar_estado_episodio(cod_episodio):
    """
    Atualizar o estado de um episódio.
    Estados possíveis: 'Em Curso', 'Alta', 'Internado', 'Transferido'

    Quando o estado passa a 'Alta' ou 'Transferido',
    a DataHoraSaida é preenchida automaticamente.

    NOTA: a PK de Episodio é composta (CodEpisodio, NomeHospital).
    O NomeHospital é obrigatório no body para garantir que atualizamos
    o episódio correto e não outro com o mesmo código noutro hospital.
    """
    dados = request.get_json()

    if 'estado' not in dados:
        return jsonify({'erro': 'É necessário indicar o novo estado'}), 400

    if 'nome_hospital' not in dados:
        return jsonify({'erro': 'É necessário indicar o nome_hospital (faz parte da chave do episódio)'}), 400

    estados_validos = ['Em Curso', 'Alta', 'Internado', 'Transferido']
    if dados['estado'] not in estados_validos:
        return jsonify({'erro': f'Estado inválido. Opções: {estados_validos}'}), 400

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        if dados['estado'] in ['Alta', 'Transferido']:
            cur.execute(
                """UPDATE Episodio
                   SET Estado = %s, DataHoraSaida = NOW()
                   WHERE CodEpisodio = %s AND NomeHospital = %s""",
                (dados['estado'], cod_episodio, dados['nome_hospital'])
            )
        else:
            cur.execute(
                """UPDATE Episodio
                   SET Estado = %s
                   WHERE CodEpisodio = %s AND NomeHospital = %s""",
                (dados['estado'], cod_episodio, dados['nome_hospital'])
            )

        if cur.rowcount == 0:
            return jsonify({'erro': 'Episódio não encontrado'}), 404

        conn.commit()
        return jsonify({'mensagem': f'Estado atualizado para: {dados["estado"]}'}), 200
    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 5 — ATOS CLÍNICOS
# -----------------------------------------------------------------------------

@app.route('/episodios/<int:cod_episodio>/atos', methods=['GET'])
@requer_auth
def listar_atos(cod_episodio):
    """Listar todos os atos clínicos de um episódio."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT * FROM Ato WHERE codepisodio = %s ORDER BY dataentrada",
            (cod_episodio,)
        )
        atos = cur.fetchall()
        resultado = []
        for ato in atos:
            a = dict(ato)
            for campo in ['dataentrada', 'datahorafim', 'datahoraprescreve']:
                if a.get(campo):
                    a[campo] = a[campo].isoformat()
            resultado.append(a)
        return jsonify(resultado), 200
    finally:
        conn.close()


@app.route('/episodios/<int:cod_episodio>/atos', methods=['POST'])
@requer_role('admin', 'medico', 'enfermeiro')
def criar_ato(cod_episodio):
    """
    Registar um ato clínico num episódio (triagem, consulta ou exame).

    FIX: a FK numfuncionarioprescreve na tabela Ato aponta para Medico,
    mas enfermeiros podem e devem fazer triagens. Adicionamos validação
    explícita de role vs tipo de ato antes do INSERT:
      - Triagem     → médicos e enfermeiros (verifica Funcionario)
      - Consulta/Exame → apenas médicos (verifica Medico)

    Body para Triagem:
    {
        "nome_tipo":          "Triagem",
        "nome_hospital":      "Hospital de Santa Maria",
        "num_func_prescreve": 102,
        "prioridade":         2,
        "sintomas":           "Dores no peito com irradiação",
        "observacoes":        "Prioridade Manchester: Laranja"
    }
    """
    dados = request.get_json()

    for campo in ['nome_tipo', 'nome_hospital', 'num_func_prescreve']:
        if campo not in dados:
            return jsonify({'erro': f'Campo obrigatório em falta: {campo}'}), 400

    nome_tipo  = dados['nome_tipo']
    role_atual = request.utilizador.get('role')

    # Consultas e Exames só podem ser registados por médicos
    if nome_tipo in ('Consulta', 'Exame') and role_atual == 'enfermeiro':
        return jsonify({'erro': f'Enfermeiros não podem registar atos do tipo "{nome_tipo}"'}), 403

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        # Verificar existência do funcionário prescitor consoante o tipo de ato
        if nome_tipo == 'Triagem':
            cur.execute(
                "SELECT NumFuncionario FROM Funcionario WHERE NumFuncionario = %s",
                (dados['num_func_prescreve'],)
            )
            if not cur.fetchone():
                return jsonify({'erro': f'Funcionário {dados["num_func_prescreve"]} não encontrado'}), 400
        else:
            cur.execute(
                "SELECT NumFuncionario FROM Medico WHERE NumFuncionario = %s",
                (dados['num_func_prescreve'],)
            )
            if not cur.fetchone():
                return jsonify({'erro': f'Médico {dados["num_func_prescreve"]} não encontrado'}), 400

        cur.execute(
            """INSERT INTO Ato
               (codepisodio, dataentrada, nometipo, nomehospital,
                numfuncionarioprescreve, datahoraprescreve,
                Prioridade, Sintomas, Observacoes)
               VALUES (%s, NOW(), %s, %s, %s, NOW(), %s, %s, %s)""",
            (
                cod_episodio,
                nome_tipo,
                dados['nome_hospital'],
                dados['num_func_prescreve'],
                dados.get('prioridade'),
                dados.get('sintomas'),
                dados.get('observacoes')
            )
        )
        conn.commit()
        return jsonify({'mensagem': f'{nome_tipo} registada com sucesso'}), 201

    except psycopg2.IntegrityError as e:
        conn.rollback()
        return jsonify({'erro': str(e)}), 409
    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 6 — INTERNAMENTOS E PRESCRIÇÕES
# -----------------------------------------------------------------------------

@app.route('/internamentos', methods=['POST'])
@requer_role('admin', 'medico')
def criar_internamento():
    """
    Internar um utente a partir de um episódio de urgência.
    Atualiza automaticamente o estado do episódio para 'Internado'.

    Body:
    {
        "cod_episodio":        4,
        "nome_hospital":       "Hospital de Santa Maria",
        "nome_servico":        "Cardiologia",
        "cama":                "2A-04",
        "motivo_internamento": "EAM confirmado",
        "medico_responsavel":  101
    }
    """
    dados = request.get_json()

    for campo in ['cod_episodio', 'nome_hospital', 'nome_servico', 'cama', 'medico_responsavel']:
        if campo not in dados:
            return jsonify({'erro': f'Campo obrigatório em falta: {campo}'}), 400

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute(
            """INSERT INTO Internamento
               (CodEpisodio, NomeHospital, NomeServico, Cama,
                DataEntrada, MotivoInternamento, MedicoResponsavel)
               VALUES (%s, %s, %s, %s, NOW(), %s, %s)
               RETURNING CodInternamento""",
            (
                dados['cod_episodio'],
                dados['nome_hospital'],
                dados['nome_servico'],
                dados['cama'],
                dados.get('motivo_internamento'),
                dados['medico_responsavel']
            )
        )
        cod_internamento = cur.fetchone()['codinternamento']

        cur.execute(
            "UPDATE Episodio SET Estado = 'Internado' WHERE CodEpisodio = %s",
            (dados['cod_episodio'],)
        )

        conn.commit()
        return jsonify({
            'mensagem':         'Internamento registado com sucesso',
            'cod_internamento': cod_internamento
        }), 201

    except psycopg2.IntegrityError as e:
        conn.rollback()
        return jsonify({'erro': str(e)}), 409
    finally:
        conn.close()


@app.route('/internamentos', methods=['GET'])
@requer_auth
def listar_internamentos():
    """
    Listar internamentos.
    Com ?ativos=true mostra apenas os doentes ainda internados (sem alta).
    """
    so_ativos = request.args.get('ativos', 'false').lower() == 'true'

    conn = get_db_connection()
    try:
        cur = conn.cursor()
        if so_ativos:
            cur.execute(
                "SELECT * FROM Internamento WHERE DataAlta IS NULL ORDER BY DataEntrada"
            )
        else:
            cur.execute("SELECT * FROM Internamento ORDER BY DataEntrada DESC")

        internamentos = cur.fetchall()
        resultado = []
        for i in internamentos:
            d = dict(i)
            for campo in ['dataentrada', 'dataalta']:
                if d.get(campo):
                    d[campo] = d[campo].isoformat()
            resultado.append(d)
        return jsonify(resultado), 200
    finally:
        conn.close()


@app.route('/prescricoes', methods=['POST'])
@requer_role('admin', 'medico')
def criar_prescricao():
    """
    Criar uma prescrição médica associada a um ato clínico.

    Body:
    {
        "cod_episodio":  1,
        "nome_hospital": "Hospital de Santa Maria",
        "data_ato":      "2026-04-30T10:30:00",
        "num_medico":    101,
        "medicamento":   "Paracetamol 1g",
        "dosagem":       "1 comprimido",
        "frequencia":    "3x ao dia",
        "observacoes":   "Tomar após refeições"
    }
    """
    dados = request.get_json()

    for campo in ['cod_episodio', 'nome_hospital', 'data_ato', 'num_medico', 'medicamento']:
        if campo not in dados:
            return jsonify({'erro': f'Campo obrigatório em falta: {campo}'}), 400

    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            """INSERT INTO Prescricao
               (CodEpisodio, NomeHospital, DataAto, NumMedico,
                Medicamento, Dosagem, Frequencia, Observacoes)
               VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
               RETURNING CodPrescricao""",
            (
                dados['cod_episodio'],
                dados['nome_hospital'],
                dados['data_ato'],
                dados['num_medico'],
                dados['medicamento'],
                dados.get('dosagem'),
                dados.get('frequencia'),
                dados.get('observacoes')
            )
        )
        cod = cur.fetchone()['codprescricao']
        conn.commit()
        return jsonify({'mensagem': 'Prescrição registada', 'cod_prescricao': cod}), 201

    except psycopg2.IntegrityError as e:
        conn.rollback()
        return jsonify({'erro': str(e)}), 409
    finally:
        conn.close()


@app.route('/episodios/<int:cod_episodio>/prescricoes', methods=['GET'])
@requer_role('admin', 'medico')
def listar_prescricoes(cod_episodio):
    """Listar prescrições de um episódio. Restrito a médicos e administradores."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute(
            "SELECT * FROM Prescricao WHERE CodEpisodio = %s ORDER BY DataPrescricao",
            (cod_episodio,)
        )
        prescricoes = cur.fetchall()
        resultado = []
        for p in prescricoes:
            d = dict(p)
            for campo in ['dataprescricao', 'dataato']:
                if d.get(campo):
                    d[campo] = d[campo].isoformat()
            resultado.append(d)
        return jsonify(resultado), 200
    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 7 — ANONIMIZAÇÃO COM CIFRA AES-CBC
#
# Exporta dados de episódios sem informação identificativa (RGPD).
#
# Aplicamos aqui o que aprendemos nas aulas de cifra simétrica:
#   - AES-256-CBC para cifrar os dados exportados
#   - SHA-256 para garantir integridade (hash dos dados antes de cifrar)
#   - Base64 para codificar os bytes cifrados em texto (aprendido nas APs)
#   - IV aleatório por exportação (freshness — Authenticity w/freshness)
#
# Só administradores podem exportar dados.
# Cada exportação fica registada em LogAnonimizacao para auditoria (RGPD).
# -----------------------------------------------------------------------------

@app.route('/anonimizar/episodios', methods=['GET'])
@requer_role('admin')
def exportar_episodios_anonimos():
    """
    Exportar episódios concluídos em formato anonimizado e cifrado.

    Modo ?cifrado=true  → devolve dados cifrados com AES-256-CBC (default)
    Modo ?cifrado=false → devolve JSON simples (só para debug local)

    Os dados exportados não incluem NumeroUtente nem Localidade.
    O hash SHA-256 permite verificar integridade após decifrar.
    """
    cifrado = request.args.get('cifrado', 'true').lower() != 'false'

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute("""
            SELECT
                e.CodEpisodio,
                e.NomeHospital,
                e.Estado,
                EXTRACT(HOUR FROM e.DataHoraEntrada)              AS hora_entrada,
                EXTRACT(DOW  FROM e.DataHoraEntrada)              AS dia_semana,
                EXTRACT(EPOCH FROM (e.DataHoraSaida - e.DataHoraEntrada)) / 60
                                                                   AS duracao_minutos,
                u.Sexo,
                u.IdadeAtual,
                a.Prioridade,
                COUNT(a2.dataentrada) AS num_atos
            FROM Episodio e
            JOIN Utente u ON e.NumeroUtente = u.NumeroUtente
            LEFT JOIN Ato a ON a.codepisodio = e.CodEpisodio
                           AND a.nometipo = 'Triagem'
                           AND a.nomehospital = e.NomeHospital
            LEFT JOIN Ato a2 ON a2.codepisodio = e.CodEpisodio
            WHERE e.DataHoraSaida IS NOT NULL
            GROUP BY e.CodEpisodio, e.NomeHospital, e.Estado,
                     e.DataHoraEntrada, e.DataHoraSaida,
                     u.Sexo, u.IdadeAtual, a.Prioridade
            ORDER BY e.CodEpisodio
        """)

        episodios = [dict(row) for row in cur.fetchall()]

        for ep in episodios:
            for campo in ['hora_entrada', 'dia_semana', 'duracao_minutos', 'num_atos']:
                if ep.get(campo) is not None:
                    ep[campo] = float(ep[campo])

        # Registar a exportação no log de auditoria (conformidade RGPD)
        id_utilizador = request.utilizador['id']
        cur.execute(
            """INSERT INTO LogAnonimizacao
               (IdUtilizador, TipoExportacao, NumRegistos)
               VALUES (%s, %s, %s)""",
            (id_utilizador, 'AES_CBC_episodios_ia', len(episodios))
        )
        conn.commit()

        dados_json = json.dumps(episodios, ensure_ascii=False)

        if cifrado:
            # Cifrar com AES-256-CBC — aprendido nas aulas de cifra simétrica
            # O IV é gerado aleatoriamente garantindo freshness
            resultado_cifrado = cifrar_aes_cbc(dados_json)
            return jsonify({
                'total':          len(episodios),
                'exportacao':     resultado_cifrado,
                'nota_seguranca': (
                    'Dados cifrados com AES-256-CBC. '
                    'IV único por exportação (freshness). '
                    'Verificar integridade com hash_sha256 após decifrar.'
                )
            }), 200
        else:
            return jsonify({
                'total':           len(episodios),
                'hash_sha256':     hash_sha256(dados_json),
                'episodios':       episodios,
                'aviso':           'Modo não cifrado — usar apenas em ambiente de desenvolvimento!'
            }), 200

    finally:
        conn.close()


# -----------------------------------------------------------------------------
# PARTE 8 — MÓDULO DE IA
# -----------------------------------------------------------------------------

@app.route('/ia/prever/<int:cod_episodio>', methods=['GET'])
@requer_role('admin', 'medico', 'enfermeiro')
def prever_duracao(cod_episodio):
    """
    Prever a duração provável de um episódio em curso.

    Usa o modelo Random Forest se estiver treinado.
    Se não existir modelo, usa regras simples por prioridade Manchester
    como fallback.

    FIX: o JOIN à triagem agora inclui AND a.nomehospital = e.NomeHospital
    para garantir que não apanhamos a triagem de outro hospital com o mesmo
    CodEpisodio (a PK de Episodio é composta por CodEpisodio + NomeHospital).
    """
    conn = get_db_connection()
    try:
        cur = conn.cursor()

        cur.execute("""
            SELECT
                e.DataHoraEntrada,
                u.IdadeAtual,
                a.Prioridade,
                COUNT(a2.dataentrada) AS num_atos
            FROM Episodio e
            JOIN Utente u ON e.NumeroUtente = u.NumeroUtente
            LEFT JOIN Ato a ON a.codepisodio    = e.CodEpisodio
                           AND a.nomehospital   = e.NomeHospital
                           AND a.nometipo       = 'Triagem'
            LEFT JOIN Ato a2 ON a2.codepisodio  = e.CodEpisodio
                            AND a2.nomehospital  = e.NomeHospital
            WHERE e.CodEpisodio = %s
            GROUP BY e.DataHoraEntrada, u.IdadeAtual, a.Prioridade
        """, (cod_episodio,))

        dados = cur.fetchone()
        if not dados:
            return jsonify({'erro': 'Episódio não encontrado'}), 404

        hora_entrada = dados['datahoraentrada'].hour
        dia_semana   = dados['datahoraentrada'].weekday()
        idade        = dados['idadeatual'] or 40
        prioridade   = dados['prioridade'] or 3
        num_atos     = int(dados['num_atos'] or 1)

        try:
            import joblib
            modelo = joblib.load('modelo_duracao.joblib')
            features = [[prioridade, hora_entrada, dia_semana, num_atos, idade]]
            previsao = round(float(modelo.predict(features)[0]))
            metodo = 'random_forest'

        except Exception:
            # Fallback por prioridade Manchester quando o modelo ainda não existe
            regras = {1: 240, 2: 180, 3: 120, 4: 90, 5: 60}
            previsao = regras.get(prioridade, 120)
            metodo = 'fallback_regras_manchester'

        return jsonify({
            'cod_episodio':       cod_episodio,
            'duracao_prevista':   previsao,
            'unidade':            'minutos',
            'metodo':             metodo,
            'prioridade_triagem': prioridade
        }), 200

    finally:
        conn.close()


@app.route('/ia/treinar', methods=['POST'])
@requer_role('admin')
def treinar_modelo():
    """
    Treinar o modelo Random Forest com os dados históricos.
    Requer pelo menos 10 episódios concluídos.
    Só administradores podem treinar o modelo.
    """
    try:
        import joblib
        from sklearn.ensemble import RandomForestRegressor

        conn = get_db_connection()
        cur = conn.cursor()

        cur.execute("""
            SELECT
                COALESCE(a.Prioridade, 3)                                    AS prioridade,
                EXTRACT(HOUR FROM e.DataHoraEntrada)                         AS hora_entrada,
                EXTRACT(DOW  FROM e.DataHoraEntrada)                         AS dia_semana,
                COUNT(a2.dataentrada)                                         AS num_atos,
                COALESCE(u.IdadeAtual, 40)                                   AS idade,
                EXTRACT(EPOCH FROM (e.DataHoraSaida - e.DataHoraEntrada))/60 AS duracao
            FROM Episodio e
            JOIN Utente u ON e.NumeroUtente = u.NumeroUtente
            LEFT JOIN Ato a ON a.codepisodio = e.CodEpisodio
                           AND a.nometipo = 'Triagem'
            LEFT JOIN Ato a2 ON a2.codepisodio = e.CodEpisodio
            WHERE e.DataHoraSaida IS NOT NULL
            GROUP BY e.CodEpisodio, e.DataHoraEntrada, e.DataHoraSaida,
                     u.IdadeAtual, a.Prioridade
        """)

        rows = cur.fetchall()
        conn.close()

        if len(rows) < 10:
            return jsonify({
                'erro': f'São necessários pelo menos 10 episódios concluídos para treinar. Atualmente: {len(rows)}.'
            }), 400

        X = [[float(r['prioridade']), float(r['hora_entrada']),
              float(r['dia_semana']), float(r['num_atos']),
              float(r['idade'])] for r in rows]
        y = [float(r['duracao']) for r in rows]

        modelo = RandomForestRegressor(n_estimators=100, random_state=42)
        modelo.fit(X, y)
        joblib.dump(modelo, 'modelo_duracao.joblib')

        return jsonify({
            'mensagem':         'Modelo treinado e guardado com sucesso',
            'episodios_usados': len(rows),
            'features':         ['prioridade', 'hora_entrada', 'dia_semana', 'num_atos', 'idade']
        }), 200

    except ImportError:
        return jsonify({
            'erro': 'scikit-learn não instalado. Corre: pip install scikit-learn joblib'
        }), 500
    except Exception as e:
        return jsonify({'erro': str(e)}), 500


# -----------------------------------------------------------------------------
# PARTE 9 — ENDPOINTS DE SUPORTE (lookup tables e alta de internamento)
#
# Estes endpoints eram necessários mas estavam em falta:
#   GET /hospitais      — lista hospitais para popular dropdowns no frontend
#   GET /servicos       — lista serviços hospitalares para o formulário de internamento
#   GET /funcionarios   — lista médicos para o campo "médico responsável"
#   PUT /internamentos/<cod>/alta — dar alta a um internamento ativo
# -----------------------------------------------------------------------------

@app.route('/hospitais', methods=['GET'])
@requer_auth
def listar_hospitais():
    """Lista todos os hospitais registados. Usado para popular dropdowns no frontend."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute("SELECT NomeHospital, Localizacao FROM Hospital ORDER BY NomeHospital")
        hospitais = cur.fetchall()
        return jsonify([dict(h) for h in hospitais]), 200
    finally:
        conn.close()


@app.route('/servicos', methods=['GET'])
@requer_auth
def listar_servicos():
    """Lista todos os serviços hospitalares. Usado para popular o dropdown de internamento."""
    conn = get_db_connection()
    try:
        cur = conn.cursor()
        cur.execute("SELECT NomeServico, Descricao FROM Servico ORDER BY NomeServico")
        servicos = cur.fetchall()
        return jsonify([dict(s) for s in servicos]), 200
    finally:
        conn.close()


@app.route('/funcionarios', methods=['GET'])
@requer_role('admin', 'medico', 'enfermeiro')
def listar_funcionarios():
    """
    Lista funcionários com filtro opcional por tipo.

    GET /funcionarios          → todos
    GET /funcionarios?tipo=M   → só médicos
    GET /funcionarios?tipo=E   → só enfermeiros
    """
    tipo = request.args.get('tipo')

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        if tipo:
            cur.execute(
                """SELECT f.NumFuncionario, f.Sexo, f.TipoFuncionario,
                          COALESCE(m.Estagiario, FALSE) AS estagiario
                   FROM Funcionario f
                   LEFT JOIN Medico m ON m.NumFuncionario = f.NumFuncionario
                   WHERE f.TipoFuncionario = %s
                   ORDER BY f.NumFuncionario""",
                (tipo.upper(),)
            )
        else:
            cur.execute(
                """SELECT f.NumFuncionario, f.Sexo, f.TipoFuncionario,
                          COALESCE(m.Estagiario, FALSE) AS estagiario
                   FROM Funcionario f
                   LEFT JOIN Medico m ON m.NumFuncionario = f.NumFuncionario
                   ORDER BY f.NumFuncionario"""
            )

        funcionarios = cur.fetchall()
        return jsonify([dict(f) for f in funcionarios]), 200
    finally:
        conn.close()


@app.route('/internamentos/<int:cod_internamento>/alta', methods=['PUT'])
@requer_role('admin', 'medico')
def dar_alta_internamento(cod_internamento):
    """
    Dar alta a um internamento ativo.

    Preenche DataAlta com a data/hora atual e atualiza o estado
    do episódio associado para 'Alta'.

    Body (opcional):
    {
        "observacoes": "Alta clínica sem complicações"
    }
    """
    dados = request.get_json() or {}

    conn = get_db_connection()
    try:
        cur = conn.cursor()

        # Verificar que o internamento existe e ainda está ativo
        cur.execute(
            """SELECT CodInternamento, CodEpisodio, NomeHospital, DataAlta
               FROM Internamento
               WHERE CodInternamento = %s""",
            (cod_internamento,)
        )
        internamento = cur.fetchone()

        if not internamento:
            return jsonify({'erro': 'Internamento não encontrado'}), 404

        if internamento['dataalta'] is not None:
            return jsonify({'erro': 'Este internamento já tem alta registada'}), 409

        # Registar alta no internamento
        cur.execute(
            "UPDATE Internamento SET DataAlta = NOW() WHERE CodInternamento = %s",
            (cod_internamento,)
        )

        # Atualizar estado do episódio para Alta
        cur.execute(
            """UPDATE Episodio
               SET Estado = 'Alta', DataHoraSaida = NOW()
               WHERE CodEpisodio = %s AND NomeHospital = %s""",
            (internamento['codepisodio'], internamento['nomehospital'])
        )

        conn.commit()
        return jsonify({
            'mensagem':          'Alta de internamento registada com sucesso',
            'cod_internamento':  cod_internamento,
            'cod_episodio':      internamento['codepisodio']
        }), 200

    finally:
        conn.close()


# -----------------------------------------------------------------------------
# HEALTH CHECK
# -----------------------------------------------------------------------------

@app.route('/health', methods=['GET'])
def health():
    """Verifica se o servidor está a correr. Não requer autenticação."""
    return jsonify({
        'status':  'ok',
        'sistema': 'PRODIGI — Gestão de Urgências Hospitalares',
        'autora':  'Evelina Costa',
        'versao':  '3.0'
    }), 200


# -----------------------------------------------------------------------------
# PONTO DE ENTRADA
# -----------------------------------------------------------------------------
if __name__ == '__main__':
    print("=" * 55)
    print("  PRODIGI — Servidor a arrancar...")
    print("  Autora: Evelina Costa")
    print("  URL: http://localhost:5000")
    print("  Health check: http://localhost:5000/health")
    print("=" * 55)
    app.run(debug=True, port=5000)
