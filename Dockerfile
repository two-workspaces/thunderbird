FROM linuxserver/thunderbird:1153.9.0build1-0ubuntu0.24.04.1mt1-ls67

# Fail the build if a security update has not reached the mirror.
ARG PASSWD_MIN=1:4.17.4-2ubuntu3.2
ARG SUDO_MIN=1.9.17p2-1ubuntu3.4
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --only-upgrade passwd login.defs sudo \
 && rm -rf /var/lib/apt/lists/* \
 && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' passwd)" ge "$PASSWD_MIN" \
 && dpkg --compare-versions "$(dpkg-query -W -f='${Version}' sudo)" ge "$SUDO_MIN"

# MAX_RES capped the Xvfb screen on older X11 bases. This base streams a
# Wayland desktop, which ignores it (a 4K window became 4800x2700); on small
# plans 15-small-plan-resolution locks the size instead. Kept for X11 fallback.
ENV MAX_RES=3840x2160

# Thunderbird runs on Xwayland instead of as a Wayland client. The Selkies 2.3.0 compositor doesn't
# keep a Wayland client's popups on the screen (selkies-project/selkies#721): a menu near the right
# edge opens off-screen. Ubuntu's launcher forces MOZ_ENABLE_WAYLAND=1, so it now defaults to 0;
# set MOZ_ENABLE_WAYLAND=1 on the service to switch back. The build fails if the line moves.
RUN grep -q '^export MOZ_ENABLE_WAYLAND=1$' /usr/lib/thunderbird/thunderbird.sh \
 && sed -i 's/^export MOZ_ENABLE_WAYLAND=1$/export MOZ_ENABLE_WAYLAND="${MOZ_ENABLE_WAYLAND:-0}"/' /usr/lib/thunderbird/thunderbird.sh \
 && grep -q 'MOZ_ENABLE_WAYLAND:-0' /usr/lib/thunderbird/thunderbird.sh

# The Selkies 2.3 base (ls65+) has no nginx: Selkies serves the desktop itself, asking for
# CUSTOM_USER / PASSWORD (basic auth) on everything but its own GET /api/health, the template's
# healthcheck path. It listens on loopback :3002 here, behind railway-proxy on Railway's port, which
# relays it untouched and keeps answering the old /healthcheck path that services deployed from
# this repo still probe after an update.
ENV CUSTOM_PORT=3002 SELKIES_ADDR=127.0.0.1
COPY root/ /
RUN chmod +x /custom-cont-init.d/15-small-plan-resolution /custom-services.d/drop-file-cache /custom-services.d/railway-proxy /usr/local/bin/drop-file-cache /usr/local/bin/railway-proxy
