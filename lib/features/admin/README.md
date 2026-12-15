# Admin feature

The staff dashboard is available from **Staff sign in** on the customer login
screen. Staff accounts must use Supabase Auth and have the server-controlled
`app_metadata.role = admin` claim. The dashboard reads and updates customer
orders and the cloud menu through Supabase; row-level security enforces staff
permissions.

See the project README for the SQL needed to assign the admin claim. The first
staff sign-in seeds the cloud menu if it is empty.
