<p align="center">
  <img src="qml/assets/wallezLogo.png" alt="Wallez Logo" width="160" />
</p>

<p align="center">
  <span style="font-size: 32px; font-weight: 700; letter-spacing: -0.5px;">Wallez</span>
  <br />
  <span style="font-size: 15px; color: #888888;">Sovereign Desktop Wallet for Logos Basecamp &amp; LEZ</span>
</p>

<p align="center">
  <a href="LICENSE-APACHE"><img src="https://img.shields.io/badge/License-Apache%202.0-blue.svg" alt="License Apache" /></a>
  <a href="LICENSE-MIT"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License MIT" /></a>
  <img src="https://img.shields.io/badge/Platform-Logos%20Basecamp-orange.svg" alt="Logos Basecamp" />
  <img src="https://img.shields.io/badge/Network-LEZ%20Testnet%200.4-emerald.svg" alt="LEZ Testnet 0.4" />
  <img src="https://img.shields.io/badge/Design-Neo--Skeuomorphism-black.svg" alt="Neo-Skeuomorphism" />
</p>

## Overview

**Wallez** is the official user-facing desktop application module for the Logos Execution Zone (LEZ), designed and packaged natively for **Logos Basecamp**.

It presents a tactile, secure, and intuitive graphical interface that integrates seamlessly with the underlying [Core Module](https://github.com/evice-labs/e-wallet-core) (C++20 Universal Core Module) and the [SDK](https://github.com/evice-labs/e-wallet-sdk) (pure Rust cryptographic engine). For private NFT token-gating integration with Basecamp dApps (`WallezKit v4.0.0`), see the [Developer Integration Guide](https://github.com/evice-labs/e-wallet-sdk/blob/main/docs/nft/developer-integration-guide.md).

### Core Design Philosophy: Basecamp Neutral Dark, Outlined Sections & Vivid Accents
- **Unified External-Title & Outlined Card Hierarchy.** Neutral Basecamp canvas (`#171717`), charcoal gray input fields (`#262626`) with focus-only blue rings, external `20px` section titles across every dashboard block, an animated rounded (`12px`) sapphire Balance hero (`BalanceView.qml` with a fixed-height 3-row frameless Token Program preview and `TokenHoldingsModal.qml`), vivid solid yellow (`#FFD60A`) and orange (`#FF6B00`) action cards for Mining & Bridge and NFT metrics, and subtle `theme.borderSubtle` outlined wrappers for `Transfer`, `Testimonials`, `Transactions`, and NFT `Holdings`.
- **Pinned Top Dropdown Header & Responsive Grid Layout.** A frameless top header (`DashboardHeader.qml`) pairs a large left-aligned `Wallet` / `NFTs` dropdown switcher (using white `Dropdown.png` and pending NFT badges) with a minimalist right-aligned account trigger (`activeAccountName` + `Public` / `Shielded` / `Locked` status dot opening `ProfileModal.qml`). Above `880px` inner width, `Wallet` renders a balanced 2-column grid (Row 1: animated `BalanceView` | outlined `TransferView` with flat 2D `LogosGlobe.qml`, aligned at identical `216px` card height; Row 2: `FundingBridgeView` + outlined `TestimonialsView` | outlined `ActivityLedgerView` with bottom-aligned `Broadcast` and pagination); below `< 880px`, all sections stack vertically inside a scrollable `Flickable` (`ViewportScrollBar.qml`) with an auto-hide white overlay scrollbar and zero clipping.
- **Basecamp-Aligned Frameless Modals & Two-Level Dividers.** `ModalOverlay.qml` matches the `#171717` (`theme.bgCanvas`) dashboard canvas with a `1px` `theme.borderSubtle` outline (`radius: 12`), symmetric `24px` outer padding, a flat `✕` close control, and full-width header, section, and footer dividers. Modal sections sit directly on `#171717` without nested card wraps, use `12px` left/right section insets (so internal component dividers stay scoped to component width), pair `#262626` `useSurfaceFill` inputs and `SegmentedBar` controls for contrast, and use flat non-tab buttons.
- **Zero-Shift Feedback (`ToastBanner.qml` & Inline LNS Slot).** Action feedback across `Transfer`, `Mining & Bridge`, and `NFTs` routes through `bridge.toastRequested` into a global floating `ToastBanner.qml` (bottom-right, auto-dismiss `4s`, status dot, click-to-dismiss) instead of shifting dashboard cards; `error`/`warning` messages are shortened via `WalletBridge.formatConciseError` (stripping Rust wrappers and verbose sequencer prefixes and shortening Base58 IDs to `6...4`). Real-time LNS/address validation in `TransferView.qml` shares the fixed-height `Route:` row.
- **Minimalist Multi-Account Profile Switcher with State Persistence.** Clickable account header in `DashboardHeader.qml` (username dims to soft gray on hover) opening the multi-account drawer (`ProfileModal.qml`) so 2+ and 3+ account keystores remain cleanly accessible across both `Wallet` and `NFTs` views. The active account is persistently tracked across session locks and unlocks via `lastActiveAccountId`, ensuring the user's selected account is always preserved upon reentry.
- **Vault Security & Automated Idle Auto-Lock.** Keystore encryption protected by memory-hard key derivation (Argon2id) and authenticated cipher suites (AES-256-GCM). Window-level user inactivity detection automatically engages an idle timer that purges volatile secrets and locks the wallet.
- **Zero-Redundancy Automated Validation Architecture.** Systems and state controllers automatically resolve active identity credentials, privacy routes, cryptographic nonces, and balances, eliminating redundant user inputs and error-prone manual validations.

## Implemented Workspaces & Feature Domains

### 1. Hardware Keystore & Vault Lifecycle
- **BIP-39 Mnemonic Management & Encrypted Reveal.** Create fresh 24-word BIP-39 recovery phrases (`OnboardingView.qml`), restore existing vaults with interactive 12/15/18/21/24-word seed verification (`RestoreWalletModal.qml`), inspect saved recovery phrases anytime via master-password verification (`RevealSeedModal.qml` backed by encrypted `seed_vault.json`), and surface unbacked-up vault reminders (`SeedBackupBanner.qml` when `has_seed_vault && !seed_backed_up`) while handling legacy keystores cleanly.
- **Argon2id Vault Protection.** Authenticated encryption using AES-256-GCM. Features instant tactile lock and unlock flows (`LockScreenView.qml`).
- **Session Auto-Lock.** Automatic idle timeout clearing volatile cryptographic credentials and revoking active dApp sessions from memory upon inactivity.

### 2. Multi-Account Portfolio (Public Unshielded vs Private Shielded)
- **Account Switcher & Active Persistence.** Seamlessly toggle between transparent public accounts (`Public/...`) and shielded zero-knowledge accounts (`Private/...`) from the top header profile trigger (`DashboardHeader.qml`, `ProfileModal.qml`, `BalanceView.qml`) and share addresses or receive keys via `ReceiveModal.qml`. Active account selections are persisted across wallet lock/unlock cycles in `AccountStore.qml`.
- **Unified Canonical Telemetry & Address Copy.** Clear visual presentation tailored to each account type. Displays the account's authentic balance, cryptographic privacy model (`PUBLIC ACCOUNT` vs `SHIELDED ZERO-KNOWLEDGE ACCOUNT`), and canonical address (`Public/<id>` or `Private/<id>`) with a 1-click clipboard copy affordance.
- **Streamlined Account Creation with Privacy Context.** Create new accounts (`CreateAccountModal.qml`) with clear `Public Unshielded` vs `Private Shielded` selectors and dynamic context cards explaining transparent on-chain addresses vs zero-knowledge commitments and nullifiers.
- **Asset Balances & Token Program Holdings.** Real-time balance queries across Native LEZ (`LEZ Native` / `Native LEZ` UI selectors), Shielded Zero-Knowledge pools, and Logos Token Program holdings. `AccountStore.qml` dynamically queries `listTokenHoldings` and `listAllTokenHoldings` from the Core Module, mapping active tokens without hardcoded mock fallbacks. `BalanceView.qml` locks its card height (`216px`), shows up to 3 frameless hairline-separated token rows (with `symbol`, privacy tag, `name • holding_id`, and balance), and opens `TokenHoldingsModal.qml` via `View all (N) →` when more than 3 holdings exist.
- **Account Deletion & Safety Safeguards.** Safely hide non-primary accounts via the danger zone in `SettingsModal.qml`. Built-in safeguards enforce a minimum of 1 visible account, automatically re-route to an adjacent account, persist hidden IDs locally (`deletedAccountsJson`), and immediately redirect the user back to the dashboard. Because the SDK has no key-deletion API for HD-derived accounts, the keypair remains in `wallet_storage.json`, while `NftStore.qml` filters `deletedAccounts` out of `collections`, `nfts`, and `pendingCredits` so hidden accounts stay excluded from `All Accounts`.

### 3. 4-Way Asset Transfers & Instant LNS Domain Resolution
- **Outlined Transfer Card, Paired Actions & 2D Globe.** `TransferView.qml` keeps its `Transfer` heading external and wraps the form plus globe in a subtle `theme.borderSubtle` outline matching `BalanceView`'s `216px` card height (`radius: 12`), featuring underline asset tabs (`Native LEZ` | `Tokens`), inline `Route:` indicator (`Public ➝ Public`, `Public ➝ Shield`, `Shield ➝ Public`, `Shield ➝ Shield`), paired circular **Send** (blue paper-plane) and **Receive** (yellow down-arrow opening `ReceiveModal.qml`) buttons beside `Amount`, and a flat 2D dot-matrix `LogosGlobe.qml` that performs a diagonal blink wave (bottom-left to top-right) on submission.
- **Automated Privacy Route Detection.** `TransferController.qml` automatically inspects the sender's account privacy and recipient identifier (`Public/...`, `Private/...`, `.lez`, 66-char hex initial public key for `PublicForeign`, or `npk:vpk` private receive keys for `PrivateForeign`) to configure the route mode (`pub_to_pub`, `pub_to_priv`, `priv_to_pub`, `priv_to_priv`) with zero manual toggle overhead.
- **Shielding Fee Reserve Validation.** Built-in validation checks verify that the public sender covers both the transfer amount and the LEZ shielding proof fee reserve (`~5,163,400 raw units` at base fee `8`) during `Public ➝ Private` transfers.
- **Clean-Room LNS Resolver.** Resolves human-readable `.lez` names (e.g. `alice.lez`, `bob.lez`) asynchronously via debounced queries to the sequencer LNS registry, displaying real-time verification indicators.
- **Automatic Gas & Fee Estimation.** Dynamically queries gas limit seeds (`getGasLimit`, default: `10,000,000 units` aligned with `wallet::DEFAULT_GAS_LIMIT`) from the Core Module using estimated dual-market fees (`GasCalculator.qml`).

### 4. Canonical Funding Path: EmPoWer PoW Mining & L1 → LEZ Bridge
*Directly integrated with Logos Blockchain node architecture and canonical EmPoWer bridging via `e-wallet-core` & `lez-wallet-sdk`:*
- **EmPoWer Mining Station.** Native IPC integration through `e-wallet-core` (`getPowStatus`, `startPowMining`, `stopPowMining`, `channelDeposit`, `getBridgeDepositStatus`) backed by `lez-wallet-sdk` (`PUT /pow/mining/start`, `PUT /pow/auto-claim/start`, `PUT /pow/mining/stop`, `GET /pow/status`, `POST /pow/claim`, `/wallet/transactions/transfer-funds`, `POST /channel/deposit`, `/cryptarchia/transaction/:id`, and LEZ `getAccount` receipt PDA checks) using event-driven queries plus active-mining-only 10s sync and L1 UTXO fee-reserve protection, completely compliant with Logos Basecamp's `ui_qml` zero-network sandbox (`FundingBridgeView.qml`, `FundingBridgeController.qml`).
- **Solid Dual-Card Mining & Bridge Console.** Two vivid solid cards without gradients or borders (`#FFD60A` for `L1 NODE & MINER STATUS` with info button and `#FF6B00` for `L1 BRIDGEABLE BALANCE`), each paired with a bottom-left dark action button (`Start Mining` / `Stop Mining` and `Bridge Tokens`).
- **L1 → LEZ Channel Deposit Bridge.** One-click bridging terminal that deposits mined L1 notes into the user's active LEZ Public account via on-chain `ChannelDeposit` transactions while enforcing the Asymmetric Deposit Trap guardrail.
- **Zero-Redundancy Automation.** The recipient LEZ address is automatically locked to the user's active account (`accountStore.activeAccount`) and the deposit amount is automatically resolved from the spendable L1 balance minus the L1 UTXO fee reserve.
- **Asynchronous Settlement & Deterministic Status Taxonomy.** Bridged deposits persist `depositOpId` and `receiptAccountId` upon submission (`L1 SUBMITTED`) and reconcile monotonically through `L1 INCLUDED` (`L1 Included (Awaiting Finality)`) to `CHANNEL BRIDGE` (`L1 Finalized`) via `getBridgeDepositStatus` against the LEZ bridge deposit receipt PDA (`bridge_core::deposit_receipt_account_id`), remaining completely isolated from LEZ sequencer mempool polling (`getTransactionStatus`) and balance-diff heuristics.
- **Contextual Node & Miner Info Modal.** Compact `!` trigger in the `L1 NODE & MINER STATUS` header opens a scrollable `InfoModal.qml` (`InfoSections.qml` + `infoContent.js`) explaining that the Logos Blockchain node module must be started first, how Wallez's `Start Mining` stays synchronized with the Blockchain module's `Fund` button, and every rendered miner state.

### 5. On-Chain Testimonials Mini-App
- **On-Chain Testimonial Engine.** Built-in workspace enabling users to publish on-chain testimonials directly to the active testnet zkVM `testimonial-program` (`Public/4VCQdNTLDSuex6EyVW7zGDo6EKN6C2FdA9wbYVWLWXak`) (`TestimonialsView.qml`, `TestimonialController.qml`).
- **Auto-Bound Active Account Author.** The author identity is strictly and automatically derived from the active account currently open in the wallet (`accountStore.activeAccount`). The UI renders a clean read-only affordance: `Posting as: [alice.lez]`, with zero manual username or moniker input.
- **Standardized Physical Dimensions.** Submit button dimensions calibrated to match the tactile heights across adjacent card action rows.
- **Strict Client-Side UTF-8 Validation.** Multi-byte UTF-8 character calculator (`calculateUtf8Bytes`) enforcing the strict $\le 280$ byte contract limit with live byte telemetry.
- **Dynamic Idempotency Nonce.** Automatically generates UUIDv4 `submissionId` in the controller architecture for on-chain deduplication without cluttering the user interface.

### 6. Transactions (Activity Ledger)
- **Expanded 7-Item Activity Window.** Displays up to 7 rich transaction items per view with calibrated 40px row heights and pagination controls (`‹ Page 1 of N ›`) (`ActivityLedgerView.qml`).
- **Universal dApp Activity Tracking (`dApps` Filter & `DAPP` Badge).** Automatically records external dApp transactions approved via `ApprovalManager.qml` under the `dApps` category and `DAPP` status badge. Displays the originating dApp name as the activity title, records standard numeric transfer value (`0` for pure contract calls, or the transferred token amount for value-bearing calls), and surfaces `dApp Origin` and `Contract Action` telemetry inside `TxDetailModal.qml`.
- **Deterministic zkVM Gas Telemetry & Reserve Normalization.** Evaluates and normalizes gas execution cycles in `TxDetailModal.qml` and `ActivityLedgerView.qml` via `GasCalculator.qml` (`gasCalc.normalizeDisplay(...)`), accurately reflecting execution gas baselines (`275,640` raw units for external dApp zkVM contract invocations, `275,456` for on-chain Testimonials, `2,968` for standard public transfers, `12,400` for note shielding, and `409,764` for private ZK verifications).
- **Protocol-Adaptive Sequencer Reconciliation Engine.** Regular LEZ transactions (Transfers, Testimonials, and External dApp Contract Invocations) share a unified, on-demand reconciliation pipeline (`reconciliationTimer`) querying receipt-backed `getTransactionStatus` via `e-wallet-core` (deduplicated by `txHash` so intra-wallet sender and recipient entries sharing a `txHash` reconcile together), updating `PENDING` entries to `Block #<height>` when confirmed, `Reverted (Block #<height>)` when reported `"failed"`, or `DROP FROM MEMPOOL` when reported `"dropped"`, attaching actual on-chain `fee_paid` telemetry, and auto-stopping once settled. L1 → LEZ Channel Bridge entries reconcile separately through `getBridgeDepositStatus` (`depositOpId` + LEZ receipt PDA verification) using monotonic transitions (`L1 Submitted` ➝ `L1 Included (Awaiting Finality)` ➝ `L1 Finalized`), without balance-diff heuristics (`onBalanceChanged`) or LEZ mempool RPC polling.
- **Strict Status Taxonomy & Theme Palette.** Enforces consistent, non-redundant visual status cues: dark yellow (`theme.accentDarkYellow`, `#D4A017`) for `CHANNEL BRIDGE` in-flight deposits, shielded accent (`theme.statusShielded`) for `DAPP` and `PRIVATE` / `SHIELD` operations, amber for pending sequencer states, status-success green (`theme.statusSuccess`) for confirmed inbound transfers, and destructive red (`theme.statusDanger`) for reverted/failed operations.
- **Inline Refresh Action.** High-contrast tactile action button utilizing a white alpha-cutout refresh icon (`Refresh.png`) located directly alongside the filter tabs.
- **Segmented Filter Tabs.** Real-time chronological transaction history filterable by *All*, *Transfers*, *Shields*, *Testimonials*, and *dApps*.
- **Monospace Telemetry.** High-contrast transaction rows detailing direction, status tags, relative timestamps, transfer amounts, and page-by-page navigation.

### 7. Keystore & Comprehensive Vault Settings
- **Unified Account & Keystore Management.** Consolidated `SettingsModal.qml` serves as the centralized hub for account and keystore configuration, eliminating fragmented dialogs:
  - **Account Customization & Key Export:** Copy account address (`Copy Address`) or external receive material (`Copy Pub Key` initial public key / `Copy Priv Keys` `npk:vpk` pair) via equal-width clipboard controls, plus inline label renaming with instantaneous UI feedback and disk persistence (`labelsJson`).
  - **Danger Zone (Account Deletion):** Secure inline confirmation with automatic fallback account selection and dashboard redirection.
  - **Master Vault Password Change:** Re-encrypt the Argon2id keystore with new passphrase credentials directly from the settings interface.
  - **Event-Driven Connected dApp Session Management:** Automatically refreshes active external dApp sessions on modal visibility, wallet state changes, and application focus without background polling timers, displaying full untruncated `session_id`s, human-readable granted capability pills (`PROOF ONLY`, `NFT`, `ACCOUNT`, `IDENTITY`) with plain-language `label` and `disclosure` text, individual per-capability `Revoke` buttons (`revokeSessionGrant`), and 1-click full `Disconnect` (`revokeSession`).
  - **Storage Telemetry, Recovery Phrase Reveal, NFT Media Privacy & Keystore Actions:** Copy on-disk vault storage locations, check **Recovery Phrase** backup status (`Backed up` / `Not backed up yet` / `Legacy`), reveal encrypted phrases via password-gated `RevealSeedModal.qml`, restore vaults from seed phrase, configure **NFT Media & Privacy** controls (organized with `1px` section dividers matching **Account Configuration**: explicit IP/timing disclosure, `Centralized Media (Public Accounts)`, `Centralized Media (Private Accounts)` opt-in/block, Logos Storage REST endpoint, and payload size limits), and open ZK identity accountability.
  - **Synchronized Scrollbar Navigation:** Integrated static scroll track with a white (`theme.textPrimary`) thumb matching `InfoSections.qml`, providing effortless navigation across all settings categories.

### 8. Informed Consent dApp Approvals & Program Source Verification
- **Automatic Cross-Module Approval Discovery.** `ApprovalManager.qml` discovers pending external dApp requests via `listPendingApprovals` and cross-module approval envelopes, verifies active `pending_approval` state via `getRequestStatus`, and automatically opens `ApprovalModal.qml`.
- **Unbundled Proof-Only & Granular Scope Prompts.** Renders dedicated layouts per request type:
  - **Private Ownership Proof Request (`ProofOnly`):** Clearly displays the green `PROOF ONLY — NO ACCOUNT ACCESS GRANTED` banner, separate `Reveals` and `Hidden` disclosure lists, collection/context/epoch parameters, and an `Approve & Generate Proof` action.
  - **On-Chain Token-Gate Proof (`nft_gate_action`, `ProofOnly`):** Displays the green `ON-CHAIN GATE — ZERO ACCOUNT DISCLOSURE TO DAPP` banner, `Proof Only • On-Chain Gate` scope, collection/context/target gate program metadata with registry verification status, disclosure lists explaining that an internal public account pays network gas without revealing wallet accounts to the dApp, and an `Approve & Submit Proof` action.
  - **NFT Transfer Approval:** Distinguishes `SINGLE-ASSET NFT TRANSFER` vs `WARNING: COLLECTION-WIDE AUTHORITY REQUEST` alongside recipient/program metadata.
  - **Standard Token / Contract Proposals:** Displays requested permission scopes (`Propose • Contract Call`, `Propose • Native Transfer`, `Propose • Token Transfer`).
- **Plain-Language Effect Simulation & Optional Registry Lookup.** Invokes `simulatePromptEffect` combined with `GasCalculator.qml`, `WallezKit` envelope metadata, and an optional non-blocking Basecamp `program_registry` IPC query (`resolve_program`, `get_idl`) to present decoded simulation effects, registry program names/IDL tags, and estimated gas units before user authorization.
- **Program Registry Verification Taxonomy.** Evaluates verification output across `VERIFIED SOURCE`, `COMMUNITY ENTRY`, `STALE BUILD`, `UNVERIFIED SOURCE`, `NOT CHECKED`, and `REGISTRY UNAVAILABLE` along with `verification_source` provenance.
- **Dual Consent Affordance & Lifecycle Sync.** Equal-width action buttons (`Reject` vs `Authorize & Sign` / `Approve & Generate Proof`) with automatic modal dismissal on external dApp cancellation or approval timeout. Upon authorization, `ApprovalManager.qml` polls `getRequestStatus` cleanly for either `proof_ready` proof bundles or on-chain `tx_hash` confirmation before updating `ActivityLedgerView.qml` and refreshing balances.

### 9. Zero-Knowledge Identity Accountability (Domain 6)
- **Direct Cryptographic Wiring (Zero Mock Fallbacks).** Purged all hardcoded mock strings. All identity operations interact directly with the Rust SDK engine via C-ABI FFI and `e-wallet-core`.
- **Automatic Internal Session Grants.** `WalletBridge.qml` automatically requests `IdentityRead` and `IdentityPropose` grants during internal Basecamp session handshakes, enabling seamless ZK operations without manual friction.
- **Master Identity Commitment.** Reads and displays the master zero-knowledge public root anchor via `getIdentityCommitment` (`IdentityModal.qml`).
- **Scoped Nullifier Generator.** Derives domain-isolated pseudonyms (`deriveScopedNullifier`) with 1-click dApp domain presets (`governance.logos.co`, `voting.lez.org`, `dex.swap.lez`).
- **BIP-340 Schnorr Attestation.** Generates a fresh cryptographic random nonce on modal opening (`generateFreshChallenge()`) and signs attestation challenges via secp256k1 without requiring manual hex input.

### 10. Canonical Demonstration dApp: Logos Governance Mini-App
- Built as an independent standalone Basecamp module (`https://github.com/evice-labs/logos-governance`) serving as the canonical reference dApp demonstration.
- Demonstrates decentralized anonymous voting: citizen verification via Master Commitment, proposal-scoped nullifiers for Sybil-resistance (1 citizen = 1 vote per proposal, unlinkable across proposals), and BIP-340 Schnorr signed ballot submission via `proposeContractCall`.

### 11. Dedicated NFT Wallet, Collection Grouping & Private Credits
- **Dedicated NFT Portfolio Workspace (`DashboardHeader.qml`, `NftOverviewCard.qml`, `NftGalleryView.qml`, `NftStore.qml`, `LogosStorageBridge.qml`):** Accessed via the `NFTs` item in the top header dropdown (displaying owned NFT counts or pending-credit badges), presenting a `Collections` header (underline `Active Account` / `All Accounts` scope tabs, flat `Claim NFT`, `Prove Ownership`, and `+ Manage` buttons, and icon-only refresh), three solid accent metric cards (`Owned NFTs` yellow, `Collections` orange, `Pending Credits` charcoal gray), pending credit claim, and an outlined `Holdings` gallery (`theme.borderSubtle`, `radius: 12`) with inline horizontal collection filter pills (`All Collections (N)` + per-collection pills, no status dots), `LoadingSpinner.qml` scope-switch loading state, and a unified horizontal `Flickable` slider (`‹` / `›` header controls when overflowing, drag/flick, horizontal wheel / `Shift+wheel`, centered `Active Account` when fitting, uncapped full-height `targetCardHeight` with zero extra bottom padding, card width matched to artwork aspect ratio without cropping or black background panel), per-copy artwork caching (`copyMediaByKey` keyed by `(holding_account_id, definition_id)` preferring each copy's own picture over the collection cover, gating cover fallback via `awaitsPerCopyPicture` on SDK `has_per_copy_picture` until per-copy resolution settles so collection covers never flash (keeping the standard `Metadata Ready` placeholder), resolving up to 24 visible **Public** items in the gallery while keeping **Private/Shielded** accounts detail-only to preserve privacy), `• 2-SIDED` indicators for double-sided assets, and sandbox-safe RGBA8 `Canvas` artwork rendering (`RasterCanvasImage.qml`, `<= 512px` max edge, first-open `onAvailableChanged`/`onVisibleChanged`/`repaint()`) for Logos Storage (`LogosStorageBridge.qml`), on-chain ChunkTech media (via **LNS Jef NFT SDK**), Zombies prompt-drawn `480×480` previews (`lez-drawn:zombies/...` via SDK `zombie-art`), or controlled HTTP with explicit metadata/privacy status badges.
- **Claim, Inspection, Interactive 3D Flip, Transfers, Slot Setup & Private Ownership Proofs (`NftDetailModal.qml`, `NftSetupModal.qml`, `NftProofModal.qml`, `ApprovalModal.qml`):** Claim verified **LNS Jef NFT SDK** mint collections (v1–v5) or inspect custom config/definition IDs inside the 3-tab `NftSetupModal.qml` (`Claim` / `Initialize` / `Program`, smart-defaulting to the active Public account when its NFT slot is empty, auto-selecting a funded Public payer, and auto-creating a fresh Public holding slot only when occupied or shielded, with direct internal Wallez approval while external dApps remain gated by `ApprovalModal`); inspect collection/token identifiers (with underlined click-to-copy `Collection Definition` and `Copied!` feedback), edition numbers (with `of <copies>` supply when known from `mintCollections`), v5 prompts, descriptions (JSON `description` falling back to on-chain `MintCollectionView.description`), distinct `Asset Name` (hidden when matching the collection title), unified game note `rows` + JSON `attributes` trait chips, and transparent flush full-text-width aspect-matched interactive 3D Y-axis flip artwork (`420ms` `InOutCubic`, opacity-switched pre-initialized front/back `Canvas` layers, underlined flat `Flip to Back / Flip to Front` button, first-open `Canvas` repaint, live `onCopyMediaByKeyChanged` / `onCopyInfoSettledChanged` / `onResolvedMediaByKeyChanged` updates that replace collection covers while preserving collection `parsed_metadata` and hide the collection-cover note once copy art loads) rendered as `Text.PlainText` inside `NftDetailModal.qml`; initialize `nft_core` holding slots before receiving assets; propose NFT transfers to Base58/`Public/`/`Private/`/`npk:vpk`/`.lez` recipients; generate zero-trusted-setup `GK-MultiTag` collection membership proofs and verify proofs off-chain inside `NftProofModal.qml` (with 1-click JSON/Borsh copy and disclosure explanations); record `Claim`, `Transfer`, and `Receive` activities under the general `NFT` status badge (plus `NFT Init`) inside `ActivityLedgerView.qml` & `TxDetailModal.qml` (including intra-wallet NFT transfer recipients and claimed pending private credits), auto-scroll NFT detail/proof modals into view when status or error messages appear, standardize boxed button heights to `34px` and transient status/error auto-dismiss timers to `4s`, and label `nft_transfer` / `nft_initialize_holding` approval scopes clearly.

## Directory Structure

```
e-wallet-ui/
├── metadata.json                   # Basecamp module manifest (type: ui_qml)
├── flake.nix                       # Nix flake packaging (mkLogosQmlModule)
├── flake.lock                      # Pinned Nix lockfile
├── .gitignore                      # Git ignore file (build, caches, local dev runner)
├── qml/
│   ├── Main.qml                    # Compact top-level shell (151 lines; delegates dashboard layout to DashboardWorkspace.qml)
│   ├── assets/
│   │   ├── wallezLogo.png          # Official WALLEZ 256x256 module icon
│   │   ├── sailBerth.jpg           # Bundled lockscreen split-card visual asset
│   │   ├── sailBroad.jpg           # Bundled onboarding split-card visual asset
│   │   └── icons/
│   │       ├── Dropdown.png        # White alpha-cutout dropdown chevron icon
│   │       └── Refresh.png         # White alpha-cutout icon for plugin sandbox compatibility
│   ├── theme/
│   │   ├── Theme.qml               # Design tokens (#171717 canvas, #262626 input, #FFD60A / #FF6B00 accents)
│   │   └── qmldir
│   ├── controls/                   # Reusable tactile components (Zero Icon)
│   │   ├── Button.qml              # Tactile flat/primary button (34px standard height; Primary Blue, Charcoal, Destructive, Icons)
│   │   ├── Card.qml                # Beveled physical container with standardized 38px header & spacing
│   │   ├── InsetPanel.qml          # Sunken OLED/LCD display panel
│   │   ├── TextField.qml           # Recessed input field with focus glow
│   │   ├── SegmentedBar.qml        # Inset capsule for tactile multi-tab selections
│   │   ├── TabButton.qml           # Segmented tactile tab switch button
│   │   ├── SeedPhraseGrid.qml      # Reusable numbered 2/3-column recovery phrase grid
│   │   ├── ModalOverlay.qml        # Basecamp-aligned (#171717 + outline) modal shell blocking background cursor/wheel
│   │   ├── RasterCanvasImage.qml   # Basecamp-sandbox-safe RGBA8 Canvas renderer (O(1) base64 decode & first-open repaint)
│   │   ├── LoadingSpinner.qml      # Reusable Canvas 270° arc loading indicator
│   │   ├── ToastBanner.qml         # Global sticky-bottom floating toast overlay (bridge.toastRequested) with 4s auto-dismiss
│   │   ├── ViewportScrollBar.qml   # White auto-hide overlay viewport scrollbar with sub-pixel tolerance
│   │   └── qmldir
│   ├── state/                      # State & IPC controllers (Logic Layer)
│   │   ├── WalletBridge.qml        # IPC bridge to e_wallet_core (+ Mock harness)
│   │   ├── LogosStorageBridge.qml  # Event-driven IPC bridge to Basecamp storage_module (onModuleEvent, Mix & DHT flags)
│   │   ├── AccountStore.qml        # Reactive multi-account controller (Persistence across locks, label map & deletion)
│   │   ├── NftStore.qml            # Reactive NFT inventory, per-copy media cache (copyMediaByKey) & private credit controller
│   │   ├── TransferController.qml  # Automated 4-way transfer route & LNS lookup controller
│   │   ├── FundingBridgeController.qml # EmPoWer mining & L1 ChannelDeposit bridge IPC controller
│   │   ├── TestimonialController.qml   # On-chain zkVM testimonial broadcast controller
│   │   ├── ApprovalManager.qml     # dApp permission & effect simulation manager
│   │   ├── GasCalculator.qml       # Deterministic zkVM gas cycles & fee calculation engine
│   │   └── qmldir
│   ├── views/                      # Decoupled modular Bento-Grid & workspace view components
│   │   ├── DashboardWorkspace.qml  # Responsive Wallet & NFTs workspace container extracted from Main.qml
│   │   ├── DashboardHeader.qml     # Pinned frameless top header (Wallet / NFTs dropdown & profile trigger)
│   │   ├── LogosGlobe.qml          # Flat 2D dot-matrix globe with diagonal blink animation on Send
│   │   ├── BalanceView.qml         # Animated sapphire hero balance card (216px) & 3-row Token Program preview
│   │   ├── NftOverviewCard.qml     # NFT collections header, scope switcher & yellow/orange/gray metric cards
│   │   ├── NftGalleryView.qml      # Outlined full-height horizontal NFT slider, inline filter pills & aspect-matched cards
│   │   ├── TransferView.qml        # Outlined transfer card (external title, underline tabs, Send/Receive & globe)
│   │   ├── FundingBridgeView.qml   # EmPoWer mining station & L1 → LEZ Channel Deposit terminal
│   │   ├── TestimonialsView.qml    # On-chain testimonial broadcast card (Auto-bound author)
│   │   ├── ActivityLedgerView.qml  # Filterable transaction ledger & real-time telemetry (7 items)
│   │   ├── OnboardingView.qml      # Basecamp-aligned (#171717 + 1px outline) initial vault onboarding & seed setup screen
│   │   ├── LockScreenView.qml      # Basecamp-aligned (#171717 + 1px outline) Argon2id vault unlock & lock screen
│   │   ├── SeedBackupBanner.qml    # Dashboard reminder banner when recovery phrase is not backed up
│   │   ├── InfoSections.qml        # Modular documentation sections for InfoModal
│   │   ├── infoContent.js          # Static L1 node & EmPoWer miner reference content
│   │   └── qmldir
│   └── modals/                     # Interactive modal dialogs (Overlay Layer)
│   │   ├── ModalHost.qml           # Decoupled overlay host instantiating global wallet modals
│   │   ├── RestoreWalletModal.qml  # Seed phrase import & recovery
│       ├── RevealSeedModal.qml     # Master-password-gated encrypted recovery phrase viewer
│       ├── CreateAccountModal.qml  # Public Unshielded / Private Shielded account creator with privacy context
│       ├── ApprovalModal.qml       # dApp permission & effect simulation consent modal
│       ├── IdentityModal.qml       # Zero-knowledge identity commitment, nullifiers & BIP-340 Schnorr
│       ├── ProfileModal.qml        # Account identity switcher & profile drawer modal
│       ├── ReceiveModal.qml        # Active account address & shareable receive keys modal
│       ├── SettingsModal.qml       # Comprehensive account config, renaming, deletion, password change & permissions
│       ├── TxDetailModal.qml       # Detailed on-chain transaction telemetry & block inspector
│       ├── NftDetailModal.qml      # NFT metadata, live per-copy art, full-width 3D flip viewer & transfer proposal modal
│       ├── NftSetupModal.qml       # 3-tab modal: Claim (LNS Jef NFT SDK), Initialize holding & Track NFT program
│       ├── NftProofModal.qml       # Zero-knowledge collection membership proof generator & off-chain verifier modal
│       ├── AddTokenModal.qml       # Custom Logos Token Program holding registration modal
│       ├── TokenHoldingsModal.qml  # Scrollable list of all registered fungible token holdings
│       ├── InfoModal.qml           # Scrollable contextual information modal
│       └── qmldir
└── .github/workflows/              # Continuous integration pipelines
    ├── ci-linux.yml                # Linux Nix build & QML architecture verification
    ├── ci-macos.yml                # macOS build compatibility verification
    └── testnet-smoke.yml           # Live testnet sequencer health & packaging smoke
```

## Building & Installation

### Prerequisites
- [Nix Package Manager](https://nixos.org/download.html) with Flakes enabled.
- Core Module dependency [`e-wallet-core`](https://github.com/evice-labs/e-wallet-core), automatically resolved from git (`github:evice-labs/e-wallet-core` as defined in `flake.nix`), or optionally overridden with a local checkout via `--override-input e_wallet_core path:../e-wallet-core`.

### 1. Local Development Preview
Run the standalone preview harness with live hot-reloading:
```bash
# Build standalone launcher (one-time setup)
nix build .#ui-dev

# Launch standalone UI with active real-time QML hot-reloading
./result/bin/run-logos-standalone-ui
```

### 2. Building the Production Nix Package
```bash
# Build the standard module package
nix build .# --impure -L

# Build the portable variant for Logos Basecamp deployment
nix build .#install-portable --impure -L
```

### 3. Deploying to Logos Basecamp
Logos Basecamp loads installed portable modules from `~/.local/share/Logos/LogosBasecamp`:

```bash
# 1. Deploy Core Module (built directly from git or local directory)
nix build github:evice-labs/e-wallet-core#install-portable --impure
cp -rL result/modules/e_wallet_core ~/.local/share/Logos/LogosBasecamp/modules/

# (Alternative if developing alongside a local checkout in ../e-wallet-core):
# cp -rL ../e-wallet-core/result/modules/e_wallet_core ~/.local/share/Logos/LogosBasecamp/modules/

# 2. Deploy UI Module
nix build .#install-portable --impure
cp -rL result/plugins/e_wallet_ui ~/.local/share/Logos/LogosBasecamp/plugins/
```

When you launch `LogosBasecamp`, **Wallez** will automatically appear in the workspace dock with the `wallezLogo.png` icon.

## Continuous Integration & Quality Assurance

Automated GitHub Actions workflows are configured in `.github/workflows/`:
- **`ci-linux.yml`:** Validates `metadata.json` integrity, verifies `wallezLogo.png` icon presence, enforces decoupled architecture line thresholds on `qml/Main.qml`, runs hermetic `qmlformat` styling and `qmllint` syntax/type checks via native `nix flake check`, and builds the module and portable bundles.
- **`ci-macos.yml`:** Validates Nix package compilation on `macos-latest`.
- **`testnet-smoke.yml`:** Periodic weekly workflow that tests live JSON-RPC connectivity with the LEZ testnet sequencer (`https://testnet.lez.logos.co`), checking `checkHealth`, `getLastBlockId`, and `getFeeState` before validating bundle construction.

## License

Dual-licensed under either:
- **Apache License, Version 2.0** ([LICENSE-APACHE](LICENSE-APACHE))
- **MIT License** ([LICENSE-MIT](LICENSE-MIT))

at your option.