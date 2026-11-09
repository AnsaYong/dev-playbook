# Keycloak realm export

Keep the realm configuration in git so a fresh Keycloak can be rebuilt (stage 10).

Export after changing the realm in the admin UI:

```bash
docker compose exec keycloak /opt/keycloak/bin/kc.sh export \
  --dir /tmp/export --realm <realm> --users skip
docker compose cp keycloak:/tmp/export/. ./keycloak/realm-export/
```

Users are NOT exported here (they are in the backed-up Keycloak database).
Review the JSON for secrets before committing; replace client secrets with placeholders.
