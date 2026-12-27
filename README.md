# Grok Usage

A macOS app that shows your Grok weekly usage, including Grok Build.

Grok does not publish a public usage API for the shared weekly pool. This app signs into grok.com and reads the same usage data shown in Settings → Usage.

## What it shows

- Percent of the weekly pool used
- Time until the weekly reset
- Extra Usage Credits, when Grok reports them
- Product breakdown for Chat, Build, Imagine, Voice, API, and related products

## Open it

The installed app lives at `/Applications/Grok Usage.app`. Open it from Applications, Spotlight, or the Dock. Closing the window leaves it running in the menu bar.

Sign in, the usage page, and Open at Login live in **Grok Usage > Settings**. Usage refreshes every minute, or from the refresh button in the window toolbar or menu bar panel.

## Install

Download `Grok Usage.dmg` from the latest GitHub Release, open it, and drag **Grok Usage** onto **Applications**.

## Build and run

```sh
./Scripts/build-app.sh
open "dist/Grok Usage.app"
```

To build a drag-to-Applications installer:

```sh
./Scripts/build-dmg.sh
```

That writes `dist/Grok Usage.dmg`.

On first launch, open **Grok Usage > Settings**, choose **Sign in to Grok**, then refresh. The session stays in the app so later refreshes can run in the background.

Turn on **Open at Login** in Settings if you want it to come back after a restart.
