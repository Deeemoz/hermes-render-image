# Thin layer over the official Hermes Agent image.
# 1) Verify python-telegram-bot is importable in the sealed runtime venv
#    (the published image already bakes the [messaging] extra; the venv has no
#    pip, so if it is ever missing we install it with the image's own pm-staged uv).
# 2) Write a model config: without it the gateway defaults to
#    anthropic/claude-opus-4.6 and every reply dies with "Gemini returned HTTP 404".
FROM nousresearch/hermes-agent:v0.23.6

USER root

RUN set -eu; \
    if /opt/hermes/.venv/bin/python -c 'import telegram' >/dev/null 2>&1; then \
      echo "PTB already present:"; /opt/hermes/.venv/bin/python -c 'import telegram; print(telegram.__version__)'; \
    else \
      echo "PTB missing, installing with pm-staged uv"; \
      UV="$(python3 -c 'from pm import installed_package; print(installed_package("uv").binary)')"; \
      "$UV" pip install --python /opt/hermes/.venv/bin/python --no-cache "python-telegram-bot[webhooks]==22.8"; \
      /opt/hermes/.venv/bin/python -c 'import telegram; print("PTB", telegram.__version__)'; \
    fi

RUN set -eu; \
    mkdir -p /opt/data/.hermes; \
    printf '%s\n' \
      'model:' \
      '  default: gemini-3.5-flash-lite' \
      '  provider: gemini' \
      '  base_url: https://generativelanguage.googleapis.com/v1beta' \
      > /opt/data/.hermes/config.yaml; \
    chown -R 10000:10000 /opt/data; \
    chmod 0644 /opt/data/.hermes/config.yaml; \
    cat /opt/data/.hermes/config.yaml

RUN /opt/hermes/.venv/bin/python -c "import telegram; print('final check PTB', telegram.__version__)"

# 2b) HERMES_HOME is /opt/data, so the gateway reads /opt/data/config.yaml (not
#     /opt/data/.hermes/config.yaml). Without this copy it falls back to the default model.
RUN cp /opt/data/.hermes/config.yaml /opt/data/config.yaml && \
    chown 10000:10000 /opt/data/config.yaml && chmod 0644 /opt/data/config.yaml && \
    cat /opt/data/config.yaml

# 3) Telegram clears its webhook registration across boots. Run a small guard
#    beside the gateway that re-registers the webhook whenever it is missing.
COPY webhook_guard.py /opt/webhook_guard.py
ENTRYPOINT ["/bin/sh", "-c", "/opt/hermes/.venv/bin/python /opt/webhook_guard.py & exec /opt/hermes/docker/entrypoint-dispatch.sh \"$@\"", "--"]
