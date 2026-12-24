import os
import secrets

from dotenv import load_dotenv

if not os.getenv("AI_ASSIST_DESKTOP"):
    load_dotenv()


class Config:
    SECRET_KEY = os.getenv("SECRET_KEY") or secrets.token_hex(32)
    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL", "sqlite:///dataflow.db")
    MAX_CONTENT_LENGTH = 12 * 1024 * 1024
    SESSION_COOKIE_SAMESITE = "Lax"
    SESSION_COOKIE_HTTPONLY = True
    PERMANENT_SESSION_LIFETIME = 28800
    LIVE_SEND = os.getenv("LIVE_SEND") == "1"
    WHATSAPP_PROVIDER = os.getenv("WHATSAPP_PROVIDER", "meta").strip().lower()
    TWILIO_ACCOUNT_SID = os.getenv("TWILIO_ACCOUNT_SID", "")
    TWILIO_AUTH_TOKEN = os.getenv("TWILIO_AUTH_TOKEN", "")
    TWILIO_WHATSAPP_FROM = os.getenv("TWILIO_WHATSAPP_FROM", "whatsapp:+14155238886")
    TWILIO_TEST_TO = os.getenv("TWILIO_TEST_TO", "")
    TWILIO_SANDBOX = os.getenv("TWILIO_SANDBOX", "true").lower() not in ("false", "0")
    TWILIO_STATUS_CALLBACK = os.getenv("TWILIO_STATUS_CALLBACK", "")
    GRAPH_VERSION = os.getenv("GRAPH_VERSION")
    PHONE_NUMBER_ID = os.getenv("PHONE_NUMBER_ID")
    WABA_ID = os.getenv("WABA_ID")
    META_TOKEN = os.getenv("META_TOKEN")
    APP_SECRET = os.getenv("APP_SECRET")
    VERIFY_TOKEN = os.getenv("VERIFY_TOKEN")
    ALERT_TO = os.getenv("ALERT_TO", "")
    ALERT_SQLSERVER = os.getenv("ALERT_SQLSERVER", "")
    # Set +92... for a second automatic recipient, blank to disable, or ui for Change Alerts.
    ALERT_SECOND_TO = os.getenv("ALERT_SECOND_TO", "ui").strip()
