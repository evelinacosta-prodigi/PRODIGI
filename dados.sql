-- Hospitais
INSERT INTO Hospital (NomeHospital, Localizacao) VALUES
('Hospital Sao Jose',      'Lisboa'),
('Hospital Santa Maria',   'Porto'),
('Hospital Curry Cabral',  'Lisboa'),
('Hospital Pedro Hispano', 'Matosinhos'),
('Hospital de Braga',      'Braga'),
('Hospital Garcia de Orta','Almada'),
('Hospital Beatriz Angelo','Loures'),
('Hospital de Faro',       'Faro'),
('Hospital de Coimbra',    'Coimbra'),
('Hospital Sao Joao',      'Porto');

-- Utentes
INSERT INTO Utente (NumeroUtente, Sexo, Localidade, IdadeAtual) VALUES
(1,     'H', 'Lisboa',     30),
(2,     'M', 'Porto',      45),
(3,     'H', 'Matosinhos', 60),
(4,     'M', 'Lisboa',     25),
(5,     'H', 'Porto',      50),
(6,     'M', 'Braga',      35),
(7,     'H', 'Almada',     55),
(8,     'M', 'Loures',     40),
(9,     'H', 'Faro',       65),
(10,    'M', 'Coimbra',    28),
(67890, 'H', 'Lisboa',     72),
(12345, 'M', 'Lisboa',     65);

-- Tipos de Ato
INSERT INTO TipoAto (NomeTipo) VALUES
('Triagem'),
('Consulta'),
('Exame');

-- Servicos
INSERT INTO Servico (NomeServico, Descricao) VALUES
('Cardiologia',      'Doencas do coracao e sistema cardiovascular'),
('Neurologia',       'Doencas do sistema nervoso'),
('Pneumologia',      'Doencas do aparelho respiratorio'),
('Cirurgia Geral',   'Procedimentos cirurgicos gerais'),
('Medicina Interna', 'Doencas sistemicas'),
('Ortopedia',        'Doencas do sistema musculo-esqueletico'),
('Oncologia',        'Diagnostico e tratamento do cancro'),
('Gastrenterologia', 'Doencas do aparelho digestivo'),
('Nefrologia',       'Doencas do rim e sistema urinario'),
('UCI',              'Unidade de Cuidados Intensivos');

-- Episodios com Alta
INSERT INTO Episodio (CodEpisodio, NomeHospital, NumeroUtente, DataHoraEntrada, DataHoraSaida, Estado, MotivoAdmissao) VALUES
(1,  'Hospital Sao Jose',       1,  '2024-01-10 10:00:00', '2024-01-10 12:00:00', 'Alta',     'Dores abdominais agudas'),
(2,  'Hospital Santa Maria',    2,  '2024-01-11 14:00:00', '2024-01-11 16:00:00', 'Alta',     'Febre alta e dificuldade respiratoria'),
(3,  'Hospital Pedro Hispano',  3,  '2024-01-12 09:00:00', '2024-01-12 11:00:00', 'Alta',     'Queda com traumatismo no joelho'),
(5,  'Hospital Santa Maria',    5,  '2024-01-14 15:00:00', '2024-01-14 17:00:00', 'Alta',     'Crise de asma'),
(6,  'Hospital de Braga',       6,  '2024-01-15 10:00:00', '2024-01-15 13:00:00', 'Alta',     'Cefaleias intensas'),
(7,  'Hospital Garcia de Orta', 7,  '2024-01-16 14:00:00', '2024-01-16 17:00:00', 'Alta',     'Dores no peito'),
(8,  'Hospital Beatriz Angelo', 8,  '2024-01-17 09:00:00', '2024-01-17 12:00:00', 'Alta',     'Corte profundo no antebraco'),
(10, 'Hospital de Coimbra',     10, '2024-01-19 15:00:00', '2024-01-19 18:00:00', 'Alta',     'Vomitos e desidratacao'),
(12, 'Hospital de Braga',       12345, '2025-04-02 15:30:00', '2025-04-02 18:00:00', 'Alta',  'Diabetes descompensada'),
(13, 'Hospital de Braga',       1,  '2025-04-01 09:00:00', '2025-04-01 12:00:00', 'Alta',     'Dores lombares');

