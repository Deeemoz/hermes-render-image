"""Keeps the Telegram webhook registered. Runs beside the Hermes gateway.
Every INTERVAL seconds: getWebhookInfo; if the URL is not the expected one, setWebhook."""
import json, os, sys, time, urllib.parse, urllib.request

TOKEN = os.environ.get("TELEGRAM_BOT_TOKEN", "")
URL = os.environ.get("TELEGRAM_WEBHOOK_URL", "")
SECRET = os.environ.get("TELEGRAM_WEBHOOK_SECRET", "")
INTERVAL = int(os.environ.get("WEBHOOK_GUARD_INTERVAL", "15"))


def call(method, **params):
    data = urllib.parse.urlencode(params).encode()
    req = urllib.request.Request(f"https://api.telegram.org/bot{TOKEN}/{method}", data=data)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def log(msg):
    print(f"[webhook-guard] {msg}", flush=True)


if not (TOKEN and URL):
    log("TELEGRAM_BOT_TOKEN or TELEGRAM_WEBHOOK_URL missing, guard not running")
    sys.exit(0)

log(f"started, expecting webhook {URL}")
while True:
    try:
        info = call("getWebhookInfo").get("result", {})
        if info.get("url") != URL:
            params = {"url": URL, "allowed_updates": json.dumps(["message", "edited_message", "callback_query"]),
                      "drop_pending_updates": "false"}
            if SECRET:
                params["secret_token"] = SECRET
            res = call("setWebhook", **params)
            log(f"webhook was '{info.get('url', '')}', setWebhook ok={res.get('ok')}")
    except Exception as e:  # keep looping on any error
        log(f"error: {type(e).__name__}")
    time.sleep(INTERVAL)
