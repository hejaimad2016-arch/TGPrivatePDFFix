# TGPrivatePDFFix

A rootless Theos tweak project targeting the App Store build of Telegram for iOS (`ph.telegra.Telegraph`) on Dopamine.

## What it currently does

When Telegram's `TGDocumentController` loads a document, the tweak attempts to read its private `_documentURL` property. If that value is a local file URL ending in `.pdf`, it copies the PDF into Telegram's Documents directory and presents the iOS **Open In** menu.

## Important compatibility caveat

`TGDocumentController` and `_documentURL` are private Telegram implementation details, not a stable public API. Their presence, visibility, type, and lifecycle can change between Telegram releases. The project can compile even if the class or property is absent at runtime. This code also intentionally handles only local file URLs; remote URLs require integration with Telegram's document download/cache implementation. Runtime testing against the exact installed Telegram build is required.

The tweak automatically attempts to show the Open In menu when a qualifying PDF document controller loads. It does not bypass Telegram's access controls or decrypt protected content.

## Build with GitHub Actions

1. Create a GitHub repository named `TGPrivatePDFFix`.
2. Upload the contents of this folder, preserving `.github/workflows/build.yml`.
3. Push/commit to the `main` branch, or run **Build TGPrivatePDFFix** manually from the Actions tab.
4. Download the `TGPrivatePDFFix-rootless-deb` artifact from a successful workflow run.
5. Install the `.deb` with Sileo on a Dopamine rootless device.

The workflow uses `Randomblock1/theos-action` to install Theos on a hosted Linux runner. The Theos rootless package scheme installs tweak files under `/var/jb` and produces an `iphoneos-arm64` package.

## Local build

With Theos installed:

```sh
make clean package FINALPACKAGE=1
```

The package will be created under `packages/`.

## Project layout

```text
TGPrivatePDFFix/
├── .github/workflows/build.yml
├── Makefile
├── TGPrivatePDFFix.plist
├── Tweak.xm
├── control
└── README.md
```

## Troubleshooting

- If GitHub Actions fails, open the failed job and inspect the first compiler or packaging error.
- If the package installs but no menu appears, verify the installed Telegram bundle identifier is `ph.telegra.Telegraph`, then inspect device logs for `[TGPrivatePDFFix]` messages.
- If Telegram changed its document controller or URL property, update the hook after identifying the correct class/property for that Telegram version. Do not assume `_documentURL` exists.
