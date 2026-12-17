# Kasim Coffee

Kasim Coffee is a Flutter coffee shop app for browsing drinks, choosing sizes, milk and syrups, saving favorites, rating drinks, placing orders, and collecting loyalty stamps.

## Theme

The app uses a bright yellow and graphite palette, white cards, soft backgrounds, rounded corners, and large drink photos. Yellow highlights the main actions, with graphite text for readability.

- Primary yellow: `#F9E532`
- Soft yellow: `#FFF4A8`
- Graphite: `#222222`
- Secondary text: `#444444`
- White: `#FFFFFF`
- Background: `#F5F5F2`
- Borders: `#E6E6E2`

## Android

[Install Kasim Coffee](https://github.com/DevAmirK/kasim-coffee/releases/latest/download/KasimCoffee.apk).
Push to main to test, sign and publish the next build. Release builds
check GitHub at launch. Android asks for installation confirmation.

## Accounts and storage

Register with an email and password. This classroom project accepts unverified email addresses. Use a unique password. Users of build 102 need to register once because the old profile was local. Sign in again after reinstalling to recover orders and stamps.

Supabase Auth persists the session in flutter_secure_storage. The device stores the theme, last email, and account-specific display names and notes in SharedPreferences. Reinstalling clears local data. Favorites, ratings and the current cart are in memory.

## Catalog and orders

The Flutter client requests products through the Supabase REST API using http. MenuScreen displays progress, products, or a retry button. Product.fromJson accepts integer and fractional prices. Each gallery loads from the public drinks bucket.

The migration in supabase/migrations creates products and orders, seeds the catalog and enforces row-level security. The database calculates prices and loyalty discounts from the selected options. Profile shows order history. Resetting rewards preserves past orders.

The original api/products.json and assets/drinks files are import sources excluded from the APK. A new deployment needs a public drinks bucket with these files, updated seed URLs and the matching SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY compile-time values. Only the publishable client key belongs in the app.

## Product links

Open `narxoz://store/product/latte` from an external app that supports custom URL schemes. Kasim Coffee keeps the requested product until sign-in and catalog loading succeed. The share action on a drink generates its link. Search filters the menu after a 250 ms pause.

## Development

Run `flutter pub get`, `flutter analyze` and `flutter test`. The repository includes tests for storage, theme restoration, authentication storage, receipts, cart state and drink options.
