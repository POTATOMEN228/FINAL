# GZ — mobile store for digital artists

A Flutter shopping app for graphic tablets, pens, nibs and accessories, built from the
**GZ web-shop prototype** in Figma. The mobile flow follows the red-framed screens of the
design one-to-one: home → catalog → product → gallery → cart → checkout → success →
profile → reviews.

<p align="center">
  <img src="docs/screens/home.png" width="220" alt="Home" />
  <img src="docs/screens/catalog.png" width="220" alt="Catalog" />
  <img src="docs/screens/product.png" width="220" alt="Product" />
  <img src="docs/screens/cart.png" width="220" alt="Cart" />
  <img src="docs/screens/checkout.png" width="220" alt="Checkout" />
  <img src="docs/screens/profile.png" width="220" alt="Profile" />
</p>

## Features

| Area | Implementation |
| --- | --- |
| 3+ connected screens | `go_router` with 17 routes: welcome, sign in, home, catalog, search, product, gallery, cart, checkout, profile, my info, delivery address, manual address, favorites, orders, settings, reviews |
| Responsive layout | `ListView`/`Expanded`/`Flexible` throughout; content reflows on narrow phones instead of overflowing |
| Motion | `PageView` hero carousel, `Hero` transition product card → product page, pull-to-refresh on home and catalog |
| Global state | `provider` + `ChangeNotifier`: `ProductsProvider`, `CartProvider`, `FavoritesProvider`, `OrdersProvider`, `ReviewsProvider`, `PaymentMethodsProvider`, `AddressesProvider`, `ProfileProvider`, `ThemeProvider` |
| Multi-screen sync | Adding to the cart on the product page updates the cart badge in the app bar, the drawer counter and the checkout total instantly |
| Consumption syntax | `context.watch` in `build`, `context.read` inside callbacks and `initState` post-frame callbacks |
| Authentication | Launch gate with **Sign In / Sign Up / Continue as Guest**; sign-up asks for a full name, starts with an empty cart, wishlist and order history, and the profile keeps that name on later sign-ins; guests browse everything, while Buy now, Place order and `/checkout` open the sign-in sheet first; the encrypted session survives restarts until Sign Out in Profile |
| Profile photo | Every new account starts with the bundled default avatar; the pen badge opens the system photo picker, shows the chosen image in the circular avatar and persists it with the profile |
| Reviews | Product pages show believable sample reviews from other shoppers; a signed-in shopper adds their own (rating + text) and it appears immediately. Profile → Reviews lists only that account's reviews, and tapping one opens the product |
| My Info | Profile → My Info (between Reviews and Delivery address) edits the full name and phone number, shows the email as locked/read-only, and manages saved cards: add a card and pick it at checkout, view it masked, delete it. New accounts start with an empty phone and no cards |
| Delivery address | Profile → Delivery address opens an OpenStreetMap picker with zoom controls and a center pin; the pin reverse-geocodes into the address, postal code and apartment fields. **Enter address manually** opens the seven-field form, and the shopper can keep several addresses, switch between them with chips, edit the loaded one and delete it. The selected address is shown on the Profile row and pre-selected at checkout. New accounts start with none |
| Language | Every label, message, price, date and catalog field is English |
| Networking | `dio` → HTTPS JSON catalog; `Product.fromJson` with `(json['price'] as num).toDouble()` |
| Three UI states | Spinner → feed → error with a Retry button (plus empty state and cached-data banner) |
| Persistence | Theme preloaded before `runApp`, cart / wishlist / orders / reviews / payment cards / delivery addresses / profile (including the chosen avatar) saved as JSON in `shared_preferences`, guest choice remembered, catalog response cached for offline launches |
| Bonus | `flutter_secure_storage` session token, `gz://product/:id` deep link, debounced live search (350 ms), custom icon + splash |

## Project structure

