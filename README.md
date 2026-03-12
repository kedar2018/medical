# medical_web_flutter

Flutter Web app for a B2B medical ordering system (wholesaler / retailer / delivery). Uses PostgREST behind `/medical/api`; AI search lives at `/medical_openai`.

## Setup

```bash
flutter pub get
flutter run -d chrome
```

Build for deployment under `/medical/`:

```bash
flutter build web --release --base-href /medical/
```

## API Base URL

- Primary (products/orders): web uses relative `/medical/api`; mobile/desktop default `http://134.199.178.17/medical/api`.
- AI search: web uses relative `/medical_openai`; mobile/desktop default `http://134.199.178.17/medical_openai`.

Override at build/run time with:

```bash
# Primary API
flutter run --dart-define=API_BASE_URL=http://134.199.178.17/medical/api
flutter build apk --debug --dart-define=API_BASE_URL=http://134.199.178.17/medical/api

# AI Search API (optional)
flutter run --dart-define=OPENAI_API_BASE_URL=http://134.199.178.17/medical_openai
flutter build apk --debug --dart-define=OPENAI_API_BASE_URL=http://134.199.178.17/medical_openai
```

## User Roles

- `wholesaler`
  - Product management (create/edit/delete)
  - Inventory management
  - Users page access
  - Order status updates (`accepted`, `dispatched`, `delivered`, `cancelled`)
  - Retailer popup advertisement config

- `retailer`
  - Product browsing
  - Cart and order creation
  - Must choose delivery date (after today)
  - After order submit, redirected to payment page:
    - `COD` (cash on delivery)
    - `Razorpay` (redirect to checkout URL from backend)

- `delivery`
  - Can access only orders pages after login
  - Can open order details and mark order as `delivered`
  - Sees payment method/status, including COD cash-collection note

## Features Added

- Delivery date selection at order submit
- Delivery role routing restrictions
- Delivery workflow for `Mark as Delivered`
- Payment step after order submit (COD or Razorpay)
- Order/payment metadata shown in order list/details
- Compatibility payload for mixed DB schemas:
  - sends `qty` and `quantity`
  - sends `price` and `unit_price`

## Demo Delivery User

Use:

```bash
psql -d medical123 -f sql/demo_delivery_user.sql
```

Default demo login:

- `delivery@demo.com` / `demo123`

## CORS (Nginx snippet)

```nginx
location /medical/api/ {
  add_header Access-Control-Allow-Origin *;
  add_header Access-Control-Allow-Headers "authorization,content-type,prefer,range,accept,origin";
  add_header Access-Control-Allow-Methods "GET,POST,PATCH,DELETE,OPTIONS";
  if ($request_method = OPTIONS) { return 204; }
}
```

## Notes

- Session is persisted in browser local storage via `shared_preferences`.
- Material 3 responsive layout with NavigationRail (desktop) and Drawer (small screens).
# medical
