@echo off
echo === Repository System Setup ===
echo.

cd /d "%~dp0repository-api"

echo [1/4] Checking Composer dependencies...
call composer install --no-interaction

echo [2/4] Generating application key...
php artisan key:generate --no-interaction

echo [3/4] Running migrations and seeders...
echo NOTE: Update DB_PASSWORD in .env before running if migration fails.
php artisan migrate --seed --no-interaction

echo [4/4] Linking storage...
php artisan storage:link

echo.
echo === Setup Complete ===
echo Start API:  php artisan serve
echo Start App:  cd ..\repository_app ^&^& flutter run
echo.
echo Demo login: student@repository.local / password
pause
