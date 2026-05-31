--
-- PostgreSQL database dump
--

\restrict vzUatFNJQ6GZnfpMHtc7qxDUEb93luCD30nWe3ofcbkZEVePjpsCSfYfXvSxv6m

-- Dumped from database version 17.8
-- Dumped by pg_dump version 17.8

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ato; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.ato (
    codepisodio integer NOT NULL,
    dataentrada timestamp without time zone NOT NULL,
    datahorafim timestamp without time zone,
    nometipo character varying(255) NOT NULL,
    nomehospital character varying(255) NOT NULL,
    numfuncionarioprescreve integer NOT NULL,
    datahoraprescreve timestamp without time zone NOT NULL,
    prioridade integer,
    sintomas text,
    observacoes text,
    CONSTRAINT ato_prioridade_check CHECK (((prioridade >= 1) AND (prioridade <= 5))),
    CONSTRAINT chk_data_hora_fim CHECK (((datahorafim IS NULL) OR (datahorafim > dataentrada)))
);


ALTER TABLE public.ato OWNER TO postgres;

--
-- Name: enfermeiro; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.enfermeiro (
    numfuncionario integer NOT NULL
);


ALTER TABLE public.enfermeiro OWNER TO postgres;

--
-- Name: episodio; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.episodio (
    codepisodio integer NOT NULL,
    numeroutente integer NOT NULL,
    nomehospital character varying(255) NOT NULL,
    datahoraentrada timestamp without time zone NOT NULL,
    datahorasaida timestamp without time zone,
    estado character varying(20) DEFAULT 'Em Curso'::character varying NOT NULL,
    motivoadmissao text,
    CONSTRAINT chk_data_saida CHECK (((datahorasaida IS NULL) OR (datahorasaida > datahoraentrada))),
    CONSTRAINT episodio_estado_check CHECK (((estado)::text = ANY ((ARRAY['Em Curso'::character varying, 'Alta'::character varying, 'Internado'::character varying, 'Transferido'::character varying])::text[])))
);


ALTER TABLE public.episodio OWNER TO postgres;

--
-- Name: funcionario; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.funcionario (
    numfuncionario integer NOT NULL,
    sexo character(1) NOT NULL,
    tipofuncionario character(1) NOT NULL,
    CONSTRAINT funcionario_sexo_check CHECK ((sexo = ANY (ARRAY['H'::bpchar, 'M'::bpchar]))),
    CONSTRAINT funcionario_tipofuncionario_check CHECK ((tipofuncionario = ANY (ARRAY['M'::bpchar, 'E'::bpchar])))
);


ALTER TABLE public.funcionario OWNER TO postgres;

--
-- Name: hospital; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hospital (
    nomehospital character varying(255) NOT NULL,
    localizacao character varying(255) NOT NULL
);


ALTER TABLE public.hospital OWNER TO postgres;

--
-- Name: internamento; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.internamento (
    codinternamento integer NOT NULL,
    codepisodio integer NOT NULL,
    nomehospital character varying(255) NOT NULL,
    nomeservico character varying(100) NOT NULL,
    cama character varying(50) NOT NULL,
    dataentrada timestamp without time zone NOT NULL,
    dataalta timestamp without time zone,
    motivointernamento text,
    medicoresponsavel integer NOT NULL,
    CONSTRAINT chk_alta_internamento CHECK (((dataalta IS NULL) OR (dataalta > dataentrada)))
);


ALTER TABLE public.internamento OWNER TO postgres;

--
-- Name: internamento_codinternamento_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.internamento_codinternamento_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.internamento_codinternamento_seq OWNER TO postgres;

--
-- Name: internamento_codinternamento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.internamento_codinternamento_seq OWNED BY public.internamento.codinternamento;


--
-- Name: loganonimizacao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.loganonimizacao (
    idlog integer NOT NULL,
    idutilizador integer NOT NULL,
    dataexportacao timestamp without time zone DEFAULT now() NOT NULL,
    tipoexportacao character varying(50) NOT NULL,
    numregistos integer
);


ALTER TABLE public.loganonimizacao OWNER TO postgres;

--
-- Name: loganonimizacao_idlog_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.loganonimizacao_idlog_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.loganonimizacao_idlog_seq OWNER TO postgres;

