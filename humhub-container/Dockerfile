FROM docker.io/bitnami/minideb:bookworm

ARG TARGETARCH

LABEL org.opencontainers.image.base.name="docker.io/bitnami/minideb:bookworm" \
      org.opencontainers.image.description="Application packaged by custom build following Bitnami patterns" \
      org.opencontainers.image.title="humhub" \
      org.opencontainers.image.version="1.18.2"

ENV HOME="/" \
    OS_ARCH="${TARGETARCH:-amd64}" \
    OS_FLAVOUR="debian-12" \
    OS_NAME="linux"

COPY prebuildfs /
SHELL ["/bin/bash", "-o", "errexit", "-o", "nounset", "-o", "pipefail", "-c"]

# Install required system packages
RUN install_packages \
    acl \
    ca-certificates \
    curl \
    libaudit1 \
    libbsd0 \
    libbz2-1.0 \
    libcap-ng0 \
    libcom-err2 \
    libcrypt1 \
    libcurl4 \
    libexpat1 \
    libffi8 \
    libfreetype6 \
    libgcc-s1 \
    libgcrypt20 \
    libglib2.0-0 \
    libgmp10 \
    libgnutls30 \
    libgpg-error0 \
    libgssapi-krb5-2 \
    libhogweed6 \
    libicu72 \
    libidn2-0 \
    libjpeg62-turbo \
    libk5crypto3 \
    libkeyutils1 \
    libkrb5-3 \
    libkrb5support0 \
    libldap-2.5-0 \
    liblz4-1 \
    liblzma5 \
    libmd0 \
    libncurses6 \
    libnettle8 \
    libnghttp2-14 \
    libnss-wrapper \
    libonig5 \
    libp11-kit0 \
    libpam0g \
    libpcre2-8-0 \
    libpng16-16 \
    libpsl5 \
    libreadline8 \
    librtmp1 \
    libsasl2-2 \
    libsodium23 \
    libsqlite3-0 \
    libssh2-1 \
    libssl3 \
    libstdc++6 \
    libsybdb5 \
    libtasn1-6 \
    libtidy5deb1 \
    libtinfo6 \
    libunistring2 \
    libuuid1 \
    libwebp7 \
    libxml2 \
    libxslt1.1 \
    libzip4 \
    libzstd1 \
    procps \
    zlib1g

# Download and install Bitnami components
# NOTE: Component versions are pinned for reproducibility (same pattern as all
# Bitnami containers). Update versions by checking downloads.bitnami.com/files/stacksmith/
# for the latest available builds for each component.
RUN mkdir -p /tmp/bitnami/pkg/cache/ && cd /tmp/bitnami/pkg/cache/ && \
    COMPONENTS=( \
      "render-template-1.0.9-164-linux-${OS_ARCH}-debian-12" \
      "php-8.4.19-1-linux-${OS_ARCH}-debian-12" \
      "apache-2.4.66-1-linux-${OS_ARCH}-debian-12" \
      "mysql-client-12.2.2-0-linux-${OS_ARCH}-debian-12" \
      "libphp-8.4.19-0-linux-${OS_ARCH}-debian-12" \
      "ini-file-1.4.7-5-linux-${OS_ARCH}-debian-12" \
    ) && \
    for COMPONENT in "${COMPONENTS[@]}"; do \
      if [ ! -f "${COMPONENT}.tar.gz" ]; then \
        curl -SsLf "https://downloads.bitnami.com/files/stacksmith/${COMPONENT}.tar.gz" -O ; \
        curl -SsLf "https://downloads.bitnami.com/files/stacksmith/${COMPONENT}.tar.gz.sha256" -O ; \
      fi && \
      sha256sum -c "${COMPONENT}.tar.gz.sha256" && \
      tar -zxf "${COMPONENT}.tar.gz" -C /opt/bitnami --strip-components=2 --no-same-owner ; \
      rm -rf "${COMPONENT}".tar.gz{,.sha256} ; \
    done

# Download HumHub
RUN mkdir -p /opt/bitnami/humhub && \
    curl -SsLf "https://download.humhub.com/downloads/install/humhub-1.18.2.tar.gz" -o /tmp/humhub.tar.gz && \
    tar -zxf /tmp/humhub.tar.gz -C /opt/bitnami/humhub --strip-components=1 --no-same-owner && \
    rm -f /tmp/humhub.tar.gz

COPY rootfs /

# Run all postunpack scripts and final cleanup in a single layer to keep
# the image small and the cache invalidation predictable.
RUN /opt/bitnami/scripts/mysql-client/postunpack.sh && \
    /opt/bitnami/scripts/apache/postunpack.sh && \
    /opt/bitnami/scripts/php/postunpack.sh && \
    /opt/bitnami/scripts/apache-modphp/postunpack.sh && \
    /opt/bitnami/scripts/humhub/postunpack.sh && \
    apt-get autoremove --purge -y curl && \
    apt-get update && apt-get upgrade -y && \
    apt-get clean && rm -rf /var/lib/apt/lists /var/cache/apt/archives && \
    chmod g+rwX /opt/bitnami && \
    find / -perm /6000 -type f -exec chmod a-s {} \; || true

ENV APACHE_HTTPS_PORT_NUMBER="" \
    APACHE_HTTP_PORT_NUMBER="" \
    APP_VERSION="1.18.2" \
    BITNAMI_APP_NAME="humhub" \
    PATH="/opt/bitnami/php/bin:/opt/bitnami/php/sbin:/opt/bitnami/apache/bin:/opt/bitnami/mysql/bin:/opt/bitnami/common/bin:$PATH"

EXPOSE 8080 8443

# Persistence volume mount point (declared so docker volume inspect works)
VOLUME [ "/bitnami/humhub" ]

WORKDIR /opt/bitnami/humhub

USER 1001
ENTRYPOINT [ "/opt/bitnami/scripts/humhub/entrypoint.sh" ]
CMD [ "/opt/bitnami/scripts/apache/run.sh" ]
