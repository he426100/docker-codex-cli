ARG DOCKER_MIRROR=docker.io
ARG CODEX_VERSION=latest
ARG CONTAINER_USER=codex
ARG CONTAINER_GROUP=codex
ARG CONTAINER_UID=1000
ARG CONTAINER_GID=1000
ARG CONTAINER_HOME_DIR=/home/codex

FROM ${DOCKER_MIRROR}/library/node:22-alpine3.22 AS codex-builder

ARG CODEX_VERSION

RUN npm install -g "@openai/codex@${CODEX_VERSION}"

FROM ${DOCKER_MIRROR}/hyperf/hyperf:8.4-alpine-v3.22-swoole

ARG CODEX_VERSION
ARG CONTAINER_USER
ARG CONTAINER_GROUP
ARG CONTAINER_UID
ARG CONTAINER_GID
ARG CONTAINER_HOME_DIR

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
    && curl -sfL https://getcomposer.org/installer | php -- --install-dir=/usr/bin --filename=composer \
    && chmod +x /usr/bin/composer \
    && composer --version

COPY --from=codex-builder /usr/local/lib/node_modules/@openai/codex /usr/local/lib/node_modules/@openai/codex
COPY codex-wrapper.sh /usr/local/bin/codex-wrapper.sh
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN ln -sf /usr/local/lib/node_modules/@openai/codex/bin/codex.js /usr/local/bin/codex-real \
    && ln -sf /usr/local/bin/codex-wrapper.sh /usr/local/bin/codex \
    && addgroup -g "${CONTAINER_GID}" -S "${CONTAINER_GROUP}" \
    && adduser -D -u "${CONTAINER_UID}" -G "${CONTAINER_GROUP}" -h "${CONTAINER_HOME_DIR}" "${CONTAINER_USER}" \
    && mkdir -p /workspace "${CONTAINER_HOME_DIR}" \
    && chown -R "${CONTAINER_UID}:${CONTAINER_GID}" /workspace "${CONTAINER_HOME_DIR}" \
    && chmod +x /usr/local/bin/codex-wrapper.sh /usr/local/bin/docker-entrypoint.sh

WORKDIR /workspace

ENV HOME=${CONTAINER_HOME_DIR} \
    CODEX_APPROVAL_POLICY=untrusted \
    CODEX_BYPASS_APPROVALS_AND_SANDBOX=0 \
    CODEX_INNER_SANDBOX=0 \
    CODEX_SANDBOX_MODE=danger-full-access \
    LOGNAME=${CONTAINER_USER} \
    PYTHONUNBUFFERED=1 \
    USER=${CONTAINER_USER}

USER ${CONTAINER_USER}

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

CMD ["/bin/sh"]
