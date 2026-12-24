import ctypes
import os
import secrets
import sys
import tempfile
import threading
import traceback
from pathlib import Path

from dotenv import dotenv_values, set_key
from flask import abort, flash, g, redirect, render_template, request, session
from werkzeug.security import generate_password_hash

from app import create_app
from app.models import User, db
from app.services import change_alerts, twilio_service

test = "--self-test" in sys.argv
home = (
    Path(tempfile.mkdtemp(prefix="AssistCheck-"))
    if test
    else Path(os.environ["LOCALAPPDATA"]) / "AI Assist" / "Data"
)
env = home / ".env"


def build():
    home.mkdir(parents=True, exist_ok=True)
    os.environ["AI_ASSIST_DESKTOP"] = "1"
    if not env.exists():
        with env.open("x", encoding="utf8") as f:
            f.write(
                "SECRET_KEY="
                + secrets.token_hex(32)
                + "\nWHATSAPP_PROVIDER=twilio\nLIVE_SEND=0\n"
            )
    for key, value in dotenv_values(env).items():
        if value is not None and (
            key.startswith(("TWILIO_", "ALERT_"))
            or key in ("WHATSAPP_PROVIDER", "LIVE_SEND", "SECRET_KEY")
        ):
            os.environ[key] = value
    app = create_app(
        dict(
            DESKTOP=True,
            ENV_FILE=env,
            SQLALCHEMY_DATABASE_URI="sqlite:///" + (home / "dataflow.db").as_posix(),
            SESSION_COOKIE_NAME="assist_" + secrets.token_hex(8),
        )
    )
    with app.app_context():
        db.create_all()
    login = app.view_functions["login"]
    guard = threading.Lock()

    def first_run():
        with guard:
            if User.query.first():
                return login()
            if request.method == "POST":
                name = request.form.get("username", "").strip()
                password = request.form.get("password", "")
                if (
                    not 1 <= len(name) <= 64
                    or len(password) < 12
                    or password != request.form.get("confirm")
                ):
                    flash(
                        "Enter a username and matching passwords of at least 12 characters."
                    )
                else:
                    user = User(
                        username=name,
                        password_hash=generate_password_hash(password),
                        role="admin",
                    )
                    db.session.add(user)
                    db.session.commit()
                    session.clear()
                    session["uid"] = user.id
                    return redirect("/")
            return render_template(
                "login.html", creating=True, title="Set up AI Assist"
            )

    app.view_functions["login"] = first_run

    @app.post("/desktop/live")
    def desktop_live():
        if g.user.role != "admin":
            abort(403)
        enabled = request.form.get("mode") == "on"
        cfg = app.config
        if enabled and not (
            cfg["WHATSAPP_PROVIDER"] == "twilio"
            and cfg["TWILIO_SANDBOX"]
            and cfg["TWILIO_TEST_TO"]
            and request.form.get("consent") == "on"
            and twilio_service.permitted(
                cfg["TWILIO_TEST_TO"].removeprefix("whatsapp:")
            )
            and twilio_service.connected()
        ):
            flash(
                "Check Twilio credentials, sandbox and joined recipient before enabling."
            )
            return redirect("/config")
        set_key(str(env), "LIVE_SEND", "1" if enabled else "0")
        cfg["LIVE_SEND"] = enabled
        flash("Live sending enabled." if enabled else "Sending paused.")
        return redirect("/config")

    return app


def run():
    import webview
    from waitress import create_server

    app = build()
    if test:
        app.config.update(WTF_CSRF_ENABLED=False, LIVE_SEND=False)
        with app.app_context():
            change_alerts.install("")
        c = app.test_client()
        assert "Create your administrator" in c.get("/login").text
        pw = secrets.token_hex(16)
        r = c.post("/login", data=dict(username="admin", password=pw, confirm=pw))
        assert r.status_code == 302
        for path in (
            "/",
            "/config",
            "/orders",
            "/inventory",
            "/change-alerts",
            "/static/assist.svg",
        ):
            assert c.get(path).status_code == 200, path
        assert (
            c.post("/desktop/live", data={"mode": "on"}).status_code == 302
            and not app.config["LIVE_SEND"]
        )
        return
    key = secrets.token_urlsafe(32)
    original = app.wsgi_app
    from werkzeug.wrappers import Request, Response

    @Request.application
    def private(req):
        if req.path == "/start/" + key:
            response = Response(
                status=302,
                headers={"Location": "/login", "Referrer-Policy": "no-referrer"},
            )
            response.set_cookie("assist_window", key, httponly=True, samesite="Strict")
            return response
        if req.cookies.get("assist_window") != key:
            return Response(status=403)
        return Response.from_app(original, req.environ)

    server = create_server(private, host="127.0.0.1", port=0)
    change_alerts.start(app)
    threading.Thread(target=server.run, daemon=True).start()
    window = webview.create_window(
        "AI Assist",
        f"http://127.0.0.1:{server.effective_port}/start/{key}",
        width=1200,
        height=810,
        min_size=(780, 600),
        background_color="#102339",
    )
    webview.start(
        gui="edgechromium", private_mode=False, storage_path=str(home / "WebView")
    )
    server.close()


if __name__ == "__main__":
    import multiprocessing

    multiprocessing.freeze_support()
    try:
        if not test:
            mutex = ctypes.windll.kernel32.CreateMutexW(
                None, False, "Local\\DataFlowAIAssistDesktop"
            )
            if ctypes.windll.kernel32.GetLastError() == 183:
                ctypes.windll.user32.MessageBoxW(
                    0, "AI Assist is already running.", "AI Assist", 64
                )
                sys.exit()
        run()
    except Exception:
        home.mkdir(parents=True, exist_ok=True)
        (home / "startup.log").write_text(traceback.format_exc(), encoding="utf8")
        if not test:
            ctypes.windll.user32.MessageBoxW(
                0,
                "Check Microsoft Edge WebView2 and see " + str(home / "startup.log"),
                "AI Assist",
                16,
            )
        sys.exit(1)
