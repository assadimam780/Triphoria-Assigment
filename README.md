# DevOps Assessment: Terraform + Database Reliability

Complete solution for the DevOps assessment covering AWS infrastructure (Terraform), local PostgreSQL database setup, migrations, seed data, query indexing, backup/restore scripts, and GitHub Actions CI.

## Repository Structure

```text
devops-assessment/
├── infra/
│   ├── modules/
│   │   ├── network/     # VPC, subnets, NAT, security groups
│   │   ├── ecs/         # ALB, ECS cluster, task definition, service
│   │   └── rds/         # RDS PostgreSQL in private subnets
│   └── envs/
│       ├── dev/         # Smaller sizing, 3-day backups, no deletion protection
│       └── prod/        # Larger sizing, 14-day backups, deletion protection
├── migrations/          # SQL schema + seed data
├── scripts/
│   ├── backup.sh        # Timestamped pg_dump backup
│   └── restore.sh       # Restore into fresh database
├── docker-compose.yml   # Local PostgreSQL
└── .github/workflows/   # Terraform CI on PRs
```

## Architecture (Part 1 & 2)

**Traffic flow:** Internet → ALB (public subnets) → ECS/Fargate (private subnets) → RDS PostgreSQL (private subnets)

**Security groups:**
- **ALB SG:** Allows HTTP/HTTPS (80/443) from the internet
- **ECS SG:** Allows traffic from ALB only on port 80
- **RDS SG:** Allows PostgreSQL (5432) from ECS SG only — RDS is not publicly accessible

**Environment differences:**

| Setting | dev | prod |
|---------|-----|------|
| ECS CPU/Memory | 256 / 512 | 512 / 1024 |
| ECS desired count | 1 | 2 |
| RDS instance | db.t3.micro | db.t3.small |
| Storage | 20 GB | 100 GB |
| Backup retention | 3 days | 14 days |
| Deletion protection | false | true |
| Multi-AZ | false | true |

---

## Part 3: Terraform Review Commands

From either environment directory:

```bash
cd infra/envs/dev

terraform fmt -recursive ../..
terraform init
terraform validate

# Plan-only (no real AWS deployment required)
export AWS_ACCESS_KEY_ID=fake
export AWS_SECRET_ACCESS_KEY=fake
export AWS_DEFAULT_REGION=ap-south-1
terraform plan -refresh=false
```

Repeat for `infra/envs/prod`.

> **Note:** Actual AWS deployment is not required. Set dummy AWS credentials for plan-only runs. Each environment uses `plan_only = true` in `terraform.tfvars` to skip credential validation.

---

## Part 4: Local Database Setup

### Prerequisites

- Docker & Docker Compose
- PostgreSQL client tools (`pg_dump`, `psql`) for backup/restore scripts

### Start the database

```bash
docker compose up -d
```

This starts PostgreSQL 15 and automatically runs migrations from `migrations/` on first boot:
- `001_create_tables.sql` — creates `hotel_bookings` and `booking_events`
- `002_seed_data.sql` — inserts 120 bookings, 5 orgs, 7 cities, 5 statuses, and events

### Verify tables and seed data

```bash
docker compose exec postgres psql -U hoteladmin -d hoteldb -c "\dt"
docker compose exec postgres psql -U hoteladmin -d hoteldb -c "SELECT COUNT(*) FROM hotel_bookings;"
docker compose exec postgres psql -U hoteladmin -d hoteldb -c "SELECT COUNT(*) FROM booking_events;"
docker compose exec postgres psql -U hoteladmin -d hoteldb -c "SELECT city, COUNT(*) FROM hotel_bookings GROUP BY city ORDER BY city;"
```

Expected: **120** hotel bookings and **~120** booking events.

---

## Part 5: Index Optimization

**Query to optimize:**

```sql
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;
```

**Index added** (in `migrations/001_create_tables.sql`):

```sql
CREATE INDEX idx_hotel_bookings_city_created_at_org_status
    ON hotel_bookings (city, created_at, org_id, status);
```

**Why this index:**
1. **`city`** — equality filter in WHERE; placed first for selective lookup
2. **`created_at`** — range filter (`>= NOW() - 30 days`); supports btree range scan after city match
3. **`org_id, status`** — included in the index to support GROUP BY without extra heap lookups (covering index)

**Verify index usage:**

```bash
docker compose exec postgres psql -U hoteladmin -d hoteldb -c "
EXPLAIN ANALYZE
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;"
```

Look for `Index Scan` or `Index Only Scan` on `idx_hotel_bookings_city_created_at_org_status`.

---

## Part 6: Backup and Restore

### Create a backup

```bash
chmod +x scripts/backup.sh scripts/restore.sh
./scripts/backup.sh
```

Creates a timestamped SQL dump in `backups/hoteldb_YYYYMMDD_HHMMSS.sql`.

### Restore into a fresh database

```bash
./scripts/restore.sh
```

Restores the latest backup into `hoteldb_restored` (override with `RESTORE_DB=mydb ./scripts/restore.sh`).

### Verify restore success

After restore, the script prints row counts. You can also verify manually:

```bash
psql -h localhost -U hoteladmin -d hoteldb_restored -c "
SELECT 'hotel_bookings' AS tbl, COUNT(*) FROM hotel_bookings
UNION ALL
SELECT 'booking_events', COUNT(*) FROM booking_events;"
```

Compare counts with the original database:

```bash
psql -h localhost -U hoteladmin -d hoteldb -c "SELECT COUNT(*) FROM hotel_bookings;"
psql -h localhost -U hoteladmin -d hoteldb_restored -c "SELECT COUNT(*) FROM hotel_bookings;"
```

Counts should match. Spot-check a sample row:

```bash
psql -h localhost -U hoteladmin -d hoteldb -c "SELECT id, city, status, amount FROM hotel_bookings LIMIT 3;"
psql -h localhost -U hoteladmin -d hoteldb_restored -c "SELECT id, city, status, amount FROM hotel_bookings LIMIT 3;"
```

---

## GitHub Actions (Optional Part 3)

Workflow: `.github/workflows/terraform.yml`

On every pull request touching `infra/**`, it runs for both `dev` and `prod`:
- `terraform fmt -check`
- `terraform init`
- `terraform validate`
- `terraform plan -refresh=false`

Plan output is uploaded as a workflow artifact and posted as a PR comment.

---

## Submission Checklist

- [x] Terraform infrastructure code (VPC, ALB, ECS, RDS, security groups)
- [x] `dev` and `prod` environment examples with separate variables, tfvars, backend, sizing
- [x] Docker Compose for PostgreSQL
- [x] SQL migration files
- [x] Seed data script (120 bookings, multiple cities/orgs/statuses, events)
- [x] Index for query optimization with README explanation
- [x] `scripts/backup.sh` — timestamped dump
- [x] `scripts/restore.sh` — restore to fresh database
- [x] README with setup and verification steps
- [x] GitHub Actions workflow for Terraform plan on PRs

---

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_USER` | hoteladmin | Database user |
| `POSTGRES_PASSWORD` | hotelpass | Database password |
| `POSTGRES_DB` | hoteldb | Database name |
| `POSTGRES_HOST` | localhost | Host for backup/restore |
| `POSTGRES_PORT` | 5432 | Port |
| `RESTORE_DB` | hoteldb_restored | Target DB for restore |
| `BACKUP_DIR` | ./backups | Backup output directory |

Copy `.env.example` to `.env` to override defaults.
