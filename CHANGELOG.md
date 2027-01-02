## Changelog

All notable changes to the Wallez UI Module are documented in this file.

## [v0.5.2] - 2027-01-02

### NFT Detail Alignment, Concise Errors, Unified Activity Status & Hidden-Account Filtering
- **NFT Detail Alignment & Copyable Definition ID (`qml/modals/NftDetailModal.qml`, `qml/state/NftStore.qml`):**
  - Added `Edition #<N> of <copies>` + game name subtitle, on-chain `MintStateV3.description` fallback (`displayDescription`) when JSON metadata is absent, hidden duplicate `Asset Name` when matching `collection_name`, unified trait chips (`detailTraits`), preserved `parsed_metadata` inside `getResolvedMedia`, and click-to-copy underlined `Collection Definition:` with `2s` `Copied!` feedback.
- **Unified `"NFT"` Activity Status & Incoming Receive Tracking (`qml/Main.qml`, `qml/state/NftStore.qml`, `qml/views/ActivityLedgerView.qml`, `qml/modals/TxDetailModal.qml`):**
  - Standardized `Claim`, `Transfer`, and `Receive` (including intra-wallet recipients and claimed pending private credits) under general status `"NFT"`, removed redundant `"NFT "` prefixes from titles, and added one-time migration of legacy `"NFT Claim"` / `"NFT Transfer ("` entries.
- **Concise Global Errors & Modal Auto-Scroll (`qml/state/WalletBridge.qml`, `qml/controls/ToastBanner.qml`, `qml/views/TransferView.qml`, `qml/modals/{NftDetailModal,NftProofModal,NftSetupModal,RevealSeedModal}.qml`):**
  - Centralized `WalletBridge.formatConciseError(reason)` across `ToastBanner`, `TransferView`, `NftStore.formatError`, and `RevealSeedModal`, and added animated auto-scroll (`requestScrollToMessages()`) on status/error updates in `NftDetailModal` and `NftProofModal`.
- **Deleted-Account NFT Filtering & Modal Cleanup (`qml/state/NftStore.qml`, `qml/modals/NftSetupModal.qml`, `README.md`):**
  - Filtered `accountStore.deletedAccounts` out of `NftStore` (`collections`, `nfts`, `pendingCredits`) reactively on `onDeletedAccountsChanged`, removed the duplicate `checkActiveHoldingSlot()` call when opening `NftSetupModal` on the `claim` tab, and synced `README.md`.
- **Version Bump & Core Pin (`metadata.json`, `flake.lock`):**
  - Pinned `flake.lock` to `e_wallet_core` `v0.5.2` (`73c8177`) and bumped module version from `0.5.1` to `0.5.2`.

## [v0.5.1] - 2027-01-02

