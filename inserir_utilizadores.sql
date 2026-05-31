-- Inserir Funcionarios
INSERT INTO Funcionario (NumFuncionario, Sexo, TipoFuncionario) VALUES
(101,  'H', 'M'),
(102,  'M', 'E'),
(103,  'H', 'M'),
(104,  'M', 'E'),
(105,  'H', 'M'),
(106,  'M', 'E'),
(107,  'H', 'M'),
(108,  'M', 'E'),
(109,  'H', 'M'),
(110,  'M', 'E'),
(3001, 'H', 'M'),
(3002, 'H', 'E'),
(4001, 'H', 'M');

INSERT INTO Medico (NumFuncionario, Estagiario) VALUES
(101,  FALSE),
(103,  TRUE),
(105,  FALSE),
(107,  TRUE),
(109,  FALSE),
(3001, FALSE),
(4001, FALSE);

INSERT INTO Enfermeiro (NumFuncionario) VALUES
(102),
(104),
(106),
(108),
(110),
(3002);

-- Inserir Utilizadores
INSERT INTO Utilizador (Username, PasswordHash, Role, NumFuncionario, Ativo) VALUES
('admin',       'placeholder', 'admin',        NULL, TRUE),
('dr.silva',    'placeholder', 'medico',        101, TRUE),
('dr.costa',    'placeholder', 'medico',        103, TRUE),
('dr.ferreira', 'placeholder', 'medico',        105, TRUE),
('dr.santos',   'placeholder', 'medico',       4001, TRUE),
('enf.ana',     'placeholder', 'enfermeiro',    102, TRUE),
('enf.joao',    'placeholder', 'enfermeiro',    104, TRUE),
('rececao1',    'placeholder', 'rececionista', NULL, TRUE),
('rececao2',    'placeholder', 'rececionista', NULL, TRUE);
