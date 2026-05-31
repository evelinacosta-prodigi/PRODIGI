-- =============================================================================
-- PRODIGI — Sistema Integrado de Apoio à Gestão de Urgências Hospitalares
-- Grupo 5
-- Ficheiro: createDB.sql
-- Descrição: Criação de todas as tabelas da base de dados HospitalFBD,
--            incluindo extensões para internamento, triagem detalhada,
--            autenticação de utilizadores e estados de episódio.
--
-- Pré-requisito: Criar a base de dados antes de correr este script:
--   CREATE DATABASE hospitalfdb;
--   \c hospitalfdb
--
-- CORRECÇÕES v3.0:
--   [FIX  A] Adicionada SEQUENCE seq_codepisodio para geração segura de IDs
--            sem race condition (alternativa ao MAX()+1 atómico).
--   [FIX  B] ON DELETE agora explícito em todas as FKs.
--
-- CORRECÇÕES v2.1:
--   [FIX 1] ON UPDATE CASCADE em cadeia corrigido:
--           Hospital.NomeHospital → Episodio.NomeHospital já tinha CASCADE,
--           mas Ato e Internamento (que referenciam Episodio) não tinham
--           ON UPDATE CASCADE — o PostgreSQL bloquearia qualquer UPDATE ao
--           nome do hospital com erro de FK. Corrigido em Ato, Internamento,
--           Participacao e Prescricao.
--   [FIX 2] SERIAL NOT NULL redundante anotado (SERIAL já implica NOT NULL).
--   [FIX 3] ON DELETE agora explícito em todas as FKs (RESTRICT onde
--           omitido, tornando a intenção clara e evitando comportamento
--           ambíguo de NO ACTION).
-- =============================================================================

BEGIN;

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE DADOS BASE
-- ─────────────────────────────────────────────────────────────────────────────

-- SEQUÊNCIA para CodEpisodio (elimina race condition no INSERT atómico)
-- Usada por app.py via nextval('seq_codepisodio') em vez de MAX()+1
CREATE SEQUENCE IF NOT EXISTS seq_codepisodio
    START WITH 1
    INCREMENT BY 1
    NO MAXVALUE
    CACHE 1;

-- Tabela Hospital
-- Regista os hospitais do sistema. Chave primária é o nome (único).
CREATE TABLE Hospital (
    NomeHospital VARCHAR(255) NOT NULL,
    Localizacao  VARCHAR(255) NOT NULL,
    PRIMARY KEY (NomeHospital)
);

