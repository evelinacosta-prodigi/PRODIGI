@echo off
chcp 65001 >nul
echo =====================================================
echo   PRODIGI — Instalação automática
echo   Autora: Evelina Costa
echo =====================================================
echo.

REM ── Verificar Python ──────────────────────────────────
python --version >nul 2>&1
if errorlevel 1 (
    echo [ERRO] Python não encontrado!
    echo Por favor instala o Python 3.10+ em: https://www.python.org/downloads/
    echo Marca a opção "Add Python to PATH" durante a instalação.
    pause
    exit /b 1
)
echo [OK] Python encontrado.

REM ── Verificar PostgreSQL ──────────────────────────────
psql --version >nul 2>&1
if errorlevel 1 (
    echo.
    echo [AVISO] psql não encontrado no PATH.
    echo Vou tentar encontrar o PostgreSQL instalado...

    REM Tentar caminhos comuns
    set PGBIN=
    if exist "C:\Program Files\PostgreSQL\17\bin\psql.exe" set PGBIN=C:\Program Files\PostgreSQL\17\bin
    if exist "C:\Program Files\PostgreSQL\16\bin\psql.exe" set PGBIN=C:\Program Files\PostgreSQL\16\bin
    if exist "C:\Program Files\PostgreSQL\15\bin\psql.exe" set PGBIN=C:\Program Files\PostgreSQL\15\bin
    if exist "C:\Program Files\PostgreSQL\14\bin\psql.exe" set PGBIN=C:\Program Files\PostgreSQL\14\bin

    if "%PGBIN%"=="" (
        echo [ERRO] PostgreSQL não encontrado!
        echo Por favor instala o PostgreSQL em: https://www.postgresql.org/download/windows/
        pause
        exit /b 1
    )
    set PATH=%PGBIN%;%PATH%
    echo [OK] PostgreSQL encontrado em: %PGBIN%
) else (
    echo [OK] PostgreSQL encontrado.
)

REM ── Instalar dependências Python ───────────────────────
echo.
echo A instalar dependências Python...
pip install -r requirements.txt --quiet
if errorlevel 1 (
    echo [ERRO] Falha ao instalar dependências!
    pause
    exit /b 1
)
echo [OK] Dependências instaladas.

REM ── Criar e popular a base de dados ───────────────────
echo.
echo A criar a base de dados hospitalfdb...

REM Definir password do postgres (alterar se necessário)
set PGPASSWORD=

psql -U postgres -c "CREATE DATABASE hospitalfdb;" >nul 2>&1
echo A importar dados...
psql -U postgres -d hospitalfdb -f backup_hospitalfdb.sql >nul 2>&1
if errorlevel 1 (
    echo [AVISO] Erro ao importar — a BD pode ja existir. A tentar continuar...
)
echo [OK] Base de dados configurada.

REM ── Configurar passwords bcrypt ────────────────────────
echo.
echo A configurar passwords dos utilizadores...
python fix_passwords.py
echo [OK] Passwords configuradas.

echo.
echo =====================================================
echo   Instalação concluída!
echo   Agora corre o ficheiro: 2_ARRANCAR.bat
echo =====================================================
pause
