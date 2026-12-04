# Thin layer over the official Hermes Agent image so the Telegram adapter
# (python-telegram-bot) is present. The image ships without the optional
# messaging extras, so a plain deploy reports "No adapter available for telegram".
FROM nousresearch/hermes-agent:v0.23.6

USER root

RUN (command -v uv >/dev/null 2>&1 && uv pip install --python /opt/hermes/.venv/bin/python "python-telegram-bot[webhooks]==22.8") \
 || /opt/hermes/.venv/bin/python -m pip install --no-cache-dir "python-telegram-bot[webhooks]==22.8"

RUN /opt/hermes/.venv/bin/python -c "import telegram, sys; print('PTB', telegram.__version__)"
