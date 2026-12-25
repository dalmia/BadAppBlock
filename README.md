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

1. [Download Bad App Block for Mac](https://github.com/dalmia/BadAppBlock/releases/latest/download/BadAppBlock.dmg)
2. Add the websites you want to block
3. Open any of the websites. They will be blocked.
4. Invite your partner
5. Turn on strict mode
6. Your partner must approve any change

## How it works

Bad App Block adds a network filter to your Mac. The filter checks which website each connection goes to and stops the ones you blocked, so it works in every browser.

With strict mode on, no block can be changed until your partner approves by email, with their fingerprint. Your list of blocked sites stays on your Mac. The server only sends the emails to your partner and keeps their passkey.

It needs two permissions, and macOS asks for each one:

- **Filter network content.** Switch it on in System Settings, then click Allow. This is the filter that blocks sites. It only sees which website a connection goes to, never what is on the page.
- **Control your browsers.** Lets the app swap a blocked tab in Safari, Chrome, Arc, Edge or Brave for a quote. Without it, or in other browsers, a blocked tab just does not load.

## Self-hosting

To build the app and run your own server, see [docs/self-hosting.md](docs/self-hosting.md).

## License

MIT Non-AI: MIT, but it may not be used to train AI. See [LICENSE](LICENSE).
