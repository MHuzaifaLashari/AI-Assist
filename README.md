# DataFlow WhatsApp Automation

Local Flask application for importing business records, evaluating changes and managing WhatsApp template delivery. The initial mode simulates delivery. No credentials are bundled. Use the samples only in a dedicated simulation database.

## Windows 11 quick start

Open PowerShell in VS Code. The prepared workspace has a local Python 3.12 environment. On a clean machine install uv or Python 3.12 with the py launcher first. The first clean setup needs internet access for dependencies. Select .venv\Scripts\python.exe as the VS Code interpreter.

```powershell
Set-Location 'D:\Whatsapp\DataFlow_WhatsApp_Automation'
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\start.ps1
```

The script installs missing environment dependencies on first creation, creates .env with a random signing key if absent, runs migrations, prompts for an admin password twice on first use (12 characters minimum), then serves http://127.0.0.1:5000 via Waitress. Password input is hidden. Sign in as **admin**. Stop with Ctrl+C and run the same script to restart. If you extracted the archive elsewhere, adjust the folder path.

### Phase 1 and manual setup

For a clean folder with Python 3.12 installed, run the following commands instead of the launcher.

```powershell
Set-Location 'D:\Whatsapp\DataFlow_WhatsApp_Automation'
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-lock.txt
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\init_db.ps1
.\.venv\Scripts\python.exe run.py
```

In a second terminal in the same directory, check the database and application.

```powershell
Invoke-RestMethod http://127.0.0.1:5000/health
.\.venv\Scripts\python.exe -m flask --app run db check
.\.venv\Scripts\python.exe -m pytest -q
```

Health should return ok. The migration creates 19 application tables and Alembic's revision table. The tests use isolated SQLite databases, mocked Meta requests and a loopback HTTP server. To add users, run the following commands and enter passwords when prompted.

```powershell
.\.venv\Scripts\python.exe -m flask --app run create-user reviewer --role operator
.\.venv\Scripts\python.exe -m flask --app run create-user analyst --role viewer
```

Admins manage mappings, rules and settings. Operators import, update customer consent and decide approvals. Viewers can read and export data, including personal information. Assign these roles only to trusted people.

## Folder guide

| Path | Purpose |
|---|---|
| run.py, config.py | Local server and environment configuration |
| start.ps1, init_db.ps1 | Launcher, initial database and account setup |
| requirements.txt, requirements-lock.txt | Direct dependencies and tested Windows dependency versions |
| .env.example, .gitignore | Configuration names and local file exclusions |
| app/__init__.py | Flask factory, CSRF, migrations and health check |
| app/models/__init__.py | All ORM tables, foreign keys, indexes, timestamps and version counters |
| migrations/versions/ | Full versioned schema with upgrade and downgrade functions |
| schema.sql | Generated SQLite schema for reference. Apply migrations for initialization |
| app/routes/__init__.py | Authentication, roles, audit, dashboard and error handling |
| app/routes/workflow.py | Upload, column mapping, preview and commit |
| app/routes/management.py | Lists, filters, CSV exports, approval actions, mapping and rule editors |
| app/services/data_validation.py, etl_engine.py | Standardization, validation, original storage and transactional loading |
| app/services/event_engine.py | Inventory, customer and order updates and transition events |
| app/services/automation_engine.py | Conditions, opt-in, recipient snapshots and dispatch claims |
| app/services/whatsapp_service.py | Meta verification, requests, signed callbacks and status reconciliation |
| app/services/reporting_service.py | Metrics and seven-day dashboard series |
| app/templates/, app/static/ | Jinja screens, styling, local Bootstrap 5.3.3 and Chart.js 4.4.7 |
| instance/ | Default SQLite database, created locally |
| uploads/, reports/ | Reserved directories. Originals are stored in the database and exports returned to your browser |
| samples/, tests/ | CSV and XLSX fixtures and pytest checks |

## Offline walkthrough

1. Leave LIVE_SEND=0. Under Import data select inventory and upload samples/inventory.xlsx. Inspect the detected columns, validate, then load. Repeat with customers.csv using the customers dataset.
2. In Templates create an active ORDER_PLACED mapping called order_confirmation, language en_US. Use the sample text below and enter **name,number,amount** as variable sources. Test with sample data, then save. With no Meta credentials the approval flag remains false. Local simulation still works.
3. In Automation rules choose ORDER_PLACED, the matching template and recipient **owner**. Leave conditions as {}. Check Enabled and Require approval. Save before uploading orders.
4. Import orders.csv as orders. Review Pending approvals. Only Sam qualifies. Approve and check Message logs for simulated. Reimport identical orders to confirm no new event. Rejected approvals stay in Execution history.
5. For automatic mode create a second mapping for ORDER_DISPATCHED with variables **name,number**. Enable its owner rule and clear Require approval. Import dispatched.xlsx as orders to see the automatic simulation.
6. To exercise inventory broadcasts, configure an active NEW_INVENTORY mapping with **name,quantity,price** and recipient **all** before importing a new product code. A condition such as {"category":"Office"} restricts matching inventory. You may also specify a single opted-in phone. Events are evaluated on creation and are never replayed by editing rules.
7. Reports provides CSV downloads. Browse raw rows from Raw data, review ETL history and open Errors for rejected row IDs. Correct the source and upload a fresh copy. Exports prefix spreadsheet formula characters with an apostrophe.

