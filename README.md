# Kasim Coffee

Kasim Coffee is a Flutter app for ordering drinks on Android. You can customize a drink, save it to Favorites and collect stamps toward a free drink. Prices are in Kazakhstani tenge (₸).

[Download the Android APK](https://github.com/DevAmirK/kasim-coffee/releases/latest/download/KasimCoffee.apk)

## Screenshots and features

| Launch | Sign in | Menu |
| :---: | :---: | :---: |
| <img src="docs/screenshots/launch.gif" width="230" alt="Latte art zooms out to reveal the Kasim Coffee logo"> | <img src="docs/screenshots/sign-in.png" width="230" alt="Email and password sign-in form"> | <img src="docs/screenshots/menu.png" width="230" alt="Drink grid with search, category filters and starting prices"> |

Create an account with an email and password or sign in to an existing account. Search by drink name, filter by category or switch between grid and list views. If the menu fails to load, tap **Retry**.

| Favorites | Drink options | Cart |
| :---: | :---: | :---: |
| <img src="docs/screenshots/favorites.png" width="230" alt="Cappuccino saved to Favorites"> | <img src="docs/screenshots/cappuccino.png" width="230" alt="Medium cappuccino with oat milk and caramel selected"> | <img src="docs/screenshots/cart.png" width="230" alt="Cart showing the same drink and a subtotal of 1,600 ₸"> |

Tap the heart to save a drink. On the drink page, swipe through photos, leave a rating or share a link. The example above shows a 250 ml cappuccino with oat milk and caramel syrup. You can edit those choices in the cart or change the quantity before checkout.

| Order history | Profile | Dark mode |
| :---: | :---: | :---: |
| <img src="docs/screenshots/history.png" width="230" alt="Completed orders grouped by date with times and totals"> | <img src="docs/screenshots/profile.png" width="230" alt="Rewards card with one of ten stamps filled"> | <img src="docs/screenshots/dark-mode.png" width="230" alt="Profile and rewards card in the dark theme"> |

Open **Profile** to review past orders and track rewards. Ten stamps earn a free drink. **My notes** stores personal notes, and **Photo Diary** lets you take a photo or choose one from your gallery and attach a location. Switch themes in **Settings**.

## Running the app

Use Flutter with Dart `^3.13.2` and an Android device or emulator. From the project root, run

```sh
flutter pub get
flutter run
```

The app uses the project's Supabase configuration by default. Sign-in and menu loading require an internet connection. Run `flutter analyze` and `flutter test` to check the code and run the test suite.

To test a product link, open `narxoz://store/product/latte` on Android. If you are signed out, the app waits until you sign in and the menu loads before opening the latte.

## Data and storage

Supabase Auth handles sign-in. The app fetches the menu through the Supabase REST API and loads photos from the public `drinks` bucket. The database calculates order totals and loyalty discounts. Row-level security restricts access to each account's orders.

Orders and stamps follow your account across reinstalls. The device stores the theme, last email, display names, notes and diary photos locally. The app saves favorites and ratings to your account. The cart stays in memory for the current session.

To use a separate Supabase project, apply the [database migrations](supabase/migrations), upload [the drink photos](assets/drinks) to a public `drinks` bucket and update the catalog seed URLs. Pass `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` to Flutter with `--dart-define`.

## Dependencies

[pubspec.yaml](pubspec.yaml) lists the version constraints.

| Purpose | Packages |
| --- | --- |
| Interface and icons | `flutter`, `cupertino_icons` |
| State management and value comparison | `flutter_bloc`, `provider`, `equatable` |
| Authentication and API requests | `supabase_flutter`, `http` |
| Session storage and preferences | `flutter_secure_storage`, `shared_preferences` |
| Photos, local files, location and permissions | `image_picker`, `path_provider`, `geolocator`, `permission_handler` |
| Product links | `app_links` |
| Tests, linting and splash screen setup | `flutter_test`, `flutter_lints`, `flutter_native_splash` |
