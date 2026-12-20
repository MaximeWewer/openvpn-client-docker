# OpenVPN client for a container or a pod: joins one VPN from a mounted profile, nothing else.
FROM alpine:3.25.1@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

ARG VERSION=dev

# Only the OpenVPN of Alpine: rebuild to get its security updates.
RUN apk add --no-cache openvpn && rm -rf /etc/openvpn

COPY --chmod=0755 entrypoint.sh /entrypoint.sh

LABEL org.opencontainers.image.title="openvpn-client" \
      org.opencontainers.image.description="Minimal OpenVPN client for containers and Kubernetes pods" \
      org.opencontainers.image.source="https://github.com/MaximeWewer/openvpn-client-docker" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.version="${VERSION}"

# Root inside the container: the tunnel device and its routes need NET_ADMIN, the device node needs MKNOD.
ENTRYPOINT ["/entrypoint.sh"]
