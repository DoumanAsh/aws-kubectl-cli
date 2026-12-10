FROM alpine:latest as download

ARG ALPINE_VERSION=3.25.0
COPY get-alpine-minirootfs.sh get-alpine-minirootfs.sh
RUN set -eux; \
    apkArch="$(apk --print-arch)"; \
    sh get-alpine-minirootfs.sh $ALPINE_VERSION $apkArch /tmp ;\
    mkdir -p /rootfs/ ;\
    tar -xzf /tmp/alpine-minirootfs-$ALPINE_VERSION-$apkArch.tar.gz -C /rootfs/

FROM scratch
COPY --from=download /rootfs/ /

# Reference:
# Check kubernetes-* tags
# https://github.com/kubernetes/kubectl/tags
ARG KUBECTL_VERSION=1.36.8
ARG USER=dev
ENV USER=$USER \
    HOME=/home/$USER/
    
RUN set -eux; \
    apk update && \
    apk update ;\
    apk del -r scanelf musl-utils ;\
    apk upgrade --no-cache -a --prune ;\
    apk cache --purge clean ;\
    adduser -D -u 10001 $USER -G root -h $HOME -s /sbin/nologin ;\
    apk add --no-cache aws-cli jq ; \
    apkArch="$(apk --print-arch)"; \
    case "$apkArch" in \
        x86_64) kubectlArch='amd64' ;; \
        aarch64) kubectlArch='arm64' ;; \
        *) echo >&2 "unsupported architecture: '$apkArch'"; exit 1 ;; \
    esac; \
    wget -q https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${kubectlArch}/kubectl -O /usr/local/bin/kubectl ;\
    chmod +x /usr/local/bin/kubectl 

WORKDIR /home/$USER/
USER dev
ENTRYPOINT ["/bin/sh"]
