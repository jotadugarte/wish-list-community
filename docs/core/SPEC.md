# Project Specification (SPEC.md)

> **REQ-ID format:** `REQ-[DOMAIN]-[NNN]` for strict requirement-to-test traceability across RSpec and Flutter tests.

## 1. Purpose & Vision
**Wish List Community** is a privacy-first social wishlist and group gifting platform (Web + iOS + Android). Users create wishlists, connect with trusted friends, share specific lists or group activities via links, reserve gifts secretly without spoiling the surprise for the recipient, and organize group exchanges (Secret Santa and Open Gifting) with configurable budget rules and mathematical draw guarantees.

---

## 2. Domain Glossary

| Term | Definition | Semantic Meaning in Code |
|------|------------|--------------------------|
| **Block Wins** | Access control law where a block between two users immediately terminates all visibility, friendships, shares, and active reservations in both directions. | Enforced centrally in `ApplicationPolicy` and `UserBlockService` (`REQ-BLOCK-001`, `REQ-BLOCK-002`). |
| **Quarantined Username** | A previously used `@username` locked for 30 days after a user changes their handle so no third party can claim it to impersonate them. | Tracked via `UsernameReservation` / cooldown checks (`REQ-USER-004`). |
| **Ghost Reservation** | An invalid state where a soft-deleted and later restored wishlist/item resurrects an old reservation that the reserver already gave up on. | Prevented by permanently canceling reservations upon item/wishlist soft-delete (`REQ-LIFE-001`). |
| **Expired Grace Window** | A 72-hour (3-day) period after a reservation's `estimated_date` passes during which the reserver is notified and can **extend or voluntarily cancel** before automatic release. Mark purchased during grace is Sprint 6. | `Reservation` status `expired_grace` -> `auto_released` after 72h via `ReservationGraceSweepJob` (`REQ-RES-006`, O2A). |
| **Blind Auto-Bridge** | Re-stitching a Secret Santa Hamiltonian cycle (`A -> B -> C` becomes `A -> C`) when `B` drops out after the draw, without revealing to the activity creator who gifts whom. | Executed server-side in `ActivityDropoutBridgeService` (`REQ-ACT-003`, `REQ-ACT-004`). |

---

## 3. Complete Visibility & Anti-Stalking Scenario Matrix (`REQ-WISH-001`, `REQ-DISC-001`)

Personal wishlists are **never** exposed to strangers who merely search or guess a user's `@username`.

| Actor / Scenario | Searching `@username` | Personal Lists (`friends`) | Personal List with Secret Link (`shared`) | Group Activity via Activity Link |
| :--- | :--- | :--- | :--- | :--- |
| **1. Stranger / Non-Friend** (No link) | Sees only `@username` and *"Send Friend Request"* button. | **Zero access.** | **Zero access.** | **Zero access.** |
| **2. Accepted Friend** | Sees friend profile. | **Can view and reserve items.** | Can view/reserve only if explicitly authorized or via Secret Link. | Can view/participate only if invited/joined. |
| **3. External Guest with Secret Link or Activity Link** | Cannot browse user's other personal lists. | **No access to other personal lists.** | Views **only** the specific linked wishlist (must log in to reserve). | Views **only** that specific activity's info and items (must log in to participate/reserve). |
| **4. Blocked User (Either Direction)** | User does not appear in search (`404`). | **Zero access.** | **Zero access** (even if holding the link URL). | **Zero access / Cannot participate.** |

---

## 4. Core Entities, Invariants & Value Objects

### 4.1 `User`, `Session` & `ApiToken`
* **Responsibility:** Identity, authentication credentials, public `@username`, localization (`locale`, `time_zone`), terms compliance (`terms_accepted_at`), soft-delete lifecycle (`discarded_at`), and admin moderation suspend (`suspended_at`).
* **Invariants:**
  * `email_address` is normalized, unique, and strictly private (never serialized in public or friend payloads).
  * `username` is unique (case-insensitive), URL-safe, subject to a **30-day change cooldown** (`username_changed_at`), and old usernames are quarantined for **30 days** upon change.
  * `ApiToken` persists only `token_digest` (SHA-256), never raw tokens.
  * Soft-deleted users have a **30-day restore grace period** on login, after which a background job permanently purges/anonymizes PII.
  * **Suspend (`suspended_at`)** bans web + API login with the **same generic** failure copy as bad credentials; immediately revokes sessions, API tokens, and device tokens; does **not** soft-delete or hide content. Soft-delete (self or admin) remains the only content-removal path. Cannot suspend/soft-delete self or the last remaining unsuspended admin.
  * **Admin role (`role=admin`)** is provisioned only via seed / Rails console / ops (no in-app promote UI). Admin UI is Hotwire cookie-session only.
