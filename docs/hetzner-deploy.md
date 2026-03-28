# Hetzner Deployment

This deployment targets:

- Docker app dir: `~/docker/blog.srinivasan.biz`
- Public URL: `https://blog2.srinivasan.biz`
- Existing nginx proxy block: `/etc/nginx/sites-available/nginx2`

## Files

- `.env.hetzner.example`: production env template.
- `scripts/prepare-hetzner-env.sh`: copies the template to `.env.hetzner`.

## Deploy flow

1. Create `.env.hetzner` from the example and set strong passwords.
2. Copy the repo contents and the chosen export folder to Hetzner.
3. Place `.env.hetzner` on the server as `.env`.
4. Run `./scripts/restore-local.sh exports/<timestamp> https://blog.srinivasan.biz https://blog2.srinivasan.biz` on Hetzner.
5. Verify `https://blog2.srinivasan.biz`.

## Notes

- The existing nginx block for `blog2.srinivasan.biz` already proxies to `http://localhost:8080`.
- The Hetzner deployment should bind WordPress to `127.0.0.1:50000` and nginx should proxy to `http://127.0.0.1:50000`.
- Because WordPress runs behind nginx TLS termination, `WP_HOME` and `WP_SITEURL` should be `https://blog2.srinivasan.biz`.
- `restore-local.sh` is reused on the server; despite its name, it also works for the Hetzner restore target.
- WordPress admin logins come from the restored database, not from `.env`.
