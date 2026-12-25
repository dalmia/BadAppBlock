# Self-hosting

To build Bad App Block yourself and run your own server, you need:

- **An Apple Developer account**, for a Developer ID certificate, two Developer ID provisioning profiles and an App Store Connect key. [release.md](release.md) shows how to make each one and how to release.
- **Your own team ID and app ID.** Put them in `mac/Config.xcconfig`, in place of `25F66SJG8Z` and `com.dalmia.badappblock`.
- **A free Cloudflare account**, for the server in `server/`. It sends the emails to the partner through [Resend](https://resend.com), from a domain you own. Add the domain in Resend and make a key with sending access. Put your sending address in `EMAIL_FROM` and your own address in `routes`, both in `server/wrangler.toml`. In `server/`, run:

  ```bash
  npm install
  npx wrangler kv namespace create KV
  ```

  Put the `id` it prints into `server/wrangler.toml`, under `[[kv_namespaces]]`. Then run these. `ALERT_EMAIL` is your own address, for a warning when the server nears its email limits:

  ```bash
  npx wrangler secret put RESEND_API_KEY
  npx wrangler secret put ALERT_EMAIL
  npx wrangler deploy
  ```

- **Your server's address in the app.** Put your server's address into `SERVER_URL` in `mac/Config.xcconfig`. Keep the `$()` after `https:/`, as in the file.

Rules for working on the code are in [AGENTS.md](../AGENTS.md). Run every check with `scripts/verify.sh`.
