# eFootball Tracker (MVP)

## Build the IPA from a Windows laptop
1. Create a free account at github.com and a new repository.
2. Unzip this project and upload everything inside the folder, including the hidden `.github` folder
   (GitHub Desktop does this reliably).
3. Open the Actions tab and run "Build IPA" (it also runs on upload).
4. Download the `eFootballTracker-ipa` artifact and unzip it.
Private repositories have limited free macOS build minutes.

## Install on iPhone
Install `eFootballTracker.ipa` with iLoader, using your Apple ID. With a free Apple ID the app
expires after 7 days and must be refreshed or reinstalled.

## Build on a Mac instead
`brew install xcodegen && xcodegen generate`, then open the project in Xcode and press Run.

## AI assistant (optional, API use is paid)
1. In backend/: `npx wrangler deploy worker.js --name efootball-ai --compatibility-date 2026-12-01`
2. `npx wrangler secret put ANTHROPIC_API_KEY --name efootball-ai`
3. `npx wrangler secret put APP_TOKEN --name efootball-ai` (a long random password)
4. In the app: Settings > AI backend: enter the worker URL and the same token.
Set a spending limit in the Anthropic console.

## Database (SwiftData, on the phone)
Player, Pack, CoinTx, Reward, Spin. Favourites are a field on Player; settings are in UserDefaults.

## Test checklist
- Add 900 free coins, spend 100: balance 800. Spending more than the balance is disabled.
- "I got it" on a reward adds its coins once.
- Odds: 150 players, 3 Epic, 1 spin = 2.00%.
- Add a pack ending in 2 hours, allow notifications: one alert arrives 1 hour before the end.
- Close and reopen the app: data is still there.

## Not built yet
Card images, automatic live data, admin panel, shared community strategies, push notifications,
new-release / free-coin / favourite alerts and their on/off switches, language settings,
club and country filters (search covers them), editing saved items, per-pack player lists.
Sample players and pack are fictional; swipe to delete them.
