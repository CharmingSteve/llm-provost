# openresty/openresty:1.31.9.1-alpine-fat (multi-arch index digest)
FROM openresty/openresty:1.31.9.1-alpine-fat@sha256:b261b945bfd1dd006ea0c2a996653d00d5d43bbc0feefd6e3e87ea700e838f4d

# hadolint ignore=DL3018
RUN apk upgrade --no-cache \
    && apk add --no-cache \
        ca-certificates \
        curl \
        git \
        python3 \
    && luarocks install lua-resty-http \
    && luarocks install lua-resty-jwt \
    && luarocks install lua-cjson \
    && luarocks install luasocket \
    && luarocks install api7-lua-resty-aws \
    && apk del build-base git \
    && addgroup -S -g 65532 provost \
    && adduser -S -D -u 65532 -G provost -h /nonexistent -s /sbin/nologin provost \
    && mkdir -p /etc/nginx/conf.d /etc/nginx/lua /etc/nginx/mcp_routes /var/log/nginx /var/run/nginx \
    && rm -rf /var/cache/apk/*

COPY default.conf /etc/nginx/conf.d/default.conf
COPY lua/ /etc/nginx/lua/
COPY bootstrap.sh /usr/local/bin/bootstrap.sh
COPY mcp_routes.json /etc/nginx/mcp_routes/mcp_routes.json
COPY rules.json /etc/nginx/rules.json

RUN chmod 0755 /usr/local/bin/bootstrap.sh \
    && chown -R provost:provost /etc/nginx /var/log/nginx /var/run/nginx

USER 65532:65532
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["curl", "--fail", "--silent", "--show-error", "http://localhost:8000/health"]

ENTRYPOINT ["/usr/local/bin/bootstrap.sh"]