### Frameless Redesign, NFT Self-Claim, 3D Flip Viewer, Horizontal Slider & Storage Event Fixes
- **Frameless Dashboard Redesign & Basecamp Canvas Alignment (`qml/views/`, `qml/modals/`, `qml/controls/ToastBanner.qml` — PR #30, #31):**
  - Redesigned the dashboard around the neutral Basecamp `#171717` canvas with external section titles, subtle outlined cards, animated sapphire Balance hero, solid vivid yellow/orange action cards, flat 2D dot-matrix `LogosGlobe.qml`, `ReceiveModal.qml`, `TokenHoldingsModal.qml`, `DashboardWorkspace.qml`, and `ToastBanner.qml` zero-shift feedback.
  - Aligned `ModalOverlay.qml`, `OnboardingView.qml`, and `LockScreenView.qml` to `#171717` with `1px` `theme.borderSubtle` outlines and two-level dividers.
- **NFT Self-Claim, Interactive 3D Flip & RGBA8 Canvas Rendering (`qml/modals/{NftSetupModal,NftDetailModal}.qml`, `qml/controls/{RasterCanvasImage,LoadingSpinner}.qml` — PR #32, #33):**
  - Added the 3-tab `NftSetupModal.qml` (`Claim` / `Initialize` / `Program`) for **LNS Jef NFT SDK** mint collections (v1–v5) with smart holding slot defaults, interactive 3D Y-axis flip viewer for 2-sided NFTs, sandbox-safe RGBA8 `Canvas` rendering (`RasterCanvasImage.qml`), `LoadingSpinner.qml`, modal scroll lock, uniform `34px` boxed buttons, `4s` auto-dismiss status/error timers, and `NFT Claim` ledger activity tracking.
  - Adopted per-copy NFT picture lookup (`copyMediaByKey`) keeping **Private/Shielded** accounts detail-only.
- **Horizontal Holdings Slider & First-Open Repaint (`qml/views/NftGalleryView.qml`, `qml/modals/NftDetailModal.qml` — PR #34):**
  - Switched `Holdings` to a unified horizontal `Flickable` slider with `‹` / `›` header controls, wheel/`Shift+wheel` support, centered `Active Account` layout, full-height aspect-matched cards, and first-open `Canvas` repaint on a flush full-width modal stage.
- **Logos Storage Event IPC & Back-Face 3D Flip Fixes (`qml/state/{LogosStorageBridge,NftStore}.qml`, `qml/modals/NftDetailModal.qml` — PR #35):**
  - Migrated `LogosStorageBridge.qml` to Basecamp's `logos.onModuleEvent` + `onModuleEventReceived` API with subscription arming checks, local `manifests()` fast-path, `45s` waiter timeout sweep, and dead helper removal.
  - Retried incomplete media resolutions on refresh, extended the claim confirmation watcher (`48 × 2.5s`), pre-initialized the back-face `Canvas` layer for instant 3D flip rendering, and switched the `Flip` button to a flat underlined style.
- **Per-Copy Cover-Flash Gate (`qml/state/NftStore.qml`, `qml/modals/NftDetailModal.qml` — PR #36, #37):**
  - Added `awaitsPerCopyPicture(item)` (driven by SDK `NftItemView.has_per_copy_picture`) and reactive `_copyInfoSettled` so public per-copy artwork collections never flash the collection cover grid, keeping the unified `Metadata Ready` placeholder across all NFTs.
- **Version Bump & Core Pin (`metadata.json`, `flake.lock`):**
  - Pinned `flake.lock` to `e_wallet_core` `v0.5.1` (`1236908`) and bumped module version from `0.5.0` to `0.5.1`.

## [v0.5.0] - 2026-12-25

### Native NFT Workspace, Media Privacy Controls, Unbundled Proof-Only Approvals & Updated Icon
- **Dedicated NFT Workspace & Dashboard Navigation (`qml/views/`, `qml/modals/`, `qml/state/NftStore.qml` — PR #23, PR #25):**
  - Added `NftStore` controller for Public/Private NFT holdings, collections, and pending private credits, plus NFT gallery views, detail/setup modals, and Row-1 Bento dashboard switcher (`DashboardNavCard.qml`) with decoupled modal host and responsive layout fixes.
- **Logos Storage Media Privacy Controls (`qml/state/LogosStorageBridge.qml`, `qml/modals/SettingsModal.qml` — PR #24, PR #28):**
  - Added `LogosStorageBridge` and **NFT Media & Privacy** settings section with section dividers and gallery artwork fallbacks preventing unsolicited centralized fetches for Private accounts.
- **Private Membership Proof Modal & Unbundled Consent UX (`qml/modals/ApprovalModal.qml`, `qml/state/ApprovalManager.qml`, `qml/modals/SettingsModal.qml` — PR #26, PR #27, PR #29):**
  - Added private ownership proof generator and off-chain verifier modal inside the NFT workspace.
  - Separated consent prompts for **Private Ownership Proof Request** (`ProofOnly`), **NFT Transfer Approval** (`Single-Asset` vs `Collection-Wide`), and **On-Chain Token-Gate Proof** (`nft_gate_action`), with LEZ Program Registry verification status taxonomy and optional `program_registry` lookups.
  - Added **Connected dApps & Permissions** panel in `SettingsModal.qml` with human-readable capability labels and individual `Revoke` controls.
- **UI Polish, Icon Refresh & Version Bump (`qml/assets/wallezLogo.png`, `metadata.json` — PR #28, PR #29):**
  - Shortened dashboard card titles, switched `ViewportScrollBar` to white auto-hide overlay, replaced module icon with 256×256 RGBA `wallezLogo.png`, and bumped module version in `metadata.json` to `0.5.0`.

## [v0.4.4] - 2026-12-10

### Cold-Start Restore/Unlock Fallback & Password Validation Fixes
- **Engine Cold-Start Recovery (`qml/state/WalletBridge.qml`):**
  - Consolidated and scoped the cold-start `initEngine` fallback for `unlockWallet`, `restoreWallet`, and `createWallet` so it triggers only when the backend returns `"Wallet engine is not initialized"`, always initializes in locked mode (`initEngine(dataDir, "")`) instead of attempting to decrypt an existing keystore with a new or wrong passphrase, surfaces actual `initEngine` errors instead of swallowing them, and resets `activeSessionId` upon `restoreWallet`.
- **Modal & Lock Screen Validation (`qml/modals/RestoreWalletModal.qml`, `qml/modals/SettingsModal.qml`, `qml/views/LockScreenView.qml`):**
  - Added an `isRestoring` submission guard and danger-colored error text in `RestoreWalletModal.qml`.
  - Rejected unchanged passwords (`newPass === curPass`), narrowed `"method not found"` detection, and formatted `InvalidPassword` errors cleanly in `SettingsModal.qml` and `LockScreenView.qml`.
- **Module Version Bump (`metadata.json`):**
  - Bumped module version in `metadata.json` to `0.4.4`.

## [v0.4.3] - 2026-12-09

### Encrypted Recovery Phrase Reveal & Backup Status UX
- **Recovery Phrase Reveal Modal & Shared Grid (`qml/controls/SeedPhraseGrid.qml`, `qml/modals/RevealSeedModal.qml`, `qml/views/OnboardingView.qml`):**
  - Extracted reusable `SeedPhraseGrid.qml` control shared by `OnboardingView.qml` and `RevealSeedModal.qml`, and cleared transient passwords/words from QML state upon completing onboarding (`finishOnboarding()`).
  - Added `RevealSeedModal.qml` with a master-passphrase verification gate (`exportMnemonic`), encrypted phrase grid presentation, `"Done"` primary action (persisting `setSeedBackedUp(true)` if previously unconfirmed), and automatic memory/input clearing when closed or locked.
- **Backup Status Banner & Settings Integration (`qml/views/SeedBackupBanner.qml`, `qml/state/WalletBridge.qml`, `qml/modals/SettingsModal.qml`, `qml/Main.qml`):**
  - Extended `WalletBridge.qml` with `hasSeedVault`, `seedBackedUp`, `needsSeedBackupNotice`, and `refreshSdkInfo()` sync across startup, unlock, create, restore, and `setSeedBackedUp`.
  - Added `SeedBackupBanner.qml` on the dashboard (shown when `needsSeedBackupNotice` is active) and a **Recovery Phrase** status row (`Backed up` / `Not backed up yet` / `Legacy`) with inline clickable `Show Seed` / `Back Up` action text inside `SettingsModal.qml`.
  - Aligned the **Vault Password** `Change` button vertically centered in `SettingsModal.qml` and fixed word-count error copy in `RestoreWalletModal.qml`.
- **Module Version Bump (`metadata.json`):**
  - Bumped module version in `metadata.json` to `0.4.3`.

## [v0.4.2] - 2026-12-07

### Multi-Actor Public Transaction Approval Label
- **Approval Modal (`qml/modals/ApprovalModal.qml`):**
  - Added `"Propose • Multi-Actor Pub Tx"` scope badge formatting for `request_kind: "pub_tx"` requests submitted via `proposePubTx`.

## [v0.4.1] - 2026-12-06

### Deterministic L1 ➝ LEZ Bridge Settlement Reconciliation
- **Submission Metadata Persistence (`qml/state/FundingBridgeController.qml`, `qml/views/FundingBridgeView.qml`, `qml/views/ActivityLedgerView.qml`):**
  - Extended `FundingBridgeController.depositSuccess` and `ActivityLedgerView.addActivity` to persist canonical `depositOpId` and `receiptAccountId` immediately when `channelDeposit` submits.
- **Deterministic Bridge Polling & Status Badges (`qml/views/ActivityLedgerView.qml`, `qml/modals/TxDetailModal.qml`):**
  - Routed unsettled `isL1BridgeTx` entries in `reconcilePendingTransactions` to `getBridgeDepositStatus(txHash, depositOpId)` with monotonic `setBridgeDepositStatus` updates (`L1 Submitted` ➝ `L1 Included (Awaiting Finality)` ➝ `L1 Finalized`).
  - Rendered `L1 SUBMITTED`, `L1 INCLUDED`, and `CHANNEL BRIDGE` (`L1 Finalized`) status badges in `ActivityLedgerView.qml`, formatted `"L1 Included (Awaiting Finality)"` without a `Block #` prefix in `TxDetailModal.qml`, and removed the unused `"L1 Finalized (LEZ Credited)"` dead branch.

## [v0.4.0] - 2026-12-04

### Async Bridge, Instant Lock Hydration, Event-Driven Bridge Sync & Foreign Recipients
- **Non-Blocking IPC & Clean Unload (`qml/state/WalletBridge.qml`):**
  - Migrated `WalletBridge.invoke()` calls to `logos.callModuleAsync` with `_destroyed` guards and `Component.onDestruction` cleanup, eliminating the Basecamp `SIGABRT` crash on Wallez exit caused by nested synchronous `QEventLoop` calls during widget teardown.
  - Added `QtCore.Settings` (`bridgeCache.hadWallet`, category `"LogosEWalletBridgeState"`) for instant frame-0 Lock Screen hydration with zero blank screen or onboarding flicker on startup.
- **Event-Driven PoW/Bridge Sync & Cleanup (`qml/state/FundingBridgeController.qml`, `qml/views/FundingBridgeView.qml`, `qml/state/ApprovalManager.qml`):**
  - Converted `FundingBridgeController.qml` from continuous 3s idle polling to event-driven updates + active-mining-only 10s `miningSyncTimer`, added auto-dismissing status messages rendered in `FundingBridgeView.qml`, and removed redundant timers and dead properties.
- **Bridge Settlement & Reconciliation Cleanup (`qml/views/ActivityLedgerView.qml`, `qml/views/TransferView.qml`, `qml/modals/TxDetailModal.qml`, `qml/state/AccountStore.qml`, `qml/Main.qml`):**
  - Removed all `STALLED >10M` badge/timer logic and removed the `onBalanceChanged` / `markAccountPendingTransactionsConfirmed` / `markConfirmed()` balance-diff heuristic (`Main.qml`, `AccountStore.qml`, `ActivityLedgerView.qml`, `TxDetailModal.qml`) to eliminate false-positive bridge/transfer confirmation collisions.
  - Upgraded LEZ transaction reconciliation (`ActivityLedgerView.qml`, `TransferView.qml`, `TxDetailModal.qml`) to consume receipt-backed `getTransactionStatus` (`confirmed`, `failed` ➝ `Reverted`, `dropped`, and actual `fee_paid`), deduplicate pending polling by `txHash`, reconcile intra-wallet sender and recipient rows via shared `txHash`, and render `L1 Submitted` cleanly without a `Block #` prefix while excluding `isL1BridgeTx` from LEZ mempool RPCs.
- **Testnet v0.4 Testimonial Contract Sync (`qml/state/TestimonialController.qml`, `qml/views/TestimonialsView.qml`, `qml/modals/TxDetailModal.qml`):**
  - Updated the active `testimonial-program` Header Account ID to `Public/4VCQdNTLDSuex6EyVW7zGDo6EKN6C2FdA9wbYVWLWXak`.
- **L1 Node & Miner Info Modal & Scrollbar Styling (`qml/views/FundingBridgeView.qml`, `qml/views/InfoSections.qml`, `qml/views/infoContent.js`, `qml/modals/InfoModal.qml`, `qml/modals/SettingsModal.qml`, `qml/controls/ModalOverlay.qml`, `qml/Main.qml`):**
  - Added a transparent `!` icon button (white outline on hover) in the `L1 NODE & MINER STATUS` panel opening a modular `InfoModal` (`WHAT IS IT`, `HOW IT WORKS`, `STATES`) with a `Flickable` white scrollbar, and aligned `SettingsModal.qml`'s scrollbar thumb to white (`theme.textPrimary`).
- **External `PublicForeign` & `PrivateForeign` UX & Concise Transfer Notifications (`qml/state/TransferController.qml`, `qml/views/TransferView.qml`, `qml/modals/SettingsModal.qml`):**
  - Preserved raw initial public keys (`PublicForeign`) and `npk:vpk` private receive keys (`PrivateForeign`) across resolution and `proposeNativeTransfer`, added equal-width `Copy Address` and `Copy Pub Key` / `Copy Priv Keys` buttons (120px) in `SettingsModal.qml`, and shortened transfer status/error messages in `TransferView.qml` and `TransferController.qml`.

## [v0.3.1] - 2026-12-02

### LGX Package Integrity Fix
- **Module Icon Packaging (`metadata.json`, `qml/assets/wallez.png`, `.github/workflows/ci-linux.yml`):** Relocated the packaged module icon from top-level `assets/wallez.png` to `qml/assets/wallez.png` (and removed the redundant top-level `assets/` directory) so the platform variant does not emit a top-level `assets/` directory that collides with the reserved LGX root `assets/` directory (`assets/icon.png`, `assets/lidl/`) during Basecamp `package_manager` post-extraction manifest hash verification.
- **Module Version:** Bumped `metadata.json` to `0.3.1`.

## [v0.3.0] - 2026-11-28

### LEZ Testnet 0.4 & Core Module v0.3.0 Alignment
- **Network Branding (`qml/views/OnboardingView.qml`, `qml/modals/TxDetailModal.qml`):** Updated Testnet labels to `LOGOS LEZ TESTNET 0.4` and `Logos LEZ Testnet 0.4`.
- **Dual-Market Gas & Shielding Fee Calibration (`qml/state/GasCalculator.qml`, `qml/state/TransferController.qml`, views):**
  - Updated `limitStandard` fallback to `10,000,000` (`wallet::DEFAULT_GAS_LIMIT`) and calibrated `pub_to_priv` / private `storBytes` & `gasShield` constants against LEZ `v0.4.0` (`PRIVATE_VERIFY_GAS = 409,764`, `PROOF_BYTES = 223,047`).
  - Updated `setMaxAmount()` and `validate()` to reserve `GasCalculator` dual-market fees instead of subtracting raw `gasLimitValue` or checking pre-v0.4.0 `5,070,616` recipient bounds.
- **Module Packaging & Version Bump (`flake.lock`, `metadata.json`, `README.md`):** Updated `e_wallet_core` flake input to `v0.3.0`, synchronized `README.md`, and bumped `metadata.json` to `0.3.0`.

## [v0.2.6] - 2026-11-26

### Onboarding & Ledger Refinements (PR #16)
- **Split-Card Onboarding & Ledger Stall Detection (`b00ea70`):** Refined split-card onboarding layout, unified corner radii across controls, and added ledger stall detection.

## [v0.2.5] - 2026-11-18

### BIP-39 Restore & Theme Fixes (PR #15)
- **Restore Lengths & LGO Unit Labels (`7ff941c`, `71e0e5b`):** Supported 12/15/18/21/24-word BIP-39 restore lengths, standardized LGO unit labels, aligned theme tokens, and formatted `OnboardingView.qml` with `qmlformat`.

## [v0.2.4] - 2026-11-16

### Approval Modal & Timeout Sync (PR #13)
- **Redesigned Approval Flow (`db591d5`, `e92b063`):** Redesigned `ApprovalModal.qml`, fixed `UNVERIFIED` parsing, synchronized cancel/timeout states, and bumped `metadata.json` to `0.2.4`.

## [v0.2.3] - 2026-11-16

### Universal dApp Approvals & Ledger Hardening (PR #12)
- **dApp Approvals & Activity Tracking (`ba8f0ad`, `4851606`):** Added universal dApp approval prompts, unified activity tracking, ledger hardening, and bumped `metadata.json` to `0.2.3`.

## [v0.2.2] - 2026-11-11

### UI & Layout Hardening
- **Add Token Holding Modal Layout Fix (`qml/modals/AddTokenModal.qml`):**
  - Resolved layout collision where action buttons ("Cancel" and "Add Token Holding") overlapped and clipped the bottom rounded border of the "HOLDING ACCOUNT & PRIVACY CONFIGURATION" card.
  - Relocated modal action buttons to the modal footer level with an elastic layout spacer (`Item { Layout.fillHeight: true }`).
  - Corrected vertical margin calculations (`implicitHeight: + 24`) for both specification cards.
  - Adjusted modal `dialogHeight` from `485` to `525` to provide comfortable visual padding without clipping.
- **Dynamic Block Height Status Display (`qml/modals/TxDetailModal.qml`, `qml/views/ActivityLedgerView.qml`):**
  - Updated confirmed transactions to display authentic block height format (`Block #<height>`), replacing static text labels.
- **Deposit Bridging & Button Styling (`qml/views/FundingBridgeView.qml`, `qml/state/FundingBridgeController.qml`):**
  - Restored "Bridging..." action button text color to crisp white.
  - Removed obsolete "in mempool" button state.
  - Synchronized "Bridging..." button state with active mining deposit activity until confirmed by the sequencer, upon which "Start Mining" becomes re-enabled.
- **Pure & Idiomatic Reconciliation Logic:**
  - Removed arbitrary client-side drop assumption timers, establishing live sequencer JSON-RPC queries via `e-wallet-core` as the single source of truth for transaction confirmation.
- **Module Version:**
  - Bumped module version in `metadata.json` to `0.2.2`.

## [v0.2.1] - 2026-11-10

### Features & Telemetry
- **Protocol-Adaptive Sequencer Reconciliation Engine:**
  - Event-driven reconciliation timer querying `getTransactionStatus` directly via `e-wallet-core` adhering to Basecamp's zero-network sandbox.
- **Deterministic zkVM Gas Telemetry & Reserve Normalization:**
  - Evaluates and normalizes gas execution cycles in `TxDetailModal.qml` and `ActivityLedgerView.qml` via `GasCalculator.qml` (275,456 baseline reserve).
- **Status Taxonomy Hardening:**
  - Dark yellow branding (`#D4A017`) for in-flight channel deposits, amber/muted gray for pending sequencer states.

## [v0.2.0] - 2026-11-09

### Initial Stable Release
- Neo-skeuomorphic single-screen Bento grid UI.
- 4-way asset transfer routing (Public/Shielded).
- Multi-account portfolio with persistent active selection.
- Native EmPoWer mining station and L1 → LEZ bridge view.
- On-chain testimonials mini-app.
- Hardware keystore settings and informed consent approvals.

