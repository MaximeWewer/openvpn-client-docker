# openvpn-client-docker

Minimal [OpenVPN](https://openvpn.net/community/) client image: it joins one VPN from a mounted profile and does nothing else. It is meant to run next to another container that shares its network, in Docker or in a Kubernetes pod, to reach a service that is only available behind a VPN.

- Alpine with the `openvpn` package only, base image pinned by digest.
- Works with a **read-only root filesystem**.
- No privileged mode: only the `NET_ADMIN` and `MKNOD` capabilities.
- OpenVPN is PID 1 and runs in the foreground: when the VPN process dies, the container stops and the runtime restarts it.
- The DNS servers pushed by the VPN are ignored by default, so the container or the pod keeps its own resolver.

There is no kill switch and no proxy in this image. Route only what you need through the VPN, and put the proxy of your choice in a second container.

## Docker

```bash
docker run -d --name vpn --restart unless-stopped \
  --read-only --tmpfs /tmp --cap-drop ALL --cap-add NET_ADMIN --cap-add MKNOD \
  --security-opt no-new-privileges \
  -v "$PWD/client.ovpn:/vpn/client.ovpn:ro" \
  ghcr.io/maximewewer/openvpn-client-docker:latest

# A container that uses the routes of the VPN
docker run --rm --network container:vpn curlimages/curl -s https://service.behind.vpn.example/
```

The container runs as root: creating the tunnel device and setting its routes requires it. `--cap-drop ALL` leaves it with the two capabilities it needs. `MKNOD` is only used to create `/dev/net/tun`; drop it if you pass the device yourself with `--device /dev/net/tun`.

See [`compose.yaml`](compose.yaml) for Docker Compose.

## Settings

| Variable | Default | Role |
|---|---|---|
| `VPN_CONFIG` | `/vpn/client.ovpn` | Path of the profile. Certificates and keys can be inline or in files next to it |
| `VPN_DNS` | `false` | `true` keeps the `dhcp-option` values pushed by the server. OpenVPN does not apply them by itself: the profile needs its own `up` script |
| `VPN_ROUTES` | `true` | `false` ignores the pushed routes (`--route-nopull`); add your own `route` lines to the profile |
| `VPN_VERB` | `3` | Verbosity of OpenVPN |

`docker run --rm ghcr.io/maximewewer/openvpn-client-docker version` prints the version of OpenVPN.

## Kubernetes

The containers of a pod share one network: put the client in the pod of the workload that needs the VPN, or next to a small reverse proxy exposed by a Service.

```yaml
containers:
  - name: vpn
    image: ghcr.io/maximewewer/openvpn-client-docker:<version>
    securityContext:
      runAsUser: 0
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities: {drop: [ALL], add: [NET_ADMIN, MKNOD]}
    volumeMounts:
      - {name: vpn, mountPath: /vpn, readOnly: true}
      - {name: tmp, mountPath: /tmp}
volumes:
  - name: vpn
    secret: {secretName: vpn-profile, defaultMode: 0400}   # key: client.ovpn
  - name: tmp
    emptyDir: {medium: Memory}
```

- The namespace must allow `NET_ADMIN`: the `baseline` and `restricted` Pod Security levels refuse it.
- A profile usually accepts one connection at a time: use one replica and the `Recreate` strategy.
- Make the readiness probe of the workload depend on something behind the VPN, so that the pod is ready only when the tunnel is up.

## Verify a release

```bash
gh attestation verify oci://ghcr.io/maximewewer/openvpn-client-docker@<digest> --repo MaximeWewer/openvpn-client-docker
```
