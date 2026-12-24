ARG BASE_PYTHON_IMAGE=public.ecr.aws/docker/library/python:3.15.3-alpine@sha256:13776e2caf0d34b5e76aedb7cec8682d4912b694e2cfda15ec7391124c1d211b
# Base image is pinned by the same digest in .env.versions.
# checkov:skip=CKV_DOCKER_7:base image is pinned to a digest via ARG default above
# hadolint ignore=DL3006
FROM ${BASE_PYTHON_IMAGE}

COPY hash-pip/requirements-alpaca.txt /tmp/requirements-alpaca.txt
COPY scripts/patch_alpaca_fastmcp.py /tmp/patch_alpaca_fastmcp.py
# the Alpaca Mcp Server is installed with pip, its page is https://pypi.org/project/alpaca-mcp-server/ and https://github.com/alpacahq/alpaca-mcp-server
RUN apk upgrade --no-cache \
	&& SITE_PACKAGES="$(python -c 'import site; print(site.getsitepackages()[0])')" \
	&& pip install --no-cache-dir --require-hashes --no-deps -r /tmp/requirements-alpaca.txt \
	&& python /tmp/patch_alpaca_fastmcp.py "${SITE_PACKAGES}" \
	&& ALPACA_API_KEY=test ALPACA_SECRET_KEY=test ALPACA_TOOLSETS=trading \
		python -c "from alpaca_mcp_server.server import build_server; build_server()" \
	&& rm -f /tmp/requirements-alpaca.txt \
		/tmp/patch_alpaca_fastmcp.py \
	&& rm -rf "${SITE_PACKAGES}/jaraco" \
		"${SITE_PACKAGES}/jaraco.context-"*.dist-info \
		"${SITE_PACKAGES}/setuptools" \
		"${SITE_PACKAGES}/setuptools-"*.dist-info \
		"${SITE_PACKAGES}/wheel" \
		"${SITE_PACKAGES}/wheel-"*.dist-info \
		"${SITE_PACKAGES}/pip" \
		"${SITE_PACKAGES}/pip-"*.dist-info \
	&& adduser -D -u 10001 -s /bin/sh appuser \
	&& chown -R appuser:appuser "${SITE_PACKAGES}"

USER 10001:10001

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
	CMD ["python", "-c", "import socket; s = socket.create_connection(('127.0.0.1', 8088), 3); s.close()"]