* **Value Objects:** `EmailAddress`, `Username`, `AuthToken`.

### 4.2 `UserBlock` & `Friendship`
* **Responsibility:** Directional blocking (`blocker_id`, `blocked_id`) and bidirectional friendships (`requester_id`, `addressee_id`, `status: pending | accepted`).
* **Invariants:**
  * A user cannot block or befriend themselves.
  * Unordered unique pair index on `friendships` (`LEAST(requester_id, addressee_id), GREATEST(requester_id, addressee_id)`) prevents duplicate inverse requests.
  * Maximum **20 pending outgoing friend requests** (`MAX_PENDING_OUTGOING = 20`) per user to prevent spam.
  * Creating a `UserBlock` transactionally destroys any existing `Friendship`, removes `WishlistShare` records, and silently cancels active `Reservations` between the two users.
* **Value Objects:** `SearchQuery` (`2..30` valid handle characters, strips leading `@` and escapes SQL wildcards for prefix searches).

### 4.3 `Wishlist` & `WishlistShare`
* **Responsibility:** Collection of desired items with anti-stalking privacy (`friends` for all accepted friends, `shared` for selected friends + Secret Link `share_token`), optional `event_date`, and configurable `max_reservations_per_user` (default `nil`/unlimited for personal wishlists).
* **Invariants:**
  * Wishlist URLs (`/wishlists/:id` and `/s/:share_token`) are independent of `@username` so handle changes never break shared links.
  * Switching a wishlist from `shared` to private `friends` mode immediately wipes/invalidates `share_token` and revokes `secret_link` shares; redundant mode patches that do not change mode must not remint the token (rotation is explicit).
  * Logged-in non-blocked users opening a valid `share_token` link gain persistent access in their *"Shared with me"* tab (`WishlistShare` with `source: 'secret_link'`) while the token remains valid.
  * API serializers expose `share_token` only to the wishlist owner; non-owner show/shared/friend payloads omit it so Secret Links cannot be redistributed.
  * Account soft-delete cascades soft-delete of kept owned wishlists and records their IDs on `user.soft_deleted` AuditEvent metadata; account restore restores only that cascaded set.

### 4.4 `Item` & `ItemLink`
* **Responsibility:** A single giftable unit inside a `Wishlist`, with `title`, prominent `specifications` note (exact color/size/variant clarification), `priority` (`low`, `medium`, `high`, `must_have`), optional `price_cents` and `currency`, multiple purchase links (`ItemLink`), automatic store image/title/price extraction (`og:image`, `og:title`, best-effort price/currency), and up to 3 WebP images.
* **Invariants:**
  * `1 Item = 1 Giftable Unit` in MVP.
  * Up to 3 images per item, max 2MB each, resized to <= 1600px longest side, converted to WebP, with all EXIF/GPS metadata stripped via `libvips`.
  * Reservation and gift state changes must **never** touch `items.updated_at` (preventing timing side-channel leaks to the wishlist owner).
* **Value Objects:** `ExternalUrl` (strict `http/https` validation + SSRF-safe OpenGraph fetch), `SuggestedMoney` (optional cents + ISO currency from preview), `ItemPriority` (`low` / `medium` / `high` / `must_have`), `ImageDimensions`.
* **Store preview confirm (O3A):** Pasting a store URL returns a best-effort OpenGraph **preview** only (title, image, optional `suggested_price_cents` / `suggested_currency`). Title and remote image are persisted on the item only after the owner explicitly confirms; suggested money is applied to form fields on confirm then saved as normal `price_cents`/`currency`. Fetching a preview must never auto-write the item. Currency is suggested only when an ISO 4217 code is clear; ambiguous multi-price HTML yields no suggestion.

