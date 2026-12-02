FROM alpine:3.22 AS source
RUN apk add --no-cache git
ARG GALLERY_REV=84fc6e68b9e75bb8727f387ea40e904e48207adc
RUN git init /source && git -C /source fetch --depth 1 \
    https://github.com/Komorif/relayone-images.git "$GALLERY_REV" && \
    git -C /source checkout --detach FETCH_HEAD

FROM caddy:2.10.2-alpine@sha256:4c6e91c6ed0e2fa03efd5b44747b625fec79bc9cd06ac5235a779726618e530d
COPY --from=source /source/site/ /srv/
COPY --from=source /source/Caddyfile /etc/caddy/Caddyfile