-- Episodios Internados
INSERT INTO Episodio (CodEpisodio, NomeHospital, NumeroUtente, DataHoraEntrada, DataHoraSaida, Estado, MotivoAdmissao) VALUES
(4,  'Hospital Sao Jose',       4,  '2024-01-13 11:00:00', NULL, 'Internado',  'Dores no peito - suspeita de enfarte'),
(9,  'Hospital de Faro',        9,  '2024-01-18 11:00:00', NULL, 'Internado',  'AVC isquemico'),
(11, 'Hospital Santa Maria',    67890, '2025-04-01 10:00:00', NULL, 'Internado', 'Pneumonia grave');

-- Episodios Em Curso
INSERT INTO Episodio (CodEpisodio, NomeHospital, NumeroUtente, DataHoraEntrada, DataHoraSaida, Estado, MotivoAdmissao) VALUES
(14, 'Hospital Sao Jose',       1,  '2026-03-22 09:00:00', NULL, 'Em Curso', 'Queda em casa - suspeita de fratura'),
(15, 'Hospital Sao Jose',       2,  '2026-03-22 14:00:00', NULL, 'Em Curso', 'Febre alta sem causa aparente'),
(16, 'Hospital Sao Jose',       3,  '2026-03-22 10:30:00', NULL, 'Em Curso', 'Dores abdominais'),
(17, 'Hospital Santa Maria',    4,  '2026-03-22 08:45:00', NULL, 'Em Curso', 'Acidente de trabalho'),
(18, 'Hospital Sao Jose',       1,  '2026-03-21 22:00:00', NULL, 'Em Curso', 'Controlo pos-operatorio'),
(19, 'Hospital Santa Maria',    2,  '2026-03-22 11:00:00', NULL, 'Em Curso', 'Crise hipertensiva'),
(20, 'Hospital Curry Cabral',   3,  '2026-03-22 13:00:00', NULL, 'Em Curso', 'Avaliacao oncologica'),
(21, 'Hospital Pedro Hispano',  4,  '2026-03-22 08:30:00', NULL, 'Em Curso', 'Dores musculares'),
(22, 'Hospital de Braga',       5,  '2026-03-22 15:00:00', NULL, 'Em Curso', 'Tonturas e desmaio'),
(23, 'Hospital Garcia de Orta', 6,  '2026-03-21 23:30:00', NULL, 'Em Curso', 'Intoxicacao alimentar'),
(24, 'Hospital Beatriz Angelo', 7,  '2026-03-22 07:00:00', NULL, 'Em Curso', 'Traumatismo craniano leve'),
(25, 'Hospital de Faro',        8,  '2026-03-22 12:30:00', NULL, 'Em Curso', 'Reacao alergica aguda'),
(26, 'Hospital de Coimbra',     9,  '2026-03-22 16:00:00', NULL, 'Em Curso', 'Dores no peito'),
(27, 'Hospital Sao Joao',       10, '2026-03-22 10:30:00', NULL, 'Em Curso', 'Epistaxis intratavel'),
(28, 'Hospital Sao Jose',       1,  '2026-03-22 09:30:00', NULL, 'Em Curso', 'Febre e tosse persistente'),
(29, 'Hospital Santa Maria',    2,  '2026-03-22 13:30:00', NULL, 'Em Curso', 'Dores articulares');

-- Atos Clinicos
INSERT INTO Ato (codepisodio, dataentrada, datahorafim, nometipo, nomehospital, numfuncionarioprescreve, datahoraprescreve, Prioridade, Sintomas, Observacoes) VALUES
(1,  '2024-01-10 10:00:00', '2024-01-10 10:30:00', 'Triagem',  'Hospital Sao Jose',       101, '2024-01-10 10:20:00', 3, 'Dores abdominais agudas', 'Score: Amarelo'),
(1,  '2024-01-10 10:30:00', '2024-01-10 11:30:00', 'Consulta', 'Hospital Sao Jose',       101, '2024-01-10 10:45:00', NULL, NULL, NULL),
(2,  '2024-01-11 14:00:00', '2024-01-11 14:30:00', 'Triagem',  'Hospital Santa Maria',    103, '2024-01-11 14:15:00', 2, 'Febre 39.5, SpO2 92%', 'Score: Laranja'),
(2,  '2024-01-11 14:30:00', '2024-01-11 15:30:00', 'Exame',    'Hospital Santa Maria',    103, '2024-01-11 14:45:00', NULL, NULL, NULL),
(3,  '2024-01-12 09:00:00', '2024-01-12 09:30:00', 'Triagem',  'Hospital Pedro Hispano',  105, '2024-01-12 09:10:00', 4, 'Dor no joelho direito', 'Score: Verde'),
(4,  '2024-01-13 11:00:00', '2024-01-13 11:30:00', 'Triagem',  'Hospital Sao Jose',       101, '2024-01-13 11:05:00', 1, 'Dores no peito, sudorese', 'Score: Vermelho'),
(4,  '2024-01-13 11:30:00', '2024-01-13 12:30:00', 'Consulta', 'Hospital Sao Jose',       107, '2024-01-13 11:35:00', NULL, NULL, NULL),
(9,  '2024-01-18 11:00:00', '2024-01-18 11:30:00', 'Triagem',  'Hospital de Faro',        107, '2024-01-18 11:05:00', 1, 'Paralisia facial, dificuldade na fala', 'Score: Vermelho - codigo AVC'),
(9,  '2024-01-18 11:30:00', '2024-01-18 12:30:00', 'Consulta', 'Hospital de Faro',        107, '2024-01-18 11:35:00', NULL, NULL, NULL),
(11, '2025-04-01 10:00:00', '2025-04-01 10:30:00', 'Triagem',  'Hospital Santa Maria',    103, '2025-04-01 10:10:00', 2, 'Febre 40, SpO2 88%', 'Score: Laranja'),
(14, '2026-03-22 09:00:00', '2026-03-22 09:30:00', 'Triagem',  'Hospital Sao Jose',       101, '2026-03-22 09:20:00', 3, 'Queda. Dor no punho direito.', 'Score: Amarelo'),
(15, '2026-03-22 14:00:00', '2026-03-22 14:45:00', 'Triagem',  'Hospital Sao Jose',       105, '2026-03-22 14:30:00', 3, 'Febre 38.8 ha 3 dias', 'Score: Amarelo');

-- Participacoes
INSERT INTO Participacao (codepisodio, datahorainicio, numfuncionario, nomehospital) VALUES
(1,  '2024-01-10 10:00:00', 102, 'Hospital Sao Jose'),
(1,  '2024-01-10 10:30:00', 101, 'Hospital Sao Jose'),
(2,  '2024-01-11 14:00:00', 104, 'Hospital Santa Maria'),
(4,  '2024-01-13 11:00:00', 106, 'Hospital Sao Jose'),
(9,  '2024-01-18 11:00:00', 102, 'Hospital de Faro'),
(14, '2026-03-22 09:00:00', 102, 'Hospital Sao Jose'),
(15, '2026-03-22 14:00:00', 104, 'Hospital Sao Jose');

-- Internamentos
INSERT INTO Internamento (CodEpisodio, NomeHospital, NomeServico, Cama, DataEntrada, DataAlta, MotivoInternamento, MedicoResponsavel) VALUES
(4,  'Hospital Sao Jose',    'Cardiologia', '2A-04', '2024-01-13 12:30:00', NULL, 'EAMCSST confirmado', 101),
(9,  'Hospital de Faro',     'Neurologia',  '3B-07', '2024-01-18 12:30:00', NULL, 'AVC isquemico', 107),
(11, 'Hospital Santa Maria', 'Pneumologia', '1C-12', '2025-04-01 11:30:00', NULL, 'Pneumonia bacteriana', 103);

-- Prescricoes
INSERT INTO Prescricao (CodEpisodio, NomeHospital, DataAto, NumMedico, Medicamento, Dosagem, Frequencia, Observacoes) VALUES
(1, 'Hospital Sao Jose',    '2024-01-10 10:30:00', 101, 'Paracetamol', '1g',    '3x dia',  'Tomar apos refeicoes'),
(1, 'Hospital Sao Jose',    '2024-01-10 10:30:00', 101, 'Buscopan',    '10mg',  'em SOS',  'Usar se dor intensa'),
(4, 'Hospital Sao Jose',    '2024-01-13 11:30:00', 107, 'Aspirina',    '300mg', '1x dia',  'Nao interromper'),
(9, 'Hospital de Faro',     '2024-01-18 11:30:00', 107, 'Alteplase',   '0.9mg/kg IV', 'dose unica', 'Monitorizacao 24h');