### 4.5 `Reservation` & `GiftRecord`
* **Responsibility:** Secret item reservation (`active`, `expired_grace`, `auto_released`, `canceled`, `completed_by_gift`) and dual-path gift fulfillment (`purchased_secret`, `delivered_pending_confirmation`, `received_confirmed`) with optional anonymous thank-you note.
* **Invariants:**
  * PostgreSQL partial unique index enforces at most one active/grace reservation per item: `WHERE status IN ('active', 'expired_grace')`.
  * **Zero Spoilers for Owner:** The wishlist owner never sees `active`, `expired_grace`, or `purchased_secret` states. Reservation create/extend/cancel/grace/auto-release **must not** mutate `items.updated_at`.
  * **Viewer-relative availability (O3A):** Non-owner item payloads expose `availability`: `available` | `reserved_by_me` | `unavailable` (never the reserver's or gifter's identity). The field is **omitted** for the owner. Open `GiftRecord` statuses map onto the same `unavailable` / `reserved_by_me` values for third parties and the gifter (`REQ-GIFT-002`).
  * **Unified Status for Other Friends:** Other friends with access see a single unified unavailable state whenever an item is reserved or secretly purchased (`REQ-GIFT-002`).
  * **No Third-Party Override:** A third-party friend cannot mark an already-reserved item as gifted or override another friend's active reservation. Only the active reserver can mark it purchased/delivered, OR the **wishlist owner** can mark *"I already received this"* (`received_confirmed`), which closes the reservation/open gift and notifies the reserver/gifter. Owner-facing gift JSON must not include `gifter_id` (`REQ-GIFT-004`, `REQ-RES-002`).
  * **72-Hour Expiration Grace Window (O2A / O5A / O6A / O7A):** When `estimated_date` elapses in the reserver's `time_zone`, a Solid Queue recurring sweep (`ReservationGraceSweepJob`) moves the hold to `expired_grace` and notifies the reserver. During active or grace, the reserver may **extend**, **voluntarily cancel**, or **mark purchased** (Sprint 6). If the grace window elapses without action, status becomes `auto_released`.
  * **Hotwire Secret Link parity (O3C / O4B):** Logged-in sharees on `/s/:share_token` get reserve/extend/cancel plus gift Path 1/2 and thank-you parity with Flutter. Guests remain invitation/view + login/`return_to`.
  * **O8D gift voids:** Soft-deleting an item voids open gifts (notify gifter). Block/unfriend voids open gifts between the pair; gifters must send `confirm_void_gifts=true` when an open gift exists. Restore never reopens voided gifts.
  * **Notifications (O1A / O8A, shipped Sprint 9):** `Notification`, `NotificationPreference` (defaults all-on; full event catalog including friendship), and `NotificationDispatcher` (in-app + email enqueue + injectable FCM push adapter). Without Google keys, in-app + email still work and push send is a no-op (no crash). Gift events: delivered-pending (anonymous to owner), thank-you / received-confirmed (to gifter), voided-by-owner-delete.
* **Value Objects:** `ReservationStatus`, `EstimatedDate` (calendar date in reserver TZ), `GiftStatus`, `ThankYouNote`, `PurchaseLinkRef`.

### 4.6 `Activity`, `ActivityParticipant` & `ActivityExclusion` (v1)
* **Responsibility:** Group gift exchanges (`secret_santa` 1->1 or `open_gifting`), external activity link access (scoped strictly to that activity), 5 budget modes (`none`, `fixed`, `min_only`, `max_only`, `range`), default 1 active reservation per participant in Secret Santa (configurable N in `open_gifting`), pair exclusions, blind dropout recovery, and activity-scoped wishlists/items/reservations/gifts (Sprint B).
* **Invariants:**
  * Minimum **3 `accepted` participants** required to run a `secret_santa` draw.
  * Draw algorithm enforces a **single Hamiltonian cycle** (no 2-person `A <-> B` sub-loops when >= 3 participants exist) and validates exclusion graph solvability before committing.
  * If a participant drops out after the draw, the creator chooses between **Blind Auto-Bridge** (server heals `A -> B -> C` into `A -> C` and notifies `A` without ever showing the creator who gifts whom) or **Full Redraw**.
  * **Activity wishlists (O2A / FC1A / FC4A):** Exactly one `Wishlist` per accepted participant with `activity_id` set (`ActivityWishlistEnsureService`). Surfaced only inside activity board/API — never mixed into personal My Wishlists. No Secret Link / personal `privacy_mode` switch; access via accepted participation + `visibility_mode` / assignment (`ActivityVisibilityGate`).
  * **Budget enforcement (O4A / `REQ-ACT-005`):** Item create/update and reserve re-check via `BudgetEnforcement`. Item currency must equal activity currency. Mode `none` skips amount checks; other modes require a valid `price_cents`.
  * **Reservation limits (O5A / FC3A / `REQ-RES-005`):** `secret_santa` fixed at 1 active reservation per participant; `open_gifting` N (`max_reservations_per_user`, default 1) editable by creator/co-org only before seal and frozen at draw/Arrancar.
  * **Seal gate (O3A):** Participants may add items before seal; reserves only after draw/Arrancar. No self-reserve. `reservation_visibility` controls whether the recipient is notified of holds inside the activity.
  * **Cleanup (FC2A):** Leave / cancel activity / Block Wins cancel the leaver's open activity holds, void their open activity gifts, archive their activity wishlist, and notify affected parties (`ActivityParticipationCleanup`).
  * **B notifications (O6A / `REQ-NOTIF-001`):** Activity-scoped catalog keys for item-touched-while-reserved, reserve/release/grace/auto-release, gift purchased/delivered/received, and budget rejected (to item owner), via `ActivityNotifier` + prefs.
  * **Received-gift tip (`REQ-ACT-006`):** When a peer opens an activity-scoped wishlist they may view, the server may attach a soft tip of **item titles only** for gifts that person already `received_confirmed` on **any activity-scoped** wishlist (not personal lists). Never includes gifter identity. Target may opt out **only at create/join** (`hide_received_gift_tip`); default tip ON; immutable after join; already-accepted rows default ON.