Example simulation bodies

```text
Hello {{1}}, your order {{2}} has been placed. Total amount {{3}}.
Hello {{1}}, your order {{2}} has been dispatched.
New inventory available! Product {{1}}, quantity {{2}}, price {{3}}.
```

## WhatsApp review after import

Leave Open WhatsApp send options after import checked to review eligible messages from that file. Approve or reject each one, or choose Review later. Return using ETL history ? Messages. Automatic rules still run on commit.

## Import contract

Use UTF-8 comma-separated files or one-sheet XLSX with a unique header row and literal values. Keep phone numbers and identifiers as text in Excel. Maximum request 12 MiB including form overhead, 100 columns, 100,000 rows, 64 MB expanded XLSX. CSV records are batched and Excel uses read-only iteration. Original bytes and parsed rows are preserved for successful uploads. Malformed files fail as a unit. Preview validates all records and displays the first 100. Revalidate after mapping changes.

- Inventory uses code, name, quantity and price. Category and supplier default to blank. Code is uppercased. Quantities are whole numbers. Prices and amounts are nonnegative numbers with up to two decimal places. Existing products emit updates only on changes. Stock increases trigger restock. Low stock triggers on entering the positive low range, default 1–5. Zero triggers out of stock.
- Customers use international phone with +, name, consent (yes/no), consent_time in ISO format, email and status (active/inactive). Email and status are optional. An affirmative opt-in requires a past timestamp. Times without offsets are UTC. Import no to revoke. These are full record updates. Maintain real opt-in evidence outside the import and use current data. A phone number alone never establishes consent.
- Orders use number, phone, name, code, quantity, amount, status and order_date (YYYY-MM-DD). Import products first. Unknown customers start without consent. One product line per order number is supported. Existing order ownership cannot change by import. Accepted statuses are placed, confirmed, dispatched, out for delivery, delivered and cancelled. First observation emits the supplied status. Subsequent events require a change. Import snapshots chronologically, as the app cannot detect stale source files.
- First valid occurrence per key wins within each file. Later duplicates are skipped and listed alongside errors. Valid unchanged rows count as processed. A job with no valid rows fails. Unexpected load failures roll back business data, events and queue records together and retain raw data and a failed job. Delivery begins after commit.
- One rule per event type. Conditions compare exact normalized event values as strings with AND semantics. Use an empty object to match all. Order rules target only the order owner. Events show scheduling outcomes. Execution history shows per-recipient decisions and results. Logs can filter by creation date in UTC, event type, exact recipient and status. Sent counts require a sent, delivered or read receipt. Read contributes to delivered.

## Twilio WhatsApp

