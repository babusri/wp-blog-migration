# Hetzner Deployment

This deployment targets:

- Git clone dir: `~/docker/wp-blog-migration`
- Docker app dir: `~/docker/blog.srinivasan.biz`
- Public URL: `https://blog.srinivasan.biz`
- Existing nginx proxy block on Hetzner

## Files

- `.env.hetzner.example`: production env template.
- `scripts/prepare-hetzner-env.sh`: copies the template to `.env.hetzner`.
- `scripts/deploy-hetzner-sync.sh`: syncs repo-managed files into the live app dir while preserving runtime data.

## Deploy flow

1. Create `.env.hetzner` from the example and set strong passwords.
2. Clone this repo on Hetzner to `~/docker/wp-blog-migration`.
3. Place `.env.hetzner` on the server as `~/docker/blog.srinivasan.biz/.env`.
4. Run `./scripts/deploy-hetzner-sync.sh` from the clone to update the live app dir.
5. Copy or export the chosen restore folder under `~/docker/blog.srinivasan.biz/exports/`.
6. Run `./scripts/restore-local.sh exports/<timestamp> https://blog.srinivasan.biz https://blog.srinivasan.biz` inside `~/docker/blog.srinivasan.biz`.
7. Verify `https://blog.srinivasan.biz`.

## Notes

- The Hetzner deployment should bind WordPress to `127.0.0.1:50000` and nginx should proxy to `http://127.0.0.1:50000`.
- Because WordPress runs behind nginx TLS termination, `WP_HOME` and `WP_SITEURL` should be `https://blog.srinivasan.biz`.
- `restore-local.sh` is reused on the server; despite its name, it also works for the Hetzner restore target.
- WordPress admin logins come from the restored database, not from `.env`.
- `deploy-hetzner-sync.sh` preserves `.env`, `.env.hetzner`, `exports/`, and `state/` in the live app dir.