### 4.7 `Report`, `AuditEvent`, `Notification`, `NotificationPreference` & `DeviceToken`
* **Responsibility:** Polymorphic abuse reports (`User`, `Wishlist`), immutable admin audit trail (`AuditEvent`), in-app `Notification` rows, per-event notification toggles (`in_app`, `email`, `push`), and `api_token`-bound FCM `DeviceToken` (automatically unbound on logout/revocation).
* **Invariants:**
  * A user cannot report themselves, and partial unique index (`WHERE status = 'pending'`) prevents duplicate pending reports by the same reporter on the same target.
  * Admin Hotwire triage: **Dismiss** → `dismissed`; **Suspend** / admin soft-delete account or wishlist → `reviewed`. Each writes a new `AuditEvent`. Triage creates **no** Notifications. Member `UserBlock` is unchanged.
  * Moderation 1-click revert (compensating action + new `AuditEvent`, never mutate old rows): unsuspend; restore admin soft-delete within the same **30-day** SoftDeletable window; reopen `dismissed` → `pending` (unique pending respected).
  * All user-facing notification fan-out goes through `NotificationDispatcher`. Missing preference rows mean defaults-on for the catalog events. Push preference is stored; FCM send runs via the injectable adapter when tokens and keys exist, otherwise in-app + email still work (`REQ-NOTIF-001`, `REQ-NOTIF-002`).
* **Value Objects:** `ReportReason` (`spam`, `harassment`, `impersonation`, `inappropriate_content`, `scam`).

---

## 5. Requirement Traceability Catalog (`[REQ-ID]`)

### Architecture & Lifecycle
* **`REQ-ARCH-001`**: Monorepo layout (`backend/` Rails 8, `mobile/` Flutter) with 100% server-side business logic and Pundit default-deny authorization. AMANEE product member chrome is light-only (shared `design/design_tokens.json` light roles; Flutter `ThemeMode.light` / Hotwire member light appearance); admin style guide may still preview dark (`REQ-ADM-001`). See ADR-0003.
* **`REQ-ARCH-002`**: `items` and `wishlists` schema includes nullable `price_cents`, `currency`, and `activity_id` readiness for v1 Activities.
* **`REQ-ARCH-003`**: Base Web and API v1 controllers trap `ActiveRecord::RecordNotUnique` and return deterministic `409 Conflict` / idempotent responses.
* **`REQ-LIFE-001`**: Soft-deleting a wishlist or item cascades soft-delete and permanently cancels active reservations so restoring leaves zero ghost reservations.
* **`REQ-LIFE-002`**: User account soft-delete provides a 30-day login restoration grace period, after which a Solid Queue job permanently purges/anonymizes PII.

