ARG DOCKER_MIRROR=docker.io
ARG CODEX_VERSION=latest

FROM ${DOCKER_MIRROR}/library/node:22-alpine3.22 AS codex-builder

ARG CODEX_VERSION

RUN npm install -g "@openai/codex@${CODEX_VERSION}"

FROM ${DOCKER_MIRROR}/hyperf/hyperf:8.4-alpine-v3.22-swoole

ARG CODEX_VERSION

RUN apk add --no-cache \
    bash \
    ca-certificates \
    curl \
    git \
    grep \
    nodejs \
    npm \
    openssh-client \
    php84-ffi \
    php84-pecl-xlswriter \
    python3 \
    py3-pip \
    ripgrep \
    su-exec \
    && curl -sfL https://getcomposer.org/installer | php -- --install-dir=/usr/bin --filename=composer \
    && chmod +x /usr/bin/composer \
    && composer --version

COPY --from=codex-builder /usr/local/lib/node_modules/@openai/codex /usr/local/lib/node_modules/@openai/codex
COPY codex-wrapper.sh /usr/local/bin/codex-wrapper.sh
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN ln -sf /usr/local/lib/node_modules/@openai/codex/bin/codex.js /usr/local/bin/codex-real \
    && ln -sf /usr/local/bin/codex-wrapper.sh /usr/local/bin/codex \
    && addgroup -g 1000 -S codex \
    && adduser -D -u 1000 -G codex -h /home/codex codex \
    && mkdir -p /workspace /home/codex \
    && chown -R 1000:1000 /workspace /home/codex \
    && chmod +x /usr/local/bin/codex-wrapper.sh /usr/local/bin/docker-entrypoint.sh

WORKDIR /workspace

ENV HOME=/home/codex \
    CODEX_APPROVAL_POLICY=untrusted \
    CODEX_BYPASS_APPROVALS_AND_SANDBOX=0 \
    CODEX_INNER_SANDBOX=0 \
    CODEX_SANDBOX_MODE=danger-full-access \
    LOGNAME=codex \
    PYTHONUNBUFFERED=1 \
    USER=codex

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

CMD ["/bin/sh"]
