# PRODIGI — Sistema Integrado de Apoio à Gestão de Urgências Hospitalares

Projeto Integrador 2026 | Evelina Costa — PRODIGI_025 (V1976) | Grupo 5

Sistema informático para digitalizar a gestão de urgências hospitalares: registo de entradas, triagem Manchester, atos clínicos, prescrições, internamentos e previsão de duração por IA.

---

## Tecnologias

| Camada | Tecnologia |
|---|---|
| Frontend | HTML + CSS + JavaScript |
| Backend | Python 3.10+ + Flask |
| Base de dados | PostgreSQL 17 (`hospitalfdb`) |
| Autenticação | JWT (HS256) + bcrypt |
| Inteligência Artificial | scikit-learn — Random Forest Regressor |

---

## Pré-requisitos

- Python 3.10 ou superior
- PostgreSQL 17
- Git

---

## Instalação

### 1. Clonar o repositório

```bash
git clone https://github.com/[teu-username]/PRODIGI.git
cd PRODIGI
```

### 2. Instalar dependências Python

```bash
pip install flask psycopg2-binary bcrypt pyjwt python-dotenv scikit-learn joblib flask-cors
```

### 3. Criar a base de dados

Abre o psql e executa:

```sql
CREATE DATABASE hospitalfdb;
\c hospitalfdb
\i createDB.sql
\i populateDB.sql
```

### 4. Configurar o ficheiro .env

Cria um ficheiro `.env` na pasta raiz com o seguinte conteúdo (ajusta os valores):

```
DB_HOST=localhost
DB_PORT=5432
DB_NAME=hospitalfdb
DB_USER=postgres
DB_PASSWORD=a_tua_password
JWT_SECRET=prodigi-secret-dev-2026
```

> ⚠️ O ficheiro `.env` nunca deve ser partilhado nem versionado.

### 5. Corrigir hashes das passwords

```bash
python fix_passwords.py
```

---

## Execução

### Arrancar o backend

```bash
python app.py
```

Servidor disponível em: `http://localhost:5000`

Verificar: `GET http://localhost:5000/health` → `{ "status": "ok" }`

### Arrancar o frontend

Abre `Frontend/index.html` com VS Code Live Server ou qualquer servidor HTTP estático.

---

## Credenciais de teste

| Username | Password | Role |
|---|---|---|
| admin | 12345 | admin |
| dr.silva | 12345 | medico |
| enf.ana | 12345 | enfermeiro |
| rececao1 | 12345 | rececionista |

---

## Estrutura do projeto

```
PRODIGI/
├── app.py                  # Servidor Flask — todos os endpoints REST
├── fix_passwords.py        # Script para aplicar hashes bcrypt
├── createDB.sql            # Cria as 14 tabelas, índices e constraints
├── populateDB.sql          # Insere dados de teste realistas
├── inserir_utilizadores.sql# Insere utilizadores com hashes bcrypt
├── dropDB.sql              # Apaga todas as tabelas (reset)
├── ModeloEA.drawio         # Diagrama Entidade-Associação (draw.io)
├── .env                    # Credenciais locais (NÃO versionado)
├── .gitignore              # Ficheiros excluídos do Git
└── Frontend/
    ├── index.html          # Interface web principal
    ├── style.css           # Estilos — tema hospitalar verde/branco
    └── script.js           # Lógica frontend — fetch(), JWT, UI
```

---

## Endpoints principais da API

| Método | Caminho | Descrição | Role |
|---|---|---|---|
| POST | /login | Autenticar e obter token JWT | público |
| GET | /episodios | Listar episódios (filtros: estado, hospital) | qualquer |
| POST | /episodios | Registar nova entrada na urgência | qualquer |
| PUT | /episodios/\<cod\>/estado | Atualizar estado (Alta/Internado/Transferido) | medico, admin |
| POST | /episodios/\<cod\>/atos | Registar triagem, consulta ou exame | medico, enfermeiro |
| POST | /internamentos | Criar internamento | medico, admin |
| GET | /anonimizar/episodios | Exportar dados anonimizados JSON | admin |
| GET | /ia/prever/\<cod\> | Prever duração do episódio (IA) | medico, enfermeiro |
| POST | /ia/treinar | Re-treinar modelo Random Forest | admin |
| GET | /health | Verificar servidor | público |

Documentação completa: ver relatório final.

---

## Módulo de IA

O sistema inclui um modelo **Random Forest Regressor** (scikit-learn) para prever a duração provável de um episódio de urgência em minutos.

**Features de entrada:** prioridade de triagem (1–5), hora de entrada, dia da semana, número de atos clínicos, idade do utente.

**Fallback:** se o modelo não estiver treinado (< 10 episódios concluídos), usa regras simples baseadas na prioridade Manchester.

Para treinar: `POST /ia/treinar` (requer role admin)

---

## Segurança

- Passwords armazenadas com **bcrypt** (rounds=12)
- Autenticação via **JWT HS256** com expiração de 8h
- Controlo de acesso por **role** em todos os endpoints sensíveis
- Queries com **placeholders psycopg2** — protegido contra SQL injection
- Credenciais em **ficheiro .env** — nunca no código
- Exportações de dados **anonimizadas** (remove nº utente e localidade)
- Auditoria de exportações em `LogAnonimizacao` (conformidade RGPD)

---

*PRODIGI 2026 | Projeto Integrador | Evelina Costa*