### Authentication & Users
* **`REQ-AUTH-001`**: Dual authentication: stateful CSRF-protected cookie sessions for Web and SHA-256 `token_digest` bearer tokens (`api_tokens`) for `/api/v1`.
* **`REQ-AUTH-002`**: Mandatory acceptance of UGC Terms/EULA (`terms_accepted_at`) at user registration.
* **`REQ-AUTH-003`**: Anti-enumeration on password reset (always generic `200 OK`) and Rails 8 native `rate_limit` on `/login`, `/signup`, and `/passwords` from Sprint 1.
* **`REQ-AUTH-004`**: Email confirmation with soft social lock (O1C): new signups start with `users.email_confirmed_at` nil and may manage own lists/items/profile/settings (and block/report) before confirming; search, friendships, activities, and co-gift create/invite are denied until confirmed (`SocialAccessGate`). Legacy kept users are backfilled as confirmed (O3A). Confirmation redeem is web-only (`GET /confirm-email`) with short success CTA (O4A/O7A); resend is visible on web + API with rate limit (O5A). The member layout (web) and Flutter shell show one discrete text+action unconfirmed banner; Settings must not duplicate that resend control. Password reset remains the anti-enumeration stub with no real mail (O6A). Auth/session/`/me` payloads expose `email_confirmed` for thin clients; server remains authority.
* **`REQ-AUTH-005`**: Auth entry UX parity (web Hotwire + Flutter): the login surface shows a quiet text “Crear cuenta” / Sign up control that opens the existing signup flow (no separate marketing landing). Web forwards allowlisted `return_to` from login→signup and signup→login quiet text links (`REQ-WISH-005`). Terms of Use and Privacy Policy on login and signup open in a new browser tab (web: `target="_blank"` + `rel` including `noopener`) or the device external browser (Flutter) so in-progress form fields are not lost (`REQ-AUTH-002`). Primary login/signup submit controls and the Crear cuenta control provide visual pressed/active feedback on web and visual plus haptic feedback on Flutter. Password fields on auth surfaces (login, signup, change/restore where present) offer show/hide with accessible names kept in sync; signup re-renders after validation retain submitted password and confirmation values without logging them. Cites `REQ-AUTH-001` (dual auth surfaces).
* **`REQ-USER-001`**: Public profile exposes unique `@username` while keeping `email_address` strictly private; changing `@username` enforces a 30-day cooldown.
* **`REQ-USER-002`**: Store preferred `locale` (`es` / `en`) on `User` from Sprint 1 for localized emails and push notifications. User-facing ActiveRecord signup/auth attribute errors (including uniqueness) MUST ship under locale `activerecord.errors` for both `es` and `en` — never English-only technical dumps or missing-translation text on bilingual surfaces.
* **`REQ-USER-003`**: Store `time_zone` on `User` (default `UTC`) for timezone-accurate reservation expiration and event dates.
* **`REQ-USER-004`**: Changing `@username` quarantines the previous `@username` for 30 days to prevent impersonation.
* **`REQ-USER-005`**: Optional profile photo on `User` via ActiveStorage (`has_one_attached :profile_photo`). Owner can upload/replace/delete from Hotwire Settings and `POST|DELETE /api/v1/me/profile_photo` (same resize/WebP/EXIF-strip rules as item images). Auth/session and `GET /api/v1/me` expose owner-only `photo_url` plus `initials` fallback (`ProfileInitials`); public user cards never include `photo_url` or email. Home avatar shows photo or initials and opens account/settings.

### Blocking & Social
* **`REQ-BLOCK-001`**: "Block Wins" invariant enforced in `ApplicationPolicy`: a block in either direction denies all access across profile, search, wishlists, secret links, and activities.
* **`REQ-BLOCK-002`**: Blocking a user transactionally destroys any existing friendship/request, removes `WishlistShare` records, and silently cancels active reservations between them.
* **`REQ-SOC-001`**: Search users by `@username`, send/accept/decline friend requests (with unordered unique pair index), and report users.

