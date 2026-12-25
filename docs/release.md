# How to release BadAppBlock

GitHub builds the app, signs it for download with your Developer ID, sends it to Apple to check, and puts `BadAppBlock.dmg` on the Releases page. You start it by pushing a version tag.

The same steps run on a Mac with `scripts/release.sh`.

## One-time setup

Your own copy: first put your team ID, app ID and server address in `mac/Config.xcconfig`. In the commands below, `<owner>` is your GitHub user name.

Do these once, in order. Each `gh secret set` command stores one file or value on GitHub.

### 1. Save your Developer ID certificate as a file

1. Open Keychain Access. Click **login** on the left, then **My Certificates** at the top.
2. Right-click **Developer ID Application: <your name> (<your team ID>)** and choose **Export**.
3. Save it to the Desktop as `devid.p12`, format Personal Information Exchange. Set a password and remember it.

```
base64 -i ~/Desktop/devid.p12 | gh secret set DEVELOPER_ID_CERT_P12_BASE64 --repo <owner>/BadAppBlock
```

```
gh secret set DEVELOPER_ID_CERT_PASSWORD --repo <owner>/BadAppBlock
```

The second command asks for the password from step 3. Then delete `devid.p12`.

### 2. Make the two signing files (provisioning profiles)

1. Open developer.apple.com/account/resources/profiles/add.
2. Under Distribution, choose **Developer ID**, then Continue.
3. Choose **Mac**, App ID **<your app ID>**, then Continue.
4. Choose your Developer ID Application certificate, then Continue.
5. Name it `BadAppBlock App`, Generate, Download.
6. Repeat with App ID **<your app ID>.filter**, named `BadAppBlock Filter`.

```
base64 -i ~/Downloads/BadAppBlock_App.provisionprofile | gh secret set APP_PROFILE_BASE64 --repo <owner>/BadAppBlock
```

```
base64 -i ~/Downloads/BadAppBlock_Filter.provisionprofile | gh secret set FILTER_PROFILE_BASE64 --repo <owner>/BadAppBlock
```

Use the file names your browser saved.

### 3. Make the App Store Connect key, for Apple's check

1. Open appstoreconnect.apple.com/access/integrations/api, Team Keys, then **+**.
2. Name `BadAppBlock release`, access **Developer**, Generate.
3. Download the `AuthKey_XXXXXXXXXX.p8` file. It downloads once only.

```
gh secret set ASC_KEY_P8 --repo <owner>/BadAppBlock < ~/Downloads/AuthKey_XXXXXXXXXX.p8
```

```
gh secret set ASC_KEY_ID --repo <owner>/BadAppBlock
```

```
gh secret set ASC_ISSUER_ID --repo <owner>/BadAppBlock
```

The last two ask for the Key ID (on the key's row) and the Issuer ID (above the list).

## Release a new version

Raise `CURRENT_PROJECT_VERSION` in `mac/project.yml`, or macOS keeps the old blocker. Then run these two commands, with the new version number:

```
git tag v0.1.0
```

```
git push origin v0.1.0
```

The dmg appears on the Releases page, https://github.com/<owner>/BadAppBlock/releases, in about 15 minutes.

## Installing it

1. Download `BadAppBlock.dmg` from the Releases page and open it.
2. Drag BadAppBlock into Applications, then open it from Applications.
3. When macOS asks, allow the blocker in System Settings > General > Login Items & Extensions > Network Extensions.
