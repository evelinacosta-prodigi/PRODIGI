"""
PRODIGI — Testes Automáticos do Backend
Autora: Evelina Costa

Como correr:
    pip install pytest
    pytest test_app.py -v

O que é testado:
    - Autenticação (login correto, errado, sem token)
    - Autorização por role (403 quando sem permissão)
    - Endpoints principais (utentes, episódios, atos, internamentos)
    - Validação de inputs (campos obrigatórios em falta)
    - Health check
"""

import pytest
import json
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import app

# ── Configuração ──────────────────────────────────────────────
@pytest.fixture
def client():
    """Cliente de teste Flask."""
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def login(client, username, password):
    """Função auxiliar para fazer login e obter token."""
    res = client.post('/login',
        data=json.dumps({'username': username, 'password': password}),
        content_type='application/json')
    if res.status_code == 200:
        return json.loads(res.data)['token']
    return None

def auth_header(token):
    """Cria o header de autenticação com o token JWT."""
    return {'Authorization': f'Bearer {token}'}


# ════════════════════════════════════════════════════════════════
# TESTES DE HEALTH CHECK
# ════════════════════════════════════════════════════════════════

class TestHealthCheck:

    def test_health_ok(self, client):
        """O servidor deve responder com status ok."""
        res = client.get('/health')
        assert res.status_code == 200
        data = json.loads(res.data)
        assert data['status'] == 'ok'
        assert 'autora' in data

    def test_health_tem_autora(self, client):
        """O health check deve incluir o nome da autora."""
        res = client.get('/health')
        data = json.loads(res.data)
        assert data['autora'] == 'Evelina Costa'


# ════════════════════════════════════════════════════════════════
# TESTES DE AUTENTICAÇÃO
# ════════════════════════════════════════════════════════════════

class TestAutenticacao:

    def test_login_correto(self, client):
        """Login com credenciais corretas deve devolver token."""
        res = client.post('/login',
            data=json.dumps({'username': 'admin', 'password': 'admin123'}),
            content_type='application/json')
        assert res.status_code == 200
        data = json.loads(res.data)
        assert 'token' in data
        assert 'role' in data
        assert data['role'] == 'admin'

    def test_login_password_errada(self, client):
        """Login com password errada deve devolver 401."""
        res = client.post('/login',
            data=json.dumps({'username': 'admin', 'password': 'password_errada'}),
            content_type='application/json')
        assert res.status_code == 401

    def test_login_username_errado(self, client):
        """Login com username que não existe deve devolver 401."""
        res = client.post('/login',
            data=json.dumps({'username': 'nao_existe', 'password': 'qualquer'}),
            content_type='application/json')
        assert res.status_code == 401

    def test_login_mesma_mensagem_erro(self, client):
        """
        Username errado e password errada devem dar a mesma mensagem.
        Isto evita ataques de enumeração de utilizadores.
        """
        res1 = client.post('/login',
            data=json.dumps({'username': 'nao_existe', 'password': 'qualquer'}),
            content_type='application/json')
        res2 = client.post('/login',
            data=json.dumps({'username': 'admin', 'password': 'errada'}),
            content_type='application/json')
        data1 = json.loads(res1.data)
        data2 = json.loads(res2.data)
        assert data1['erro'] == data2['erro']

    def test_login_sem_campos(self, client):
        """Login sem username ou password deve devolver 400."""
        res = client.post('/login',
            data=json.dumps({'username': 'admin'}),
            content_type='application/json')
        assert res.status_code == 400

    def test_endpoint_sem_token(self, client):
        """Aceder a endpoint protegido sem token deve devolver 401."""
        res = client.get('/utentes')
        assert res.status_code == 401

    def test_endpoint_token_invalido(self, client):
        """Token inválido deve devolver 401."""
        res = client.get('/utentes',
            headers={'Authorization': 'Bearer token_falso_invalido'})
        assert res.status_code == 401

    def test_login_medico(self, client):
        """Login de médico deve devolver role correto."""
        res = client.post('/login',
            data=json.dumps({'username': 'dr.silva', 'password': 'medico123'}),
            content_type='application/json')
        assert res.status_code == 200
        data = json.loads(res.data)
        assert data['role'] == 'medico'

    def test_login_enfermeiro(self, client):
        """Login de enfermeiro deve devolver role correto."""
        res = client.post('/login',
            data=json.dumps({'username': 'enf.ana', 'password': 'enf123'}),
            content_type='application/json')
        assert res.status_code == 200
        data = json.loads(res.data)
        assert data['role'] == 'enfermeiro'


# ════════════════════════════════════════════════════════════════
# TESTES DE AUTORIZAÇÃO (RBAC)
# ════════════════════════════════════════════════════════════════

