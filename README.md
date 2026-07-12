# Repository System

Full-stack academic repository platform with **Flutter** mobile app, **Laravel** REST API, and **PostgreSQL** database.

## Project Structure

```
repository_system/
├── repository-api/     # Laravel 13 REST API
└── repository_app/     # Flutter mobile app
```

## Prerequisites

- PHP 8.3+ with extensions: `pdo_pgsql`, `mbstring`, `openssl`, `fileinfo`
- Composer
- PostgreSQL 16+ (your install uses port **9394**)
- Flutter 3.x SDK
- Android Studio / emulator (or physical device)

---

## 1. PostgreSQL Setup

1. Open **pgAdmin** or psql and create the database:

```sql
CREATE DATABASE repository_db;
```

2. Update `repository-api/.env` with your PostgreSQL password:

```env
DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=9394
DB_DATABASE=repository_db
DB_USERNAME=postgres
DB_PASSWORD=your_password_here
```

---

## 2. Laravel API Setup

```powershell
cd repository-api

# Install dependencies (already done if vendor exists)
composer install

# Generate key (if not done)
php artisan key:generate

# Run migrations and seed demo data
php artisan migrate --seed

# Create storage symlink for file uploads
php artisan storage:link

# Start API server
php artisan serve
```

API runs at: **http://127.0.0.1:8000**

### Demo Accounts (after seeding)

| Role     | Email                      | Password  |
|----------|----------------------------|-----------|
| Admin    | admin@repository.local     | password  |
| Lecturer | lecturer@repository.local  | password  |
| Student  | student@repository.local   | password  |

### API Base URL

```
http://127.0.0.1:8000/api/v1
```

---

## 3. Flutter App Setup

```powershell
cd repository_app

flutter pub get

# Enable Developer Mode on Windows if prompted (for plugin symlinks)
# Settings > Privacy & Security > For developers > Developer Mode

flutter run
```

### API URL Configuration

Edit `repository_app/lib/core/constants/api_constants.dart`:

| Environment        | baseUrl                              |
|--------------------|--------------------------------------|
| Android emulator   | `http://10.0.2.2:8000/api/v1`        |
| iOS simulator      | `http://127.0.0.1:8000/api/v1`       |
| Physical device    | `http://YOUR_PC_IP:8000/api/v1`      |

---

## Features Included

### Mobile App (Flutter)
- Splash, login, register with department selection
- Bottom navigation: Home, Search, Upload, Library, Profile
- Browse categories, recent & featured items
- Full-text search with filters and sorting
- Multi-step upload wizard (file + metadata + submit)
- My uploads & favorites library
- Item detail with download & favorite
- Review queue (lecturer/admin)
- Notifications & admin stats dashboard
- Material 3 UI with custom theme

### Backend API (Laravel)
- Sanctum token authentication
- Role-based access: student, lecturer, admin
- Repository items CRUD with file upload
- Submit → review → publish workflow
- Categories, departments, tags
- Favorites, notifications, activity logs
- Download tracking
- Admin user management & stats

### Database (PostgreSQL)
- users, departments, categories
- repository_items, authors, tags
- reviews, favorites, notifications
- activity_logs, downloads

---

## API Endpoints (Quick Reference)

| Method | Endpoint                    | Auth     |
|--------|-----------------------------|----------|
| POST   | /api/v1/register            | Public   |
| POST   | /api/v1/login               | Public   |
| GET    | /api/v1/items               | Optional |
| GET    | /api/v1/categories          | Public   |
| POST   | /api/v1/items               | Student+ |
| POST   | /api/v1/items/{id}/submit   | Owner    |
| GET    | /api/v1/favorites           | Auth     |
| GET    | /api/v1/reviews/pending     | Lecturer |
| GET    | /api/v1/admin/stats         | Admin    |

---

## Troubleshooting

**PostgreSQL connection failed**
- Verify service is running: `Get-Service postgresql*`
- Confirm port in `postgresql.conf` (default install may use 9394, not 5432)
- Check password in `.env`

**Flutter can't reach API**
- Ensure `php artisan serve` is running
- Use `10.0.2.2` for Android emulator, not `localhost`
- Enable cleartext HTTP (already configured in AndroidManifest)

**File upload fails**
- Run `php artisan storage:link`
- Check `storage/app/public` is writable

---

## Development Phases Completed

- [x] Phase 1: Auth + navigation shell
- [x] Phase 2: Categories + item listing
- [x] Phase 3: Item detail + download
- [x] Phase 4: Upload flow
- [x] Phase 5: Search & filters
- [x] Phase 6: Favorites & library
- [x] Phase 7: Review workflow
- [x] Phase 8: Admin + notifications

---

## License

MIT

## Enquires

For any enquires please contact *HackCoder IT Services* on 07039537938 or 09024764263