Sign in as admin and open [WhatsApp configuration](http://127.0.0.1:5000/config). Keep LIVE_SEND=0 while editing. Select Twilio, paste the AC Account SID and Auth Token from your Twilio dashboard and confirm the sender shown in your console. Credentials are saved in .env on this machine. Restrict file permissions and keep the token private. Leave the credential inputs empty to retain saved values. Save, then use Test saved connection. This reads the account without sending a message.

For a Sandbox test, join from your own phone using the code displayed in the [Twilio Sandbox](https://www.twilio.com/docs/whatsapp/sandbox). Use whatsapp:+ followed by country code and number in the joined phone field. Keep Sandbox checked. After verifying the connection, review any enabled rules before enabling LIVE_SEND=1 and restarting. Within 24 hours of joining, confirm ownership and consent and click Send Sandbox test for one real free-form test. This action appears in Audit trail. Check Twilio messaging logs for delivery. Charges may apply. Set LIVE_SEND=0 and restart to resume simulation.

For production use a registered WhatsApp sender, turn off Sandbox in simulation, and save an active template with a lowercase mapping name, Twilio HX Content SID, exact Content language, exact approved twilio/text body and ordered variable sources. DataFlow fetches the Content resource and WhatsApp approval before live automation. Shared sandbox templates without a verifiable Content SID cannot be used for automated sends. Business rules and consent checks apply to all automated and manually approved notifications. Recreate events after changing providers. To return to Meta, set WHATSAPP_PROVIDER=meta in .env and restart.

For receipts expose only /webhooks/twilio/status over public HTTPS and save its exact public URL under Optional status callback. The app includes StatusCallback with each template submission and verifies Twilio signatures. Without a callback, successful API submissions remain accepted. Reference [Twilio Content API](https://www.twilio.com/docs/content/content-api-resources).

## Meta Cloud API configuration

1. Start in simulation. Use a separate fresh database for live operation. In .env set DATABASE_URL=sqlite:///live.db and run the launcher to initialize it. Never import the sample customers into a live database.
2. In your Meta developer app configure WhatsApp, select the business account and sending number, and obtain credentials authorized to read templates and send messages. Set WABA_ID, PHONE_NUMBER_ID, META_TOKEN, APP_SECRET, VERIFY_TOKEN and GRAPH_VERSION in .env. Use the supported version shown in your app including the v prefix. VERIFY_TOKEN is a random shared webhook verification value of your choice. APP_SECRET is the Meta app secret. Restrict access to .env and database backups. Avoid logging authorization headers or webhook verification query strings.
3. Restart. WhatsApp configuration shows which settings exist. Create and obtain approval for the template in WhatsApp Manager. Copy the exact name, language, body and positional variable order. Only a single BODY component with sequential numbered text parameters is supported. Named parameters, media, headers, footers and buttons are unsupported. Save to verify against Meta. Saving with credentials can contact Meta for metadata even in simulation. Live dispatch requires recorded approval and a fresh matching APPROVED response.
4. Publish only /webhook via a trusted HTTPS reverse proxy. Configure its public URL and VERIFY_TOKEN in Meta and subscribe to the messages field for the business account. Keep administration on loopback. GET handles the challenge. POST checks the HMAC signature over the raw body, account and phone number IDs. Receipts are deduplicated and reconciled with the Meta message ID.
5. Use a controlled opted-in test recipient and manual approval first. Set LIVE_SEND=1 and restart only when ready. Create new events after switching modes. Automatic rules may contact every matching opted-in customer on import. Live use may incur charges. Check the account's current terms before enabling it.

References include [Meta template lookup](https://developers.facebook.com/docs/graph-api/reference/whats-app-business-account/message_templates) and [Meta text template request](https://www.postman.com/meta/whatsapp-business-platform/request/o65u5m5/send-message-template-text).

## Operations and limitations

The default deployment is a single local server. Keep it on loopback. Back up the instance database while stopped and protect raw customer data under your retention policy. To migrate an existing installation, back up first and run init_db.ps1. For PostgreSQL install psycopg[binary], configure a postgresql+psycopg URL in DATABASE_URL and run migrations on an empty database. Validate your deployment separately. This does not transfer existing SQLite rows.

Delivery runs synchronously after commit. Use small batches for live traffic. After an interruption, resume queued or approved work with the following command. It can send real messages in live mode.

```powershell
.\.venv\Scripts\python.exe -m flask --app run drain
```

Each event and recipient has one approval and one dispatch log. Rate limits retry up to three total attempts. Logs keep the attempt count and sanitized final HTTP status, message ID or error code. An accepted response awaits webhook confirmation. Timeouts and uncertain responses are marked unknown. Investigate sending or unknown states with Meta before any manual intervention. Crashes after claiming work can leave a sending record. The app deliberately avoids automatic replay of uncertain sends. For larger deployments plan a background worker, rate limiting, monitoring, tested recovery, TLS and independent security review.
## Automatic WhatsApp alerts

Open /change-alerts as an admin. The Windows launcher and run.py install SQLite triggers on products and orders and start one background sender. ALERT_TO initializes the recipient on first setup only. Saving the four rules binds them to the current Twilio sandbox test number. Disable unwanted rules before importing data. A committed insert or actual business-field update creates one request per row per enabled operation. Changes to order_items alone are excluded. The worker attempts one message every three seconds plus network time. Pending rows persist across restarts. Check Twilio logs for delivery and for interrupted or unknown submissions before manually resending. Free-text alerts require an active sandbox conversation. No automatic retry of uncertain sends.

### Optional SQL Server source

1. Match the source table and column names in sqlserver_alerts.sql to your SQL Server schema. Use a stable unique id on each table. Execute the script once in the source database using SSMS. The script creates a queue and two triggers. It does not copy old data.
2. Use a dedicated Windows login with SELECT and UPDATE on dbo.DataFlowChanges. Configure one DataFlow reader per source queue. In the local .env file set ALERT_SQLSERVER to an ODBC connection string for an installed driver, for example
   ALERT_SQLSERVER='DRIVER={ODBC Driver 18 for SQL Server};SERVER=SERVERNAME;DATABASE=DBNAME;Trusted_Connection=yes;Encrypt=yes;TrustServerCertificate=no'
3. Restart DataFlow. Check /change-alerts for Connected. Alerts from SQL Server share the same four switches. The connector reads the queue only and does not synchronize inventory or order records to SQLite. Do not mirror the same writes into both databases if duplicate alerts are unwanted.