### Wishlists & Anti-Stalking Privacy
* **`REQ-WISH-001`**: Anti-stalking visibility: searching `@username` never exposes personal wishlists to strangers. Personal wishlists support `friends` (all accepted friends) and `shared` (selected friends + Secret Link).
* **`REQ-WISH-002`**: Logged-in non-blocked users accessing a `shared` wishlist via a valid `share_token` (Secret Link) can view and reserve items; switching to `friends`-only invalidates `share_token`.
* **`REQ-WISH-003`**: Opening a valid Secret Link while logged in registers the wishlist in the user's *"Shared with me"* list while the token remains valid.
* **`REQ-WISH-004`**: Wishlists support an optional `event_date` and warn reservers if `estimated_date > event_date`. Owner new/edit personal-list forms (web + Flutter) present a Costa Rica–readable `dd/mm/yyyy` hint for the event date and keep roomy spacing between inputs; storage remains ISO date.
* **`REQ-WISH-007`**: Events home (web `/app` + `GET /api/v1/events_home`) lists visible personal wishlists with non-nil `event_date` on or after today (upcoming feed). A Mon-first **7-day** weekday strip is **decorative only**: it highlights **today** and must not filter the dashboard when tapped. No separate Event AR model. Cards use closed `PastelKey` surfaces; weekday abbreviations come from locale files (never hardcoded Spanish in code); feeds cap at 100 cards with a `truncated` signal when more match. Composition: circular weekday chips; up to 2 featured pastel cards (gift icon) then horizontal “Próximos/Upcoming” + view pill; AMANEE logo + avatar/initials; member tab icons star / + / heart (web + Flutter).
* **`REQ-WISH-005`**: Unauthenticated requests to a Secret Link render safe OpenGraph invitation metadata without leaking private items, and preserve `return_to` across login/sign-up.
* **`REQ-WISH-006`**: Wishlist and Secret Link URLs use immutable identifiers (`/wishlists/:id` and `/s/:share_token`) independent of `@username`.

### Items, Media & Store Extraction
* **`REQ-ITEM-001`**: Item CRUD with multiple purchase links (`ItemLink` validating strict `http/https`) and prominent `specifications` note below the image for exact color/size/variant clarifications.
* **`REQ-ITEM-002`**: Up to 3 images per item (<= 2MB, <= 1600px longest side), transcoded to WebP via `libvips` with mandatory EXIF/GPS metadata stripping.
* **`REQ-ITEM-003`**: Item `priority` desire levels (`low`, `medium`, `high`, `must_have`).
* **`REQ-ITEM-004`**: Items in `received_confirmed` state are visually separated into a *"Received Gifts"* section at the bottom of the wishlist.
* **`REQ-ITEM-005`**: Each `Item` represents 1 giftable unit in MVP.
* **`REQ-ITEM-006`**: Automatic best-effort extraction of product image, title, and optional price/currency (`og:image`, `og:title`, `og:price:*` / `product:price:*` / single JSON-LD `Offer`, with SSRF protection) when pasting or sharing a store link. Preview is confirm-before-persist: the owner must accept the preview before title/image are written on the item; suggested price/currency fill owner form fields on confirm (create/edit, current URL wins, Share sheet parity) and persist only via normal item save. Activity budget rules still apply only on save.

### Reservations & Gift Fulfillment
* **`REQ-RES-001`**: First-to-reserve concurrency enforced by PostgreSQL partial unique index on active/grace reservations, with private note and private `estimated_date`.
* **`REQ-RES-002`**: Zero reservation spoilers for the wishlist owner (no reservation fields in owner payloads and no mutation of `items.updated_at`).
* **`REQ-RES-003`**: Immediate notification to the active reserver/gifter if the owner deletes the item or edits critical fields (`title`, `specifications`, `links`).
* **`REQ-RES-004`**: Dedicated *"My Reservations"* dashboard/endpoint (`/api/v1/my_reservations`) for managing all active reservations across wishlists.
* **`REQ-RES-005`**: Context-aware reservation limits: configurable per-user active reservation limit per wishlist (unlimited by default on personal wishlists; default 1 per participant in Secret Santa activities).
* **`REQ-RES-006`**: 72-hour auto-release grace window after `estimated_date` expires in the reserver's timezone; if not extended or marked purchased within 72 hours, the reservation auto-releases.
* **`REQ-GIFT-001`**: Dual-path gift fulfillment: (Path 1) Reserver marks `purchased_secret` -> `delivered_pending_confirmation` (notifies owner anonymously) -> owner confirms `received_confirmed`; (Path 2) Owner directly marks `received_confirmed` in 1 step.
* **`REQ-GIFT-002`**: Unified `"Reserved / Unavailable"` status shown to other friends for both reserved and secretly purchased items; third parties cannot override another friend's active reservation.
* **`REQ-GIFT-003`**: When the wishlist owner directly marks an item as `received_confirmed` in 1 step, any active reservation is closed and the reserver is notified.
* **`REQ-GIFT-004`**: Optional anonymous *"Thank You"* note when the owner confirms gift receipt, delivered privately to the actual gifter without revealing the gifter's identity to the owner. For group co-gifting, also fans out to accepted members still in the pool at confirm (`REQ-COGIFT-005`).

