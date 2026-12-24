"""Check Twilio by default. Use --send for one authorized sandbox test."""
import argparse

from app.services import twilio_service as tw
from run import app


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--send", action="store_true")
    args = parser.parse_args()
    cfg = app.config
    with app.app_context():
        if not tw.connected():
            raise SystemExit("Check Twilio credentials and network.")
        if not args.send:
            print("Connected. No message sent.")
            return
        target = cfg["TWILIO_TEST_TO"]
        if not (cfg["LIVE_SEND"] and cfg["WHATSAPP_PROVIDER"] == "twilio"
                and cfg["TWILIO_SANDBOX"]
                and tw.permitted(target.removeprefix("whatsapp:"))):
            raise SystemExit("Check live mode and Twilio sandbox settings.")
        try:
            result = tw.api("POST", "/Messages.json", data={
                "From": cfg["TWILIO_WHATSAPP_FROM"], "To": target,
                "Body": "Hello! DataFlow WhatsApp Automation is connected.",
            })
            data = result.json()
        except (tw.requests.RequestException, ValueError):
            raise SystemExit("Unknown result. Check Twilio logs before retrying.")
        if result.status_code != 201:
            raise SystemExit(f"Twilio HTTP {result.status_code}, code {data.get('code')}")
        print(data["status"], data["sid"])


if __name__ == "__main__":
    main()