--
-- Name: loganonimizacao_idlog_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.loganonimizacao_idlog_seq OWNED BY public.loganonimizacao.idlog;


--
-- Name: medico; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.medico (
    numfuncionario integer NOT NULL,
    estagiario boolean DEFAULT false NOT NULL
);


ALTER TABLE public.medico OWNER TO postgres;

--
-- Name: participacao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.participacao (
    codepisodio integer NOT NULL,
    datahorainicio timestamp without time zone NOT NULL,
    numfuncionario integer NOT NULL,
    nomehospital character varying(255) NOT NULL
);


ALTER TABLE public.participacao OWNER TO postgres;

--
-- Name: prescricao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.prescricao (
    codprescricao integer NOT NULL,
    codepisodio integer NOT NULL,
    nomehospital character varying(255) NOT NULL,
    dataato timestamp without time zone NOT NULL,
    nummedico integer NOT NULL,
    medicamento character varying(255) NOT NULL,
    dosagem character varying(100),
    frequencia character varying(100),
    observacoes text,
    dataprescricao timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.prescricao OWNER TO postgres;

--
-- Name: prescricao_codprescricao_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.prescricao_codprescricao_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.prescricao_codprescricao_seq OWNER TO postgres;

--
-- Name: prescricao_codprescricao_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.prescricao_codprescricao_seq OWNED BY public.prescricao.codprescricao;


--
-- Name: seq_codepisodio; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.seq_codepisodio
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.seq_codepisodio OWNER TO postgres;

--
-- Name: servico; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.servico (
    nomeservico character varying(100) NOT NULL,
    descricao text
);


ALTER TABLE public.servico OWNER TO postgres;

--
-- Name: tipoato; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tipoato (
    nometipo character varying(255) NOT NULL,
    CONSTRAINT tipoato_nometipo_check CHECK (((nometipo)::text = ANY ((ARRAY['Triagem'::character varying, 'Consulta'::character varying, 'Exame'::character varying])::text[])))
);


ALTER TABLE public.tipoato OWNER TO postgres;

--
-- Name: utente; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.utente (
    numeroutente integer NOT NULL,
    sexo character(1),
    localidade character varying(255),
    idadeatual integer,
    CONSTRAINT utente_idadeatual_check CHECK ((idadeatual >= 0)),
    CONSTRAINT utente_sexo_check CHECK ((sexo = ANY (ARRAY['H'::bpchar, 'M'::bpchar])))
);


ALTER TABLE public.utente OWNER TO postgres;

--
-- Name: utilizador; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.utilizador (
    idutilizador integer NOT NULL,
    username character varying(100) NOT NULL,
    passwordhash character varying(255) NOT NULL,
    role character varying(20) NOT NULL,
    numfuncionario integer,
    ativo boolean DEFAULT true NOT NULL,
    datacriacao timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT utilizador_role_check CHECK (((role)::text = ANY ((ARRAY['admin'::character varying, 'medico'::character varying, 'enfermeiro'::character varying, 'rececionista'::character varying])::text[])))
);


ALTER TABLE public.utilizador OWNER TO postgres;

--
-- Name: utilizador_idutilizador_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.utilizador_idutilizador_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.utilizador_idutilizador_seq OWNER TO postgres;

--
-- Name: utilizador_idutilizador_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.utilizador_idutilizador_seq OWNED BY public.utilizador.idutilizador;


--
-- Name: internamento codinternamento; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.internamento ALTER COLUMN codinternamento SET DEFAULT nextval('public.internamento_codinternamento_seq'::regclass);


--
-- Name: loganonimizacao idlog; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loganonimizacao ALTER COLUMN idlog SET DEFAULT nextval('public.loganonimizacao_idlog_seq'::regclass);


--
-- Name: prescricao codprescricao; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.prescricao ALTER COLUMN codprescricao SET DEFAULT nextval('public.prescricao_codprescricao_seq'::regclass);


--
-- Name: utilizador idutilizador; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.utilizador ALTER COLUMN idutilizador SET DEFAULT nextval('public.utilizador_idutilizador_seq'::regclass);


--
-- Data for Name: ato; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.ato (codepisodio, dataentrada, datahorafim, nometipo, nomehospital, numfuncionarioprescreve, datahoraprescreve, prioridade, sintomas, observacoes) FROM stdin;
1	2024-01-10 10:00:00	2024-01-10 10:30:00	Triagem	Hospital Sao Jose	101	2024-01-10 10:20:00	3	Dores abdominais agudas	Score: Amarelo
1	2024-01-10 10:30:00	2024-01-10 11:30:00	Consulta	Hospital Sao Jose	101	2024-01-10 10:45:00	\N	\N	\N
2	2024-01-11 14:00:00	2024-01-11 14:30:00	Triagem	Hospital Santa Maria	103	2024-01-11 14:15:00	2	Febre 39.5, SpO2 92%	Score: Laranja
2	2024-01-11 14:30:00	2024-01-11 15:30:00	Exame	Hospital Santa Maria	103	2024-01-11 14:45:00	\N	\N	\N
3	2024-01-12 09:00:00	2024-01-12 09:30:00	Triagem	Hospital Pedro Hispano	105	2024-01-12 09:10:00	4	Dor no joelho direito	Score: Verde
4	2024-01-13 11:00:00	2024-01-13 11:30:00	Triagem	Hospital Sao Jose	101	2024-01-13 11:05:00	1	Dores no peito, sudorese	Score: Vermelho
4	2024-01-13 11:30:00	2024-01-13 12:30:00	Consulta	Hospital Sao Jose	107	2024-01-13 11:35:00	\N	\N	\N
9	2024-01-18 11:00:00	2024-01-18 11:30:00	Triagem	Hospital de Faro	107	2024-01-18 11:05:00	1	Paralisia facial, dificuldade na fala	Score: Vermelho - codigo AVC
9	2024-01-18 11:30:00	2024-01-18 12:30:00	Consulta	Hospital de Faro	107	2024-01-18 11:35:00	\N	\N	\N
11	2025-04-01 10:00:00	2025-04-01 10:30:00	Triagem	Hospital Santa Maria	103	2025-04-01 10:10:00	2	Febre 40, SpO2 88%	Score: Laranja
14	2026-03-22 09:00:00	2026-03-22 09:30:00	Triagem	Hospital Sao Jose	101	2026-03-22 09:20:00	3	Queda. Dor no punho direito.	Score: Amarelo
15	2026-03-22 14:00:00	2026-03-22 14:45:00	Triagem	Hospital Sao Jose	105	2026-03-22 14:30:00	3	Febre 38.8 ha 3 dias	Score: Amarelo
\.


--
-- Data for Name: enfermeiro; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.enfermeiro (numfuncionario) FROM stdin;
102
104
106
108
110
3002
\.


--
-- Data for Name: episodio; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.episodio (codepisodio, numeroutente, nomehospital, datahoraentrada, datahorasaida, estado, motivoadmissao) FROM stdin;
1	1	Hospital Sao Jose	2024-01-10 10:00:00	2024-01-10 12:00:00	Alta	Dores abdominais agudas
2	2	Hospital Santa Maria	2024-01-11 14:00:00	2024-01-11 16:00:00	Alta	Febre alta e dificuldade respiratoria
3	3	Hospital Pedro Hispano	2024-01-12 09:00:00	2024-01-12 11:00:00	Alta	Queda com traumatismo no joelho
5	5	Hospital Santa Maria	2024-01-14 15:00:00	2024-01-14 17:00:00	Alta	Crise de asma
6	6	Hospital de Braga	2024-01-15 10:00:00	2024-01-15 13:00:00	Alta	Cefaleias intensas
7	7	Hospital Garcia de Orta	2024-01-16 14:00:00	2024-01-16 17:00:00	Alta	Dores no peito
8	8	Hospital Beatriz Angelo	2024-01-17 09:00:00	2024-01-17 12:00:00	Alta	Corte profundo no antebraco
10	10	Hospital de Coimbra	2024-01-19 15:00:00	2024-01-19 18:00:00	Alta	Vomitos e desidratacao
12	12345	Hospital de Braga	2025-04-02 15:30:00	2025-04-02 18:00:00	Alta	Diabetes descompensada
13	1	Hospital de Braga	2025-04-01 09:00:00	2025-04-01 12:00:00	Alta	Dores lombares
4	4	Hospital Sao Jose	2024-01-13 11:00:00	\N	Internado	Dores no peito - suspeita de enfarte
9	9	Hospital de Faro	2024-01-18 11:00:00	\N	Internado	AVC isquemico
11	67890	Hospital Santa Maria	2025-04-01 10:00:00	\N	Internado	Pneumonia grave
14	1	Hospital Sao Jose	2026-03-22 09:00:00	\N	Em Curso	Queda em casa - suspeita de fratura
15	2	Hospital Sao Jose	2026-03-22 14:00:00	\N	Em Curso	Febre alta sem causa aparente
16	3	Hospital Sao Jose	2026-03-22 10:30:00	\N	Em Curso	Dores abdominais
17	4	Hospital Santa Maria	2026-03-22 08:45:00	\N	Em Curso	Acidente de trabalho
18	1	Hospital Sao Jose	2026-03-21 22:00:00	\N	Em Curso	Controlo pos-operatorio
19	2	Hospital Santa Maria	2026-03-22 11:00:00	\N	Em Curso	Crise hipertensiva
20	3	Hospital Curry Cabral	2026-03-22 13:00:00	\N	Em Curso	Avaliacao oncologica
21	4	Hospital Pedro Hispano	2026-03-22 08:30:00	\N	Em Curso	Dores musculares
22	5	Hospital de Braga	2026-03-22 15:00:00	\N	Em Curso	Tonturas e desmaio
23	6	Hospital Garcia de Orta	2026-03-21 23:30:00	\N	Em Curso	Intoxicacao alimentar
24	7	Hospital Beatriz Angelo	2026-03-22 07:00:00	\N	Em Curso	Traumatismo craniano leve
25	8	Hospital de Faro	2026-03-22 12:30:00	\N	Em Curso	Reacao alergica aguda
26	9	Hospital de Coimbra	2026-03-22 16:00:00	\N	Em Curso	Dores no peito
27	10	Hospital Sao Joao	2026-03-22 10:30:00	\N	Em Curso	Epistaxis intratavel
28	1	Hospital Sao Jose	2026-03-22 09:30:00	\N	Em Curso	Febre e tosse persistente
29	2	Hospital Santa Maria	2026-03-22 13:30:00	\N	Em Curso	Dores articulares
\.


--
-- Data for Name: funcionario; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.funcionario (numfuncionario, sexo, tipofuncionario) FROM stdin;
101	H	M
102	M	E
103	H	M
104	M	E
105	H	M
106	M	E
107	H	M
108	M	E
109	H	M
110	M	E
3001	H	M
3002	H	E
4001	H	M
\.


--
-- Data for Name: hospital; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.hospital (nomehospital, localizacao) FROM stdin;
Hospital Sao Jose	Lisboa
Hospital Santa Maria	Porto
Hospital Curry Cabral	Lisboa
Hospital Pedro Hispano	Matosinhos
Hospital de Braga	Braga
Hospital Garcia de Orta	Almada
Hospital Beatriz Angelo	Loures
Hospital de Faro	Faro
Hospital de Coimbra	Coimbra
Hospital Sao Joao	Porto
\.


--
-- Data for Name: internamento; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.internamento (codinternamento, codepisodio, nomehospital, nomeservico, cama, dataentrada, dataalta, motivointernamento, medicoresponsavel) FROM stdin;
1	4	Hospital Sao Jose	Cardiologia	2A-04	2024-01-13 12:30:00	\N	EAMCSST confirmado	101
2	9	Hospital de Faro	Neurologia	3B-07	2024-01-18 12:30:00	\N	AVC isquemico	107
3	11	Hospital Santa Maria	Pneumologia	1C-12	2025-04-01 11:30:00	\N	Pneumonia bacteriana	103
\.


--
-- Data for Name: loganonimizacao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.loganonimizacao (idlog, idutilizador, dataexportacao, tipoexportacao, numregistos) FROM stdin;
1	1	2026-05-05 19:20:01.169365	AES_CBC_episodios_ia	10
2	1	2026-05-05 19:22:03.407715	AES_CBC_episodios_ia	10
\.


--
-- Data for Name: medico; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.medico (numfuncionario, estagiario) FROM stdin;
101	f
103	t
105	f
107	t
109	f
3001	f
4001	f
\.


--
-- Data for Name: participacao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.participacao (codepisodio, datahorainicio, numfuncionario, nomehospital) FROM stdin;
1	2024-01-10 10:00:00	102	Hospital Sao Jose
1	2024-01-10 10:30:00	101	Hospital Sao Jose
2	2024-01-11 14:00:00	104	Hospital Santa Maria
4	2024-01-13 11:00:00	106	Hospital Sao Jose
9	2024-01-18 11:00:00	102	Hospital de Faro
14	2026-03-22 09:00:00	102	Hospital Sao Jose
15	2026-03-22 14:00:00	104	Hospital Sao Jose
\.


--
-- Data for Name: prescricao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.prescricao (codprescricao, codepisodio, nomehospital, dataato, nummedico, medicamento, dosagem, frequencia, observacoes, dataprescricao) FROM stdin;
1	1	Hospital Sao Jose	2024-01-10 10:30:00	101	Paracetamol	1g	3x dia	Tomar apos refeicoes	2026-04-23 20:21:55.632983
2	1	Hospital Sao Jose	2024-01-10 10:30:00	101	Buscopan	10mg	em SOS	Usar se dor intensa	2026-04-23 20:21:55.632983
3	4	Hospital Sao Jose	2024-01-13 11:30:00	107	Aspirina	300mg	1x dia	Nao interromper	2026-04-23 20:21:55.632983
4	9	Hospital de Faro	2024-01-18 11:30:00	107	Alteplase	0.9mg/kg IV	dose unica	Monitorizacao 24h	2026-04-23 20:21:55.632983
\.


--
-- Data for Name: servico; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.servico (nomeservico, descricao) FROM stdin;
Cardiologia	Doencas do coracao e sistema cardiovascular
Neurologia	Doencas do sistema nervoso
Pneumologia	Doencas do aparelho respiratorio
Cirurgia Geral	Procedimentos cirurgicos gerais
Medicina Interna	Doencas sistemicas
Ortopedia	Doencas do sistema musculo-esqueletico
Oncologia	Diagnostico e tratamento do cancro
Gastrenterologia	Doencas do aparelho digestivo
Nefrologia	Doencas do rim e sistema urinario
UCI	Unidade de Cuidados Intensivos
\.


--
-- Data for Name: tipoato; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tipoato (nometipo) FROM stdin;
Triagem
Consulta
Exame
\.


--
-- Data for Name: utente; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.utente (numeroutente, sexo, localidade, idadeatual) FROM stdin;
1	H	Lisboa	30
2	M	Porto	45
3	H	Matosinhos	60
4	M	Lisboa	25
5	H	Porto	50
6	M	Braga	35
7	H	Almada	55
8	M	Loures	40
9	H	Faro	65
10	M	Coimbra	28
67890	H	Lisboa	72
12345	M	Lisboa	65
\.


--
-- Data for Name: utilizador; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.utilizador (idutilizador, username, passwordhash, role, numfuncionario, ativo, datacriacao) FROM stdin;
1	admin	$2b$12$ZgEvA2A7I/WVzM2ZS6M/ouvxTcXPMuMzs4.XX3CsNnVlJZ7whYhU2	admin	\N	t	2026-04-23 20:21:29.888993
2	dr.silva	$2b$12$.st6blU2VpwoN2iZ7u0fYeoYhy.kvjqIdud9TVbSfCXOr0Ei.UAdS	medico	101	t	2026-04-23 20:21:29.888993
3	dr.costa	$2b$12$rY0yUtdephY1Jyc3s/pmfOa5pZsw3mKY6XTR3HwSdLZj9EGYHots2	medico	103	t	2026-04-23 20:21:29.888993
4	dr.ferreira	$2b$12$RIx1/J4y.fhICd6EOu9PnedqExwylK4qWcBGqKTO0a3ESPOJ1UqWq	medico	105	t	2026-04-23 20:21:29.888993
5	dr.santos	$2b$12$snhDAM8i1fVTTdLkdxFFlu2.T/xpWeVe2L1vcoFrl03iEAUfjvVli	medico	4001	t	2026-04-23 20:21:29.888993
6	enf.ana	$2b$12$M/.uKn7L8hu1Sit2Vp9tk.FYMU6UM2nB39zRNGnw4Ypv./MpBcBlm	enfermeiro	102	t	2026-04-23 20:21:29.888993
7	enf.joao	$2b$12$KgXjps2HZvgd1Y5gF7Ba1ODMzD6BXFoOayk8IZzwjzzVIqJXGlLXe	enfermeiro	104	t	2026-04-23 20:21:29.888993
8	rececao1	$2b$12$8E1ZL6k9ztXT2xyiX/QvYOPnr5NswPTBoJCEdr.EQjO90.XVASd2G	rececionista	\N	t	2026-04-23 20:21:29.888993
9	rececao2	$2b$12$u1GRX1H39OLLnpWnW7Ke9e1.5wd2wN3yu6Uyo4W1BnLC1CW2EULoG	rececionista	\N	t	2026-04-23 20:21:29.888993
\.


--
-- Name: internamento_codinternamento_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.internamento_codinternamento_seq', 3, true);


--
-- Name: loganonimizacao_idlog_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.loganonimizacao_idlog_seq', 2, true);


--
-- Name: prescricao_codprescricao_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.prescricao_codprescricao_seq', 4, true);


--
-- Name: seq_codepisodio; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.seq_codepisodio', 1, false);


--
-- Name: utilizador_idutilizador_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.utilizador_idutilizador_seq', 9, true);


--
-- Name: ato ato_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ato
    ADD CONSTRAINT ato_pkey PRIMARY KEY (dataentrada, codepisodio, nomehospital);


--
-- Name: enfermeiro enfermeiro_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enfermeiro
    ADD CONSTRAINT enfermeiro_pkey PRIMARY KEY (numfuncionario);


--
-- Name: episodio episodio_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.episodio
    ADD CONSTRAINT episodio_pkey PRIMARY KEY (codepisodio, nomehospital);


--
-- Name: funcionario funcionario_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.funcionario
    ADD CONSTRAINT funcionario_pkey PRIMARY KEY (numfuncionario);


--
-- Name: hospital hospital_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hospital
    ADD CONSTRAINT hospital_pkey PRIMARY KEY (nomehospital);


--
-- Name: internamento internamento_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.internamento
    ADD CONSTRAINT internamento_pkey PRIMARY KEY (codinternamento);


--
-- Name: loganonimizacao loganonimizacao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loganonimizacao
    ADD CONSTRAINT loganonimizacao_pkey PRIMARY KEY (idlog);


--
-- Name: medico medico_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.medico
    ADD CONSTRAINT medico_pkey PRIMARY KEY (numfuncionario);


--
-- Name: participacao participacao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.participacao
    ADD CONSTRAINT participacao_pkey PRIMARY KEY (numfuncionario, datahorainicio, codepisodio, nomehospital);


--
-- Name: prescricao prescricao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.prescricao
    ADD CONSTRAINT prescricao_pkey PRIMARY KEY (codprescricao);


--
-- Name: servico servico_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.servico
    ADD CONSTRAINT servico_pkey PRIMARY KEY (nomeservico);


--
-- Name: tipoato tipoato_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tipoato
    ADD CONSTRAINT tipoato_pkey PRIMARY KEY (nometipo);


--
-- Name: utente utente_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.utente
    ADD CONSTRAINT utente_pkey PRIMARY KEY (numeroutente);


--
-- Name: utilizador utilizador_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.utilizador
    ADD CONSTRAINT utilizador_pkey PRIMARY KEY (idutilizador);


--
-- Name: utilizador utilizador_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.utilizador
    ADD CONSTRAINT utilizador_username_key UNIQUE (username);


--
-- Name: idx_ato_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ato_tipo ON public.ato USING btree (nometipo);


--
-- Name: idx_episodio_estado; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_episodio_estado ON public.episodio USING btree (estado);


--
-- Name: idx_episodio_utente; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_episodio_utente ON public.episodio USING btree (numeroutente);


--
-- Name: idx_internamento_ativo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_internamento_ativo ON public.internamento USING btree (dataalta) WHERE (dataalta IS NULL);


--
-- Name: idx_utilizador_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_utilizador_user ON public.utilizador USING btree (username);


--
-- Name: ato ato_codepisodio_nomehospital_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ato
    ADD CONSTRAINT ato_codepisodio_nomehospital_fkey FOREIGN KEY (codepisodio, nomehospital) REFERENCES public.episodio(codepisodio, nomehospital) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: ato ato_nometipo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ato
    ADD CONSTRAINT ato_nometipo_fkey FOREIGN KEY (nometipo) REFERENCES public.tipoato(nometipo) ON DELETE RESTRICT;


--
-- Name: ato ato_numfuncionarioprescreve_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.ato
    ADD CONSTRAINT ato_numfuncionarioprescreve_fkey FOREIGN KEY (numfuncionarioprescreve) REFERENCES public.medico(numfuncionario) ON DELETE RESTRICT;


--
-- Name: enfermeiro enfermeiro_numfuncionario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.enfermeiro
    ADD CONSTRAINT enfermeiro_numfuncionario_fkey FOREIGN KEY (numfuncionario) REFERENCES public.funcionario(numfuncionario) ON DELETE CASCADE;


--
-- Name: episodio episodio_nomehospital_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.episodio
    ADD CONSTRAINT episodio_nomehospital_fkey FOREIGN KEY (nomehospital) REFERENCES public.hospital(nomehospital) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: episodio episodio_numeroutente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.episodio
    ADD CONSTRAINT episodio_numeroutente_fkey FOREIGN KEY (numeroutente) REFERENCES public.utente(numeroutente) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: internamento internamento_codepisodio_nomehospital_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.internamento
    ADD CONSTRAINT internamento_codepisodio_nomehospital_fkey FOREIGN KEY (codepisodio, nomehospital) REFERENCES public.episodio(codepisodio, nomehospital) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: internamento internamento_medicoresponsavel_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.internamento
    ADD CONSTRAINT internamento_medicoresponsavel_fkey FOREIGN KEY (medicoresponsavel) REFERENCES public.medico(numfuncionario) ON DELETE RESTRICT;


--
-- Name: internamento internamento_nomeservico_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.internamento
    ADD CONSTRAINT internamento_nomeservico_fkey FOREIGN KEY (nomeservico) REFERENCES public.servico(nomeservico) ON DELETE RESTRICT;


--
-- Name: loganonimizacao loganonimizacao_idutilizador_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.loganonimizacao
    ADD CONSTRAINT loganonimizacao_idutilizador_fkey FOREIGN KEY (idutilizador) REFERENCES public.utilizador(idutilizador) ON DELETE RESTRICT;


--
-- Name: medico medico_numfuncionario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.medico
    ADD CONSTRAINT medico_numfuncionario_fkey FOREIGN KEY (numfuncionario) REFERENCES public.funcionario(numfuncionario) ON DELETE CASCADE;


--
-- Name: participacao participacao_datahorainicio_codepisodio_nomehospital_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.participacao
    ADD CONSTRAINT participacao_datahorainicio_codepisodio_nomehospital_fkey FOREIGN KEY (datahorainicio, codepisodio, nomehospital) REFERENCES public.ato(dataentrada, codepisodio, nomehospital) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: participacao participacao_numfuncionario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.participacao
    ADD CONSTRAINT participacao_numfuncionario_fkey FOREIGN KEY (numfuncionario) REFERENCES public.funcionario(numfuncionario) ON DELETE RESTRICT;


--
-- Name: prescricao prescricao_dataato_codepisodio_nomehospital_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.prescricao
    ADD CONSTRAINT prescricao_dataato_codepisodio_nomehospital_fkey FOREIGN KEY (dataato, codepisodio, nomehospital) REFERENCES public.ato(dataentrada, codepisodio, nomehospital) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: prescricao prescricao_nummedico_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.prescricao
    ADD CONSTRAINT prescricao_nummedico_fkey FOREIGN KEY (nummedico) REFERENCES public.medico(numfuncionario) ON DELETE RESTRICT;


--
-- Name: utilizador utilizador_numfuncionario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.utilizador
    ADD CONSTRAINT utilizador_numfuncionario_fkey FOREIGN KEY (numfuncionario) REFERENCES public.funcionario(numfuncionario) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict vzUatFNJQ6GZnfpMHtc7qxDUEb93luCD30nWe3ofcbkZEVePjpsCSfYfXvSxv6m