-- Tabela Utente
-- Regista os utentes do sistema de saúde.
-- NumeroUtente é o número de utente de saúde (SNS).
CREATE TABLE Utente (
    NumeroUtente INT          NOT NULL,
    Sexo         CHAR(1)      NULL CHECK (Sexo IN ('H', 'M')),
    Localidade   VARCHAR(255) NULL,
    IdadeAtual   INT          NULL CHECK (IdadeAtual >= 0),
    PRIMARY KEY (NumeroUtente)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- EXTENSÃO 4.3 — Triagem e percurso do utente
-- Adicionados campos ao Episodio:
--   • Estado         — estado atual do episódio no percurso hospitalar
--   • MotivoAdmissao — motivo pelo qual o utente deu entrada na urgência
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela Episodio
-- Representa uma visita/episódio de urgência de um utente a um hospital.
-- Estado controla o fluxo: Em Curso → Alta / Internado / Transferido.
CREATE TABLE Episodio (
    CodEpisodio      INT          NOT NULL,
    NumeroUtente     INT          NOT NULL,
    NomeHospital     VARCHAR(255) NOT NULL,
    DataHoraEntrada  TIMESTAMP    NOT NULL,
    DataHoraSaida    TIMESTAMP    NULL,
    -- Extensão: estado atual do episódio (4.3)
    Estado           VARCHAR(20)  NOT NULL DEFAULT 'Em Curso'
                     CHECK (Estado IN ('Em Curso', 'Alta', 'Internado', 'Transferido')),
    -- Extensão: motivo de admissão para suporte explícito à triagem (4.3)
    MotivoAdmissao   TEXT         NULL,
    PRIMARY KEY (CodEpisodio, NomeHospital),
    FOREIGN KEY (NumeroUtente)  REFERENCES Utente(NumeroUtente)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (NomeHospital)  REFERENCES Hospital(NomeHospital)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_data_saida CHECK (DataHoraSaida IS NULL OR DataHoraSaida > DataHoraEntrada)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE FUNCIONÁRIOS
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela Funcionario
-- Regista todos os profissionais de saúde. TipoFuncionario distingue
-- Médico ('M') de Enfermeiro ('E').
CREATE TABLE Funcionario (
    NumFuncionario  INT     NOT NULL,
    Sexo            CHAR(1) NOT NULL CHECK (Sexo IN ('H', 'M')),
    TipoFuncionario CHAR(1) NOT NULL CHECK (TipoFuncionario IN ('M', 'E')),
    PRIMARY KEY (NumFuncionario)
);

-- Tabela Medico
-- Subtipo de Funcionario. Regista se o médico é estagiário.
CREATE TABLE Medico (
    NumFuncionario INT     NOT NULL,
    Estagiario     BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (NumFuncionario),
    FOREIGN KEY (NumFuncionario) REFERENCES Funcionario(NumFuncionario)
        ON DELETE CASCADE
);

-- Tabela Enfermeiro
-- Subtipo de Funcionario. Pode ser estendida futuramente com dados específicos.
CREATE TABLE Enfermeiro (
    NumFuncionario INT NOT NULL,
    PRIMARY KEY (NumFuncionario),
    FOREIGN KEY (NumFuncionario) REFERENCES Funcionario(NumFuncionario)
        ON DELETE CASCADE
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE AUTENTICAÇÃO E AUTORIZAÇÃO (Requisito 4.5)
-- Perfis: admin, medico, enfermeiro, rececionista
-- A password é sempre armazenada como hash bcrypt (nunca em texto claro).
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela Utilizador
-- Gere o acesso ao sistema. Cada utilizador tem um papel (role) que determina
-- as funcionalidades a que tem acesso.
-- NumFuncionario é opcional: um administrador de sistema pode não ser funcionário clínico.
CREATE TABLE Utilizador (
    IdUtilizador   SERIAL       NOT NULL,  -- SERIAL já implica NOT NULL
    Username       VARCHAR(100) NOT NULL UNIQUE,
    PasswordHash   VARCHAR(255) NOT NULL,           -- hash bcrypt, nunca texto claro
    Role           VARCHAR(20)  NOT NULL
                   CHECK (Role IN ('admin', 'medico', 'enfermeiro', 'rececionista')),
    NumFuncionario INT          NULL,               -- ligação ao funcionário clínico (se aplicável)
    Ativo          BOOLEAN      NOT NULL DEFAULT TRUE,
    DataCriacao    TIMESTAMP    NOT NULL DEFAULT NOW(),
    PRIMARY KEY (IdUtilizador),
    FOREIGN KEY (NumFuncionario) REFERENCES Funcionario(NumFuncionario)
        ON DELETE SET NULL
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE ATOS CLÍNICOS
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela TipoAto
-- Lookup table para os tipos de ato clínico permitidos.
CREATE TABLE TipoAto (
    NomeTipo VARCHAR(255) NOT NULL,
    PRIMARY KEY (NomeTipo),
    CHECK (NomeTipo IN ('Triagem', 'Consulta', 'Exame'))
);

-- Tabela Ato
-- Representa um ato clínico dentro de um episódio.
-- Extensão 4.3: campos de triagem adicionados (nullable — apenas relevantes para Triagem):
--   • Prioridade  — nível de urgência Manchester (1=vermelho ... 5=azul)
--   • Sintomas    — sintomas relatados na admissão
--   • Observacoes — notas clínicas do profissional
CREATE TABLE Ato (
    codepisodio             INT          NOT NULL,
    dataentrada             TIMESTAMP    NOT NULL,
    datahorafim             TIMESTAMP    NULL,
    nometipo                VARCHAR(255) NOT NULL,
    nomehospital            VARCHAR(255) NOT NULL,
    numfuncionarioprescreve INT          NOT NULL,
    datahoraprescreve       TIMESTAMP    NOT NULL,
    -- Extensão triagem (4.3) — só preenchidos quando nometipo = 'Triagem'
    Prioridade              INT          NULL CHECK (Prioridade BETWEEN 1 AND 5),
    Sintomas                TEXT         NULL,
    Observacoes             TEXT         NULL,
    PRIMARY KEY (dataentrada, codepisodio, nomehospital),
    FOREIGN KEY (codepisodio, nomehospital)   REFERENCES Episodio(codepisodio, nomehospital)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (numfuncionarioprescreve)     REFERENCES Medico(numfuncionario)
        ON DELETE RESTRICT,
    FOREIGN KEY (nometipo)                    REFERENCES TipoAto(nometipo)
        ON DELETE RESTRICT,
    CONSTRAINT chk_data_hora_fim CHECK (datahorafim IS NULL OR datahorafim > dataentrada)
);

-- Tabela Participacao
-- Regista quais funcionários participaram em cada ato clínico.
CREATE TABLE Participacao (
    codepisodio     INT          NOT NULL,
    datahorainicio  TIMESTAMP    NOT NULL,
    numfuncionario  INT          NOT NULL,
    nomehospital    VARCHAR(255) NOT NULL,
    PRIMARY KEY (numfuncionario, datahorainicio, codepisodio, nomehospital),
    FOREIGN KEY (datahorainicio, codepisodio, nomehospital)
        REFERENCES Ato(dataentrada, codepisodio, nomehospital)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (numfuncionario) REFERENCES Funcionario(numfuncionario)
        ON DELETE RESTRICT
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE INTERNAMENTO (Requisito 4.2)
-- Criado de raiz para suportar o fluxo:
--   Episódio → decisão de internamento → cama/serviço → alta hospitalar
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela Servico
-- Lookup dos serviços/especialidades hospitalares onde o utente pode ser internado.
CREATE TABLE Servico (
    NomeServico VARCHAR(100) NOT NULL,
    Descricao   TEXT         NULL,
    PRIMARY KEY (NomeServico)
);

-- Tabela Internamento
-- Representa o período de hospitalização de um utente após um episódio de urgência.
-- Um internamento está sempre associado a um episódio e a um serviço.
-- O campo DataAlta é NULL enquanto o utente ainda está internado.
CREATE TABLE Internamento (
    CodInternamento    SERIAL       NOT NULL,
    CodEpisodio        INT          NOT NULL,
    NomeHospital       VARCHAR(255) NOT NULL,
    NomeServico        VARCHAR(100) NOT NULL,
    Cama               VARCHAR(50)  NOT NULL,   -- identificador da cama (ex: "3A-12")
    DataEntrada        TIMESTAMP    NOT NULL,
    DataAlta           TIMESTAMP    NULL,        -- NULL = ainda internado
    MotivoInternamento TEXT         NULL,
    MedicoResponsavel  INT          NOT NULL,    -- médico que decidiu o internamento
    PRIMARY KEY (CodInternamento),
    FOREIGN KEY (CodEpisodio, NomeHospital) REFERENCES Episodio(CodEpisodio, NomeHospital)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (NomeServico)       REFERENCES Servico(NomeServico)
        ON DELETE RESTRICT,
    FOREIGN KEY (MedicoResponsavel) REFERENCES Medico(NumFuncionario)
        ON DELETE RESTRICT,
    CONSTRAINT chk_alta_internamento CHECK (DataAlta IS NULL OR DataAlta > DataEntrada)
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE PRESCRIÇÕES (Requisito 4.1 — "registar prescrições")
-- Extensão explícita: tabela Prescricao separada para maior detalhe.
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela Prescricao
-- Regista prescrições de medicação ou outros tratamentos feitos por médicos
-- no contexto de um ato clínico (consulta ou exame).
CREATE TABLE Prescricao (
    CodPrescricao   SERIAL       NOT NULL,
    CodEpisodio     INT          NOT NULL,
    NomeHospital    VARCHAR(255) NOT NULL,
    DataAto         TIMESTAMP    NOT NULL,   -- FK para o ato onde foi prescrito
    NumMedico       INT          NOT NULL,
    Medicamento     VARCHAR(255) NOT NULL,
    Dosagem         VARCHAR(100) NULL,
    Frequencia      VARCHAR(100) NULL,       -- ex: "2x dia", "em SOS"
    Observacoes     TEXT         NULL,
    DataPrescricao  TIMESTAMP    NOT NULL DEFAULT NOW(),
    PRIMARY KEY (CodPrescricao),
    FOREIGN KEY (DataAto, CodEpisodio, NomeHospital)
        REFERENCES Ato(dataentrada, codepisodio, nomehospital)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (NumMedico) REFERENCES Medico(NumFuncionario)
        ON DELETE RESTRICT
);

-- ─────────────────────────────────────────────────────────────────────────────
-- MÓDULO DE ANONIMIZAÇÃO (Requisito 4.5)
-- Tabela de log para auditoria de exportações anónimas.
-- ─────────────────────────────────────────────────────────────────────────────

-- Tabela LogAnonimizacao
-- Regista quando e quem exportou dados anonimizados para fins analíticos ou de IA.
CREATE TABLE LogAnonimizacao (
    IdLog           SERIAL      NOT NULL,
    IdUtilizador    INT         NOT NULL,
    DataExportacao  TIMESTAMP   NOT NULL DEFAULT NOW(),
    TipoExportacao  VARCHAR(50) NOT NULL,  -- ex: 'CSV_episodios', 'JSON_stats'
    NumRegistos     INT         NULL,
    PRIMARY KEY (IdLog),
    FOREIGN KEY (IdUtilizador) REFERENCES Utilizador(IdUtilizador)
        ON DELETE RESTRICT
);

-- ─────────────────────────────────────────────────────────────────────────────
-- ÍNDICES — melhoram performance em queries frequentes
-- ─────────────────────────────────────────────────────────────────────────────

-- Episódios por utente (consulta frequente no percurso do utente)
CREATE INDEX idx_episodio_utente   ON Episodio(NumeroUtente);
-- Episódios por estado (filtro frequente no painel de triagem)
CREATE INDEX idx_episodio_estado   ON Episodio(Estado);
-- Atos por tipo (filtro no dashboard e relatórios)
CREATE INDEX idx_ato_tipo          ON Ato(nometipo);
-- Internamentos activos (DataAlta NULL = ainda internado)
CREATE INDEX idx_internamento_ativo ON Internamento(DataAlta) WHERE DataAlta IS NULL;
-- Utilizadores por username (login)
CREATE INDEX idx_utilizador_user   ON Utilizador(Username);

COMMIT;

-- =============================================================================
-- FIM DO SCRIPT — HospitalFBD schema v3.0
-- =============================================================================
