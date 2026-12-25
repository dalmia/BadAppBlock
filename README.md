# BadAppBlock

Blocks websites in every browser on your Mac.

- Make blocks of websites and switch each one on or off.
- Strict mode: only your accountability partner can unlock it, with their fingerprint.
- A blocked site shows a quote instead.

Mac only. Free and open source.

## Install

1. Download `BadAppBlock.dmg` from the [Releases page](https://github.com/dalmia/BadAppBlock/releases).
2. Open it and drag BadAppBlock into Applications.
3. Open BadAppBlock from Applications.
4. When macOS asks, open System Settings > General > Login Items & Extensions > Network Extensions and switch BadAppBlock on. On macOS 14, open System Settings > Privacy & Security and click **Allow** under Security.
5. Click **Allow** on "BadAppBlock would like to filter network content".
6. When macOS asks if BadAppBlock may control Safari, Chrome or another browser, allow it, so a blocked tab shows a quote.

## Run your own copy

To build it yourself and run your own server, you need:

- **An Apple Developer account**, for a Developer ID certificate, two Developer ID provisioning profiles and an App Store Connect key. [docs/release.md](docs/release.md) shows how to make each one and how to release.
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

Rules for working on the code are in [AGENTS.md](AGENTS.md). Run every check with `scripts/verify.sh`.

## License

MIT Non-AI: MIT, but it may not be used to train AI. See [LICENSE](LICENSE).
