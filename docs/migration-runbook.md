# WordPress Migration Runbook

This repo sets up a local Docker-based dress rehearsal for migrating `blog.srinivasan.biz` from the current DigitalOcean VPS to Hetzner.

## What this stack does

- Runs WordPress on Docker with MariaDB.
- Pulls `wp-content` and a MySQL dump from DigitalOcean.
- Restores that content into a local Docker environment.
- Rewrites the production URL to a local URL so the site can be verified safely.
- Gives us a repeatable base that can later be copied to Hetzner.

## Files

- `docker-compose.yml`: local and server runtime.
- `.env.example`: environment variables to copy into `.env`.
- `scripts/bootstrap-local.sh`: initializes the local stack.
- `scripts/export-from-do.sh`: exports `wp-content` and the database from DigitalOcean.
- `scripts/restore-local.sh`: restores an export into local Docker and rewrites URLs.

## Assumptions

- Your SSH aliases already work:
  - `ssh do-aditara-root`
  - `ssh heu`
- `php`, `docker`, `docker compose`, `ssh`, `scp`, and `mysqldump` are available in WSL.
- The active WordPress site lives under `/var/www` on DigitalOcean.
- `wp-config.php` in `/var/www` contains the live database credentials.

## 1. Prepare local env

Copy the example env file and set strong passwords:

```bash
cp .env.example .env
```

At minimum, change:

- `DB_PASSWORD`
- `DB_ROOT_PASSWORD`

`WP_HOME` and `WP_SITEURL` control the local/public URL for the stack.

WordPress admin users and passwords do not come from `.env` after a restore. They come from the imported production database.

## 2. Bootstrap the local stack

```bash
./scripts/bootstrap-local.sh
```

This creates `state/` and starts Docker services.

## 3. Export from DigitalOcean

```bash
./scripts/export-from-do.sh
```

This creates a timestamped folder under `exports/` containing:

- `wp-content.tar.gz`
- `db.sql`
- `metadata.env`

If your WordPress path or SSH alias differs, override them:

```bash
REMOTE_HOST=do-aditara-root REMOTE_WP_PATH=/var/www ./scripts/export-from-do.sh
```

## 4. Restore locally

```bash
./scripts/restore-local.sh exports/<timestamp>
```

Optional explicit URL rewrite:

```bash
./scripts/restore-local.sh exports/<timestamp> https://blog.srinivasan.biz http://localhost:8080
```

## 5. Verify locally

Check:

- Home page loads.
- Admin login works with your existing WordPress credentials from the source site.
- Theme assets load.
- Posts and images render.
- Plugins do not fatal under PHP 8.2.
- Permalinks work.

Useful commands:

```bash
docker compose logs -f --tail=100
docker compose run --rm --profile tools wpcli plugin list --allow-root
docker compose run --rm --profile tools wpcli theme list --allow-root
```

## 6. Move to Hetzner

After local verification:

1. Copy this repo to `~/docker/blog.srinivasan.biz` on Hetzner.
2. Copy the validated `.env`.
3. Copy the chosen export directory if you want to restore from the laptop, or rerun the export closer to cutover time.
4. Run the same Docker stack on Hetzner.
5. Restore the latest export there, but rewrite URLs to `https://blog.srinivasan.biz`.
6. Point DNS or reverse proxy traffic only after the containerized site is verified.

## Gaps to resolve before final cutover

- The current nginx/TLS setup for Hetzner is not defined in this repo yet.
- We have not yet captured cron handling, backups, or automatic renewals.
- Some old plugins or theme code may fail on PHP 8.2 and need patching or replacement.
- If the DigitalOcean site stores uploads outside `wp-content`, the export script should be extended.