### Moderation, Notifications, Mobile & Group Activities
* **`REQ-DISC-001`**: Anti-stalking profile search and wishlist report system with Rails 8 `rate_limit` anti-spam protection on write mutations (API + Hotwire) and reports. Wishlist reports: any logged-in viewer with current access except the owner; enqueue `pending` + `AuditEvent` only (no auto-hide / owner notify); Hotwire Admin triage is Sprint 8.
* **`REQ-ADM-001`**: Web-only Hotwire Admin panel (`role=admin` cookie session, Pundit default-deny) backed by immutable `AuditEvent` records to triage reports (dismiss / suspend / soft-delete), inspect gift/audit detail (gifter `@username` + email + `purchase_link_ref` read-only; never in `/api/v1`), and 1-click moderation revert (unsuspend / restore / reopen dismissed). Ops provision admins via seed/console; no promote UI; no triage notifications. The same gate serves `GET /admin/style_guide`, an inert brand guide (web preview + HTML/CSS phone mock) driven by `design/design_tokens.json`.
* **`REQ-NOTIF-001`**: Configurable per-event notifications (`in_app` + `email` + optional FCM `push`) dispatched via a single notification dispatcher.
* **`REQ-NOTIF-002`**: FCM `device_tokens` are bound to `api_token_id` and automatically unbound/deleted on logout or token revocation to prevent spoilers on shared devices.
* **`REQ-MOB-001`**: Full Flutter iOS/Android parity, Universal Links/App Links, client-side image compression, and native OS *"Share to App"* sheet support in MVP Sprint 9.
* **`REQ-MOB-002`**: Smart parsing of mixed text + URL payloads received from store apps (Amazon, MercadoLibre) in the mobile Share Sheet.
* **`REQ-ACT-001`**: Group Activities (`secret_santa` 1->1 and `open_gifting`) requiring >= 3 accepted participants for draw, with external activity links scoped strictly to that activity's info.
* **`REQ-ACT-002`**: Pair exclusions (`ActivityExclusion`) in Secret Santa with bounded deterministic graph solvability validation.
* **`REQ-ACT-003`**: Post-draw participant dropout recovery allowing the creator to choose between **Blind Auto-Bridge** (never revealing who gifts whom) or **Full Redraw**.
* **`REQ-ACT-004`**: Single Hamiltonian cycle enforcement on Secret Santa draws and exclusion validation before performing a Blind Auto-Bridge.
* **`REQ-ACT-005`**: 5 configurable budget modes per activity (`none`, `fixed`, `min_only`, `max_only`, `range`) validated on activity items and reservations.
* **`REQ-ACT-006`**: Soft private tip on activity person/list open: titles of gifts the target already received in activities (any prior activity; Path 2 included); never gifter identity; join/create-time opt-out only (`hide_received_gift_tip`, default false = tip ON); Hotwire + Flutter + API parity; title cap ~10 (implementation).

### Group Co-Gifting (personal lists)
* **`REQ-COGIFT-001`**: `GroupCoGift` pool on one personal `Reservation` (not activity-scoped); soft max accepted members; neutral technical ids (`GroupCoGift*`, `group_co_gifting.*` keys). Locked UI labels via locales/AppStrings only: EN «Co-Gifting», ES «Regalo en Equipo» (never «Cooperacha»; never bake product name into logic/enums/DB columns).
* **`REQ-COGIFT-002`**: Reserver creates pool and invites first; may authorize accepted members to invite; invitees must already have wishlist access; invite window is reservation `active` or `expired_grace` only.
* **`REQ-COGIFT-003`**: Members may leave; reserver may remove; Block Wins / unfriend / lost access cleans membership; reserver↔owner block dissolves pool with existing hold cancel; cancel/auto-release dissolves pool.
* **`REQ-COGIFT-004`**: Pool roster + product label (via stable `label_key`) visible only to reserver and accepted members; third parties see unified unavailable; recipient never sees pool; private reservation note remains reserver-only.
* **`REQ-COGIFT-005`**: Only reservation owner mutates Path 1; Path 2 received notifies pool without identities to owner; optional thank-you fans out to accepted members still in pool at confirm; then pool dissolves.
* **`REQ-COGIFT-006`**: Full group co-gift notification catalog + prefs; recipient never receives pool alerts (`REQ-NOTIF-001`).
