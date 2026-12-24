from app import create_app

app = create_app()
if __name__ == "__main__":
    from waitress import serve

    from app.services.change_alerts import start
    start(app)
    print("DataFlow running at http://127.0.0.1:5000", flush=True)
    serve(app, host="127.0.0.1", port=5000)
