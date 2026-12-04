# Thin layer over the official Hermes Agent image. The published v0.23.6 image
# bakes the [messaging] extra, but verify python-telegram-bot is importable in
# the sealed runtime venv and install it with the image's own pm-staged uv if
# it is not. The venv has no pip, so pip is never used here.
FROM nousresearch/hermes-agent:v0.23.6

USER root

RUN set -eu; \
    if /opt/hermes/.venv/bin/python -c 'import telegram' >/dev/null 2>&1; then \
      echo "PTB already present:"; /opt/hermes/.venv/bin/python -c 'import telegram; print(telegram.__version__)'; \
    else \
      echo "PTB missing, installing with pm-staged uv"; \
      UV="$(python3 -c 'from pm import installed_package; print(installed_package("uv").binary)')"; \
      echo "uv binary: $UV"; \
      "$UV" pip install --python /opt/hermes/.venv/bin/python --no-cache "python-telegram-bot[webhooks]==22.8"; \
      /opt/hermes/.venv/bin/python -c 'import telegram; print("PTB", telegram.__version__)'; \
    fi

RUN /opt/hermes/.venv/bin/python -c "import telegram; print('final check PTB', telegram.__version__)"
