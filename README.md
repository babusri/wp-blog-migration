# wp-blog-migration

Migrate a WordPress blog from an existing VPS-based install on an old site to a Docker-based deployment on a new site.

The production blog URL is `https://blog.srinivasan.biz`.

This repo contains the Docker Compose setup, migration scripts, and deployment notes used to:

- export the current WordPress files and database from the old site
- restore the blog into a local Docker environment for verification
- deploy the validated copy to the new site behind nginx

The old site is a non-containerized WordPress installation with nginx and a local database.

The new site runs WordPress and MariaDB in Docker, with nginx terminating TLS and proxying to the containerized app.

See [docs/migration-runbook.md](/home/babus/git/wp-blog-migration/docs/migration-runbook.md) for the migration flow and [docs/hetzner-deploy.md](/home/babus/git/wp-blog-migration/docs/hetzner-deploy.md) for the target deployment notes.
