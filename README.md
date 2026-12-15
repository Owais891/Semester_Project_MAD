# CRUST FOOD

CRUST FOOD is a Flutter food ordering application. It includes a customer-facing menu, product galleries, favorites, cart, checkout, order history, and a staff dashboard. Supabase Auth and the app's customer data are connected to Supabase. Payment processing is not connected.

## Phase 1: project foundation

The customer ordering flow uses Supabase for menu, cart, favorites, profile, saved address, and order data. Staff can review orders, update their status, change menu prices, and remove items. Checkout records the order in Supabase; payment processing is not connected.

## Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`
- Android Studio or Xcode for building on a device or simulator

## Create the project from an empty directory

From the project directory, run:

```powershell
flutter create --org com.crustfood --project-name crust_food .
```

Then fetch packages and run the app with your Supabase project settings:

```powershell
flutter pub get
flutter run `
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

Get the Project URL and publishable key from **Supabase Dashboard > Project Settings > API**. Supabase email/password authentication must be enabled for customer sign-in and sign-up. If email confirmation is enabled, new customers must confirm their email before signing in.

Before launching the app, open the Supabase SQL Editor and run [`supabase/schema.sql`](supabase/schema.sql). It creates the tables, row-level security policies, and table grants required by PostgREST. Re-run it on an existing project to apply the missing grants and refresh the policies.

For menu access alone, [`supabase/menu_admin_permissions.sql`](supabase/menu_admin_permissions.sql) can be run after the schema. It lets everyone read active menu items and restricts menu writes to accounts with the admin role.

Staff must sign in with a Supabase user whose `app_metadata.role` is `admin`. After creating that user, assign the server-controlled claim in the SQL Editor (replace the email):

```sql
update auth.users
set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
  || '{"role":"admin"}'::jsonb
where email = 'staff@example.com';
```

Have that user sign out and back in after changing the claim so the refreshed access token includes the staff role. Do not assign the role through user-editable metadata or from the Flutter client.

The first staff sign-in seeds the cloud menu if the `menu_items` table is empty. Customer carts and favorites can still be saved before this happens.

## Source layout

```text
lib/
  app/                 App root and top-level composition
  core/
    auth/               Customer and staff Supabase authentication
    routing/            Route names and navigation configuration
    supabase/           Supabase client initialization
    theme/              Shared colors and Material 3 theme
  features/
    home/presentation/  Current customer landing screen
    authentication/     Planned customer authentication feature
    products/           Planned catalog and product details
    cart/               Planned cart feature
    checkout/           Planned checkout feature
    orders/             Planned order history and tracking
    admin/              Staff sign-in, dashboard, and in-session shared data
  main.dart             Flutter entry point and ProviderScope
```

Each feature can grow into `data/`, `domain/`, and `presentation/` layers as its behavior is implemented. Shared infrastructure belongs in `core/`; feature-specific rules and data stay inside the owning feature.

## Current setup

- App identifier: `com.crustfood.crust_food`
- State management: Riverpod
- Navigation: GoRouter
- Supabase Auth is configured at launch; the app requires its URL and publishable key as Dart defines.
- Firebase, maps, and payment providers are not connected.

Staff sign-in uses Supabase Auth, and staff-only database writes require the server-controlled admin role claim described above.

## Configuration

See `.env.example` for the Supabase define names. Supply values with `--dart-define` as shown above; Flutter embeds these client settings in the app. A Supabase publishable key (or legacy anon key) is intended for clients, but never include a `service_role` key or other server secret in the app. The schema enables Row Level Security and grants each role only the table operations its policies permit.

## Next phases

Next, add payment integration and deployment configuration.
