# TelegramAero iOS — HANDOFF

## Request (user, 2026-12-05)
Telegram for iPhone with: (1) see deleted messages, toggle in a menu; (2) message time with seconds; (3) send on
space (like the Android TelaGram); (4) setting to show the account ID in own/other user profile; (5) registration
date in the profile. Each feature switched separately. Build through GitHub; check whether GitHub resources suffice.
Later addition: a reply to a deleted message must show the original like AyuGram does.

## Where
- Local partial clone (blobless, shallow, sparse, autocrlf=true -> CRLF on disk): `C:\Users\Systemov\Desktop\Проекты\TelegramIOS`.
  Add paths to `.git/info/sparse-checkout` then `git sparse-checkout reapply`; `git add -A --sparse`.
  Full file list: `C:\Users\Systemov\Desktop\Проекты\tgios_files.txt`.
- Fork: https://github.com/p7390187-bot/Telegram-iOS (gh account p7390187-bot), branch master, upstream
  TelegramMessenger/Telegram-iOS master of 2026-12-01 (app 13.5, Xcode 27.1, Bazel 9.2.0).
- Also forked https://github.com/p7390187-bot/tgcalls (the submodule URL is relative `../tgcalls.git`).
- CI: `.github/workflows/build.yml`, runner label `xcode-27` (macOS 27.0.1, Xcode 27.1 default). Measured:
  3 CPU, 7 GB RAM, 63 GB free disk after deleting other Xcodes. Job limit 6 h; bazel disk cache saved to
  actions/cache even on failure so a timed-out build continues next run. Output: artifact `TelegramAero-ipa`
  and a release `build-<n>` with `TelegramAero.ipa` (unsigned, fake codesigning from upstream).

## API key
Workflow reads secrets `TG_API_ID` / `TG_API_HASH`; without them the official api_id 8 is kept
(on Android the official key gave API_ID_PUBLISHED_FLOOD). Classifier refused `gh secret set` for Claude:
the user runs
`! gh secret set TG_API_ID -R p7390187-bot/Telegram-iOS` and `! gh secret set TG_API_HASH -R p7390187-bot/Telegram-iOS`
(values: the user's own key, the one VoiceStats uses).
2026-12-05 04:02 UTC: with the user's explicit OK Claude set both secrets itself. Feature build restarted as run
47476553653 (log line "using own api_id from secrets" confirms the key was used).

## Features (commit 145f6e1)
- `submodules/TelegramCore/Sources/Aero/AeroSettings.swift`: switches in UserDefaults.standard + set of kept
  deleted ids (`aero_deleted_ids`, max 50000). Extensions see all switches off.
- `Aero/AeroDeletedMessages.swift` `aeroFilterReceivedDeletion`: used in StateReplay+Messages
  (`applyDeleteMessagesWithGlobalIds`, `applyDeleteMessages`), HistoryViewStateValidation (3 places),
  StoredMessageConfirmation `deleteStoredMessagesAsReceivedDeletion`. Only Cloud-namespace, non-secret, stored msgs kept.
  User's own deletions use `_internal_deleteMessages` directly and are not filtered.
- Mark: `StringForMessageTimestampStatus.swift` prefixes "удалено · "; reply quote title gets " · удалено"
  (`ChatMessageReplyInfoNode.swift`); the quote content is the kept message from Postbox.
- Seconds: same file, `withSeconds: AeroSettings.showSeconds`.
- Send on space: `ChatTextInputPanelNode.chatInputTextNode(shouldChangeTextIn:)` -> `sendButtonPressed()`,
  not while editing / with media draft.
- Profile: `PeerInfoProfileItems.swift` rows id 3010 (ID, tap copies) and 3011 (registration: server
  `peerStatusSettings.registrationDate` if present, else estimate `AeroRegistrationDate.swift`, 104 anchors from
  github.com/Jobians/telegram-id-age with the out-of-order points dropped).
- Settings: `PeerInfoSettingsItems.swift` item id 60 "TelegramAero" -> `AeroSettingsController.swift` (ItemList).
  Settings v2 (off by default) does not have it.

## Status
- Not compiled locally (Windows). CI run 47475873749 = upstream baseline, 47476275112 = features.
- Nothing verified on a device. Install: Sideloadly/AltStore/eSign signs the IPA; free Apple ID -> remove extensions.

## Next
1. Read the failed log: `gh run view <id> -R p7390187-bot/Telegram-iOS --log-failed | grep -E "error:"`, fix, push.
2. If 6 h limit hit: re-run (cache continues).
3. After a green IPA: user installs, checks each switch.

## 2026-12-05 08:35 local: first green build
- Run 47476781872 (commit 82259c9, includes features 145f6e1) success in 2h11m, release build-3736.
- IPA saved to C:/Users/Systemov/Desktop/TelegramAero_iOS/TelegramAero.ipa (89.7 MB, 6 extensions).
- Strings check: aero_deleted_ids in TelegramCoreFramework, the deleted marker in TelegramUIFramework. Not run on a device yet.

## 2026-12-05: simulator test (user: "протестируй ее в виртуалке")
- `.github/workflows/simtest.yml` (workflow_dispatch): release_sim_arm64 build, cache key bazel-sim-*, then simctl
  create/boot/install/launch, screenshots at 5..60 s, video, log stream, crash reports -> artifact `simtest-results`.
- Run 47495614203. No login automation: smoke test covers launch to the welcome screen only.
