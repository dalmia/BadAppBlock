# How to release BadAppBlock

GitHub builds the app, signs it, sends it to Apple to check, and puts `BadAppBlock.dmg` on the Releases page. You start it by pushing a version tag.

## One-time setup

Do these once, in order.

### 1. Make the Developer ID certificate

1. Open Xcode.
2. Go to Xcode > Settings > Accounts.
3. Pick your Apple ID, then the team, then click Manage Certificates.
4. Click + and pick Developer ID Application.

### 2. Save the certificate as a file

1. Open Keychain Access.
2. Under My Certificates, find "Developer ID Application: ..." and right-click it.
3. Pick Export, save it as `cert.p12`, and set a password. Remember the password.

### 3. Give GitHub the certificate

Run these in Terminal, in the folder where `cert.p12` is:

```
base64 -i cert.p12 | gh secret set DEVELOPER_ID_CERT_P12_BASE64 --repo dalmia/BadAppBlock
```

```
gh secret set DEVELOPER_ID_CERT_PASSWORD --repo dalmia/BadAppBlock
```

The second command asks for the password you set in step 2.

Then delete `cert.p12` from your Mac.

### 4. Give GitHub the App Store Connect key

You can reuse the key you already made for your other app. To make a new one: App Store Connect > Users and Access > Integrations > App Store Connect API, then click +. Give it the Admin role and download the `.p8` file.

```
gh secret set ASC_KEY_P8 --repo dalmia/BadAppBlock < AuthKey_XXXXXXXXXX.p8
```

```
gh secret set ASC_KEY_ID --repo dalmia/BadAppBlock
```

```
gh secret set ASC_ISSUER_ID --repo dalmia/BadAppBlock
```

The last two ask for the Key ID and the Issuer ID. Both are shown on the same App Store Connect page.

## Release a new version

Run these two commands, with the new version number:

```
git tag v0.1.0
```

```
git push origin v0.1.0
```

Watch it run on the Actions tab of the repo. When it finishes, `BadAppBlock.dmg` is on the Releases page: https://github.com/dalmia/BadAppBlock/releases

## Install it

1. Download `BadAppBlock.dmg` from the Releases page and open it.
2. Drag BadAppBlock onto the Applications folder.
3. Open BadAppBlock from Applications.
4. When macOS asks, open System Settings and allow the blocker.