```
lib/
├── core/
│   ├── config/          # API endpoints (overridable with --dart-define)
│   ├── router/          # GoRouter + route names + deep-link resolver
│   ├── theme/           # colours, typography, light/dark ThemeData
│   └── utils/           # ₸ price / date formatters + auth guard
├── models/              # Product, CartItem, Review, Order, PaymentCard, DeliveryAddress, UserProfile
├── providers/           # ChangeNotifier stores (state management)
├── screens/             # one folder per feature screen
├── services/            # catalog API, local storage, secure storage
└── widgets/             # shared UI (app bar, drawer, cards, state views)
api/
└── catalog.json         # the REST payload served over HTTPS
```

## Getting started

```bash
flutter pub get
flutter run                 # Android device / emulator
flutter test                # unit tests
flutter analyze             # lints
```

The catalog endpoint defaults to
`https://raw.githubusercontent.com/POTATOMEN228/FINAL/main/api/catalog.json`.
Point it anywhere else without touching code:

```bash
flutter run --dart-define=GZ_API_BASE=https://your-host.example/api
```

## State flow

```
ProductScreen ──add()──▶ CartProvider ──notifyListeners()──▶ GzAppBar badge
                                     ├──▶ GzDrawer counter
                                     └──▶ CheckoutScreen total
```

Every store persists itself through `LocalStorage` right after a mutation, so the
"kill the app and reopen" test passes: the cart, wishlist, orders, profile and theme
survive a cold start.

## Authentication and guest mode

The first launch — and every launch without an encrypted session — opens the welcome
gate before the router lets the rest of the app through:

<p align="center">
  <img src="docs/screens/auth.png" width="220" alt="Welcome: Sign In, Sign Up, Continue as Guest" />
  <img src="docs/screens/auth_sign_up.png" width="220" alt="Sign up form with a full name field" />
  <img src="docs/screens/auth_sign_in.png" width="220" alt="Sign in form" />
  <img src="docs/screens/auth_guest_guard.png" width="220" alt="Guest checkout guard" />
  <img src="docs/screens/auth_after_signin_checkout.png" width="220" alt="Checkout after signing in" />
</p>

```
main() ──read token──▶ AuthStatus
                         ├── signedIn  ──▶ Home
                         ├── guest     ──▶ Home (purchases gated)
                         └── signedOut ──▶ /welcome
```

- **Sign In / Sign Up** validate the form locally and write a demo token to
  `flutter_secure_storage` (Android Keystore / iOS Keychain). The status is resolved
  before `runApp()`, so a returning shopper never sees the gate flash.
- **Sign Up** collects a full name, resets the local account to the bundled default
  avatar and clears the cart, wishlist and purchase history, so a new account never
  inherits another shopper's data. An in-progress checkout keeps only the items the
  guest just chose.
- **Profile** shows the name chosen at sign-up. Signing out and back in with the same
  email keeps that name instead of replacing it with the email local part.
- **Profile photo:** the pen badge next to the avatar opens the Android photo picker /
  iOS photo library, copies the chosen image into the app documents directory and
  stores its path in the saved profile.
- **Continue as Guest** is persisted in `shared_preferences`; guests can browse,
  search, filter, favourite and fill the cart freely.
- **Buy now**, **Place order** and a direct `/checkout` link call `ensureSignedIn()`:
  the account sheet opens, and the original action continues once the shopper is
  authenticated.
- **Sign Out** lives in Profile → confirmation dialog → token and guest flag are
  cleared and the welcome gate returns immediately.

## Deep links

Registered in `AndroidManifest.xml` (and `Info.plist` on iOS):

```
narxoz://store/product/1
gz://product/1
https://gz.store/product/1
```

Test it on a connected device:

```bash
adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/2"
adb shell am start -a android.intent.action.VIEW -d "gz://product/2"
```

`resolveDeepLink()` in `lib/core/router/app_router.dart` maps the URI onto a `GoRouter`
location and pushes the product page.

## Design tokens

| Token | Value |
| --- | --- |
| Primary | `#4750A1` |
| Text | `#2C2E35` / `#6B627D` |
| Success (buy) | `#A7F432` |
| Sale / cart | `#FFA62B` |
| Danger | `#FF5C5C` |
| Background | `#F9FAFC` |
| Display font | Urbanist (brand, Latin) |
| Interface font | Manrope (English UI) |
