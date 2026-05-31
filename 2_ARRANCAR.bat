@echo off
chcp 65001 >nul
echo =====================================================
echo   PRODIGI — Arrancar servidor
echo   Autora: Evelina Costa
echo =====================================================
echo.
echo A iniciar o servidor Flask...
echo Nao feches esta janela enquanto o sistema estiver a funcionar!
echo.
echo Quando o servidor arrancar:
echo   1. Abre o ficheiro index.html no browser
echo   2. Faz login com: admin / admin123
echo.
echo Para parar o servidor: pressiona Ctrl+C
echo =====================================================
echo.

REM Adicionar PostgreSQL ao PATH se necessário
if exist "C:\Program Files\PostgreSQL\17\bin\psql.exe" set PATH=C:\Program Files\PostgreSQL\17\bin;%PATH%
if exist "C:\Program Files\PostgreSQL\16\bin\psql.exe" set PATH=C:\Program Files\PostgreSQL\16\bin;%PATH%
if exist "C:\Program Files\PostgreSQL\15\bin\psql.exe" set PATH=C:\Program Files\PostgreSQL\15\bin;%PATH%
if exist "C:\Program Files\PostgreSQL\14\bin\psql.exe" set PATH=C:\Program Files\PostgreSQL\14\bin;%PATH%

python app.py
pause
