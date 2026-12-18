#checkov:skip=CKV_DOCKER_2: HEALTHCHECK not required - Health checks are implemented downstream of this image

FROM docker.io/library/ubuntu:24.04@sha256:b70dd3c4c01054b2d52f59986b17a9b070612a0a8eee1bc8a8dde885bd120e18


LABEL org.opencontainers.image.vendor="Ministry of Justice" \
      org.opencontainers.image.authors="Analytical Platform (analytical-platform@digital.justice.gov.uk)" \
      org.opencontainers.image.title="Actions Runner" \
      org.opencontainers.image.description="Actions Runner image for Analytical Platform" \
      org.opencontainers.image.url="https://github.com/ministryofjustice/analytical-platform-actions-runner"

ENV CONTAINER_USER="runner" \
    CONTAINER_UID="10000" \
    CONTAINER_GROUP="runner" \
    CONTAINER_GID="10000" \
    CONTAINER_HOME="/actions-runner" \
    DEBIAN_FRONTEND="noninteractive" \
    ACTIONS_RUNNER_VERSION="2.338.2" \
    ACTIONS_RUNNER_PKG_SHA="baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40" \
    MICROSOFT_SQL_ODBC_VERSION="18.7.2.1-1" \
    MICROSOFT_SQL_TOOLS_VERSION="18.7.1.1-1" \
    PATH="/opt/mssql-tools18/bin:${PATH}"

SHELL ["/bin/bash", "-e", "-u", "-o", "pipefail", "-c"]

RUN <<EOF
groupadd \
  --gid ${CONTAINER_GID} \
  --system \
  ${CONTAINER_GROUP}

useradd \
  --uid ${CONTAINER_UID} \
  --gid ${CONTAINER_GROUP} \
  --create-home \
  ${CONTAINER_USER}

mkdir --parents ${CONTAINER_HOME}

chown --recursive ${CONTAINER_USER}:${CONTAINER_GROUP} ${CONTAINER_HOME}

apt-get update

apt-get install --yes --no-install-recommends \
  "apt-transport-https=2.8.4ubuntu0.1" \
  "ca-certificates=20261130ubuntu0.24.04.1" \
  "curl=8.5.0-2ubuntu10.17" \
  "gettext=0.21-14ubuntu2" \
  "git=1:2.43.0-1ubuntu7.5" \
  "gcc=4:13.2.0-7ubuntu1" \
  "gpg=2.4.4-2ubuntu17.7" \
  "gzip=1.12-1ubuntu3.2" \
  "jq=1.7.1-3ubuntu0.24.04.3" \
  "libicu-dev=74.2-1ubuntu3.3" \
  "libsqlite3-0=3.45.1-1ubuntu2.12" \
  "libsqlite3-dev=3.45.1-1ubuntu2.12" \
  "libattr1=1:2.5.2-1ubuntu0.1" \
  "libpcre2-8-0=10.42-4ubuntu2.2" \
  "attr=1:2.5.2-1ubuntu0.1" \
  "lsb-release=12.0-2" \
  "libncursesw6=6.4+20240113-1ubuntu2.2" \
  "libtinfo6=6.4+20240113-1ubuntu2.2" \
  "ncurses-base=6.4+20240113-1ubuntu2.2" \
  "ncurses-bin=6.4+20240113-1ubuntu2.2" \
  "bsdutils=1:2.39.3-9ubuntu6.7" \
  "libblkid1=2.39.3-9ubuntu6.7" \
  "libmount1=2.39.3-9ubuntu6.7" \
  "libsmartcols1=2.39.3-9ubuntu6.7" \
  "login=1:4.13+dfsg1-4ubuntu3.4" \
  "passwd=1:4.13+dfsg1-4ubuntu3.4" \
  "libuuid1=2.39.3-9ubuntu6.7" \
  "mount=2.39.3-9ubuntu6.7" \
  "util-linux=2.39.3-9ubuntu6.7"

apt-get clean

rm -rf /var/lib/apt/lists/*

curl --location "https://github.com/actions/runner/releases/download/v${ACTIONS_RUNNER_VERSION}/actions-runner-linux-x64-${ACTIONS_RUNNER_VERSION}.tar.gz" \
  --output "actions-runner-linux-x64-${ACTIONS_RUNNER_VERSION}.tar.gz"

echo "${ACTIONS_RUNNER_PKG_SHA}"  "actions-runner-linux-x64-${ACTIONS_RUNNER_VERSION}.tar.gz" | /usr/bin/sha256sum --check

tar --extract --gzip --file="actions-runner-linux-x64-${ACTIONS_RUNNER_VERSION}.tar.gz" --directory="${CONTAINER_HOME}"

rm --force "actions-runner-linux-x64-${ACTIONS_RUNNER_VERSION}.tar.gz"
EOF

# Microsoft SQL ODBC and Tools
RUN <<EOF
curl --location --fail-with-body \
  "https://packages.microsoft.com/keys/microsoft.asc" \
  --output microsoft.asc

cat microsoft.asc | gpg --dearmor --output microsoft-prod.gpg

install -D --owner root --group root --mode 644 microsoft-prod.gpg /usr/share/keyrings/microsoft-prod.gpg

echo "deb [arch=amd64,arm64,armhf signed-by=/usr/share/keyrings/microsoft-prod.gpg] https://packages.microsoft.com/ubuntu/24.04/prod noble main" > /etc/apt/sources.list.d/mssql-release.list

apt-get update --yes

ACCEPT_EULA=Y apt-get install --yes \
  "msodbcsql18=${MICROSOFT_SQL_ODBC_VERSION}" \
  "mssql-tools18=${MICROSOFT_SQL_TOOLS_VERSION}"

apt-get clean --yes

rm --force --recursive /var/lib/apt/lists/* microsoft.asc microsoft-prod.gpg
EOF

USER ${CONTAINER_USER}
WORKDIR ${CONTAINER_HOME}
COPY --chown=nobody:nogroup --chmod=0755 src/usr/local/bin/entrypoint.sh /usr/local/bin/entrypoint.sh
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
