# Bad App Block

The website blocker with an accountability partner.

Block distracting sites in every browser. Only your accountability partner can unlock them.

- **Every browser.** Block a site once. It is gone in all of them.
- **Your partner holds the key.** Strict mode opens only with their fingerprint.
- **Remember why you sat down.** Every blocked site shows a quote that sends you back to work.

Free and open source. No account. No tracking. [badappblock.org](https://badappblock.org)

## Prerequisites

macOS 14 or later.

## Install

1. [Download Bad App Block for Mac](https://github.com/dalmia/BadAppBlock/releases/latest/download/BadAppBlock.dmg) and open it. Allow it when macOS asks. A shield icon shows up in the menu bar at the top of your screen.
2. Click the shield, then **New block**. Give it a name, type a website such as `youtube.com` and click **Add**. Switch the block on and click **Save**.
3. Open any of the websites. They will be blocked.
4. Pick a friend to be your partner. In the **Strict mode** tab, type their email and click **Invite**. They accept from the email, with their fingerprint.
5. Once they accept, switch on strict mode. Now you cannot change, delete or switch off any block on your own.
6. To change anything, click **Ask to unlock**. Your partner gets an email, and only they can approve it, with their fingerprint.

## How it works

Bad App Block adds a network filter to your Mac. The filter checks which website each connection goes to and stops the ones you blocked, so it works in every browser.

Your list of blocked sites stays on your Mac. The server only sends the emails to your partner and keeps their passkey.

It needs two permissions, and macOS asks for each one:

- **Filter network content.** Switch it on in System Settings, then click Allow. This is the filter that blocks sites. It only sees which website a connection goes to, never what is on the page.
- **Control your browsers.** Lets the app swap a blocked tab in Safari, Chrome, Arc, Edge or Brave for a quote. Without it, or in other browsers, a blocked tab just does not load.

## Self-hosting

To build the app and run your own server, see [docs/self-hosting.md](docs/self-hosting.md).

## License

MIT Non-AI: MIT, but it may not be used to train AI. See [LICENSE](LICENSE).