class TestAutorizacao:

    def test_rececionista_nao_acede_prescricoes(self, client):
        """Rececionista não pode ver prescrições — deve receber 403."""
        token = login(client, 'rececao1', 'recep123')
        if not token:
            pytest.skip("Utilizador rececao1 não disponível")
        res = client.get('/episodios/1/prescricoes',
            headers=auth_header(token))
        assert res.status_code == 403

    def test_enfermeiro_nao_cria_internamento(self, client):
        """Enfermeiro não pode criar internamentos — deve receber 403."""
        token = login(client, 'enf.ana', 'enf123')
        if not token:
            pytest.skip("Utilizador enf.ana não disponível")
        res = client.post('/internamentos',
            data=json.dumps({
                'cod_episodio': 1, 'nome_hospital': 'Hospital Sao Jose',
                'nome_servico': 'Cardiologia', 'cama': '1A',
                'medico_responsavel': 101
            }),
            content_type='application/json',
            headers=auth_header(token))
        assert res.status_code == 403

    def test_admin_acede_export(self, client):
        """Admin pode aceder ao export de dados anonimizados."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Utilizador admin não disponível")
        res = client.get('/anonimizar/episodios',
            headers=auth_header(token))
        assert res.status_code == 200

    def test_medico_nao_acede_export(self, client):
        """Médico não pode aceder ao export — apenas admin."""
        token = login(client, 'dr.silva', 'medico123')
        if not token:
            pytest.skip("Utilizador dr.silva não disponível")
        res = client.get('/anonimizar/episodios',
            headers=auth_header(token))
        assert res.status_code == 403


# ════════════════════════════════════════════════════════════════
# TESTES DE UTENTES
# ════════════════════════════════════════════════════════════════

class TestUtentes:

    def test_listar_utentes(self, client):
        """Listar utentes deve devolver lista com pelo menos 1 utente."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/utentes', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert isinstance(data, list)
        assert len(data) >= 1

    def test_ver_utente_existente(self, client):
        """Ver utente com número SNS existente deve devolver dados."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/utentes/1', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert data['numeroutente'] == 1

    def test_ver_utente_inexistente(self, client):
        """Ver utente que não existe deve devolver 404."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/utentes/999999', headers=auth_header(token))
        assert res.status_code == 404

    def test_criar_utente_sem_numero(self, client):
        """Criar utente sem número SNS deve devolver 400."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.post('/utentes',
            data=json.dumps({'sexo': 'H', 'localidade': 'Lisboa'}),
            content_type='application/json',
            headers=auth_header(token))
        assert res.status_code == 400


# ════════════════════════════════════════════════════════════════
# TESTES DE EPISÓDIOS
# ════════════════════════════════════════════════════════════════

class TestEpisodios:

    def test_listar_episodios(self, client):
        """Listar episódios deve devolver lista."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/episodios', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert isinstance(data, list)

    def test_listar_episodios_filtro_estado(self, client):
        """Filtrar episódios por estado deve devolver só os desse estado."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/episodios?estado=Em Curso', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        for ep in data:
            assert ep['estado'] == 'Em Curso'

    def test_ver_episodio_existente(self, client):
        """Ver episódio existente deve devolver dados com atos."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/episodios/1', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert data['codepisodio'] == 1
        assert 'atos' in data

    def test_ver_episodio_inexistente(self, client):
        """Ver episódio que não existe deve devolver 404."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/episodios/999999', headers=auth_header(token))
        assert res.status_code == 404

    def test_criar_episodio_sem_hospital(self, client):
        """Criar episódio sem hospital deve devolver 400."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.post('/episodios',
            data=json.dumps({'numero_utente': 1}),
            content_type='application/json',
            headers=auth_header(token))
        assert res.status_code == 400

    def test_estado_invalido(self, client):
        """Atualizar episódio com estado inválido deve devolver 400."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.put('/episodios/1/estado',
            data=json.dumps({'estado': 'EstadoInvalido'}),
            content_type='application/json',
            headers=auth_header(token))
        assert res.status_code == 400


# ════════════════════════════════════════════════════════════════
# TESTES DE INTERNAMENTOS
# ════════════════════════════════════════════════════════════════

class TestInternamentos:

    def test_listar_internamentos(self, client):
        """Listar internamentos deve devolver lista."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/internamentos', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert isinstance(data, list)

    def test_listar_internamentos_ativos(self, client):
        """Listar internamentos ativos deve devolver só os sem alta."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.get('/internamentos?ativos=true', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        for i in data:
            assert i.get('dataalta') is None

    def test_criar_internamento_sem_campos(self, client):
        """Criar internamento sem campos obrigatórios deve devolver 400."""
        token = login(client, 'admin', 'admin123')
        if not token:
            pytest.skip("Admin não disponível")
        res = client.post('/internamentos',
            data=json.dumps({'cod_episodio': 1}),
            content_type='application/json',
            headers=auth_header(token))
        assert res.status_code == 400


# ════════════════════════════════════════════════════════════════
# TESTES DE IA
# ════════════════════════════════════════════════════════════════

class TestIA:

    def test_prever_episodio_existente(self, client):
        """Previsão de episódio existente deve devolver duração em minutos."""
        token = login(client, 'dr.silva', 'medico123')
        if not token:
            pytest.skip("dr.silva não disponível")
        res = client.get('/ia/prever/14', headers=auth_header(token))
        assert res.status_code == 200
        data = json.loads(res.data)
        assert 'duracao_prevista' in data
        assert 'unidade' in data
        assert data['unidade'] == 'minutos'
        assert data['duracao_prevista'] > 0

    def test_prever_episodio_inexistente(self, client):
        """Previsão de episódio inexistente deve devolver 404."""
        token = login(client, 'dr.silva', 'medico123')
        if not token:
            pytest.skip("dr.silva não disponível")
        res = client.get('/ia/prever/999999', headers=auth_header(token))
        assert res.status_code == 404
