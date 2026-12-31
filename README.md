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

1. [Download Bad App Block for Mac](https://github.com/dalmia/BadAppBlock/releases/latest/download/BadAppBlock.dmg). Allow it when macOS asks whether to open an app downloaded from the internet.
2. Create a new block and add the websites you want to block, such as `youtube.com`.
3. Open any of the websites. They will be blocked.
4. Pick an accountability partner and send an invite to their email in the **Strict mode** tab.
5. Once they accept, switch on `Strict Mode`. Now you cannot change, delete or switch off any block on your own.
6. To change anything, click `Ask to unlock`. Your partner gets an email. Once they approve it, you will be able to make the changes.

## How it works

Bad App Block adds a network filter to your Mac. The filter checks which website each connection goes to and stops the ones you blocked, so it works in every browser.

Your list of blocked sites stays on your Mac. The server only sends the emails to your partner and keeps their passkey.

It needs two permissions:

- **Filter network content.** This is the filter that blocks sites.
- **Control your browsers.** Lets the app swap a blocked tab with a motivational quote tab.

It opens by itself when you log in. To stop that, remove it from Open at Login in System Settings > General > Login Items & Extensions.

## Self-hosting

To build the app and run your own server, see [docs/self-hosting.md](docs/self-hosting.md).

## License

MIT Non-AI: MIT, but it may not be used to train AI. See [LICENSE](LICENSE).
