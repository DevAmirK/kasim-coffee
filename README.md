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

## Catalog

The default API is https://kasim-coffee.onrender.com/products.
Render deploys changes in api/ automatically. For local development run
`docker compose up -d` and `flutter run --dart-define=API_URL=http://localhost:8080`.
Use 10.0.2.2 instead of localhost on the Android emulator.
