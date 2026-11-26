#!/usr/bin/env bash

# actions/cache is a Node action. Runners always provide Node on GitHub, but
# Rickub provides none inside job containers (such as php:8.5-cli), and it runs
# composite steps regardless of their `if:`, so the cache step cannot be skipped
# there: provide the Node it needs instead.

node_version="24.22.3"

if command -v node > /dev/null; then
    echo "::debug::Node is available at '$(command -v node)'"
    exit 0
fi

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) node_arch="x64" checksum="061ec3e3062115705b56b51fa9cc330ab50d34b6969387d4e4b1a50c6809acc2" ;;
    Linux-aarch64 | Linux-arm64) node_arch="arm64" checksum="261af2af250dfd7e9f25cf151d1b2713a0adf8f10a9ad116c4947f68627affe8" ;;
    *)
        echo "::error title=Node Not Found::Node is required to cache the dependencies, and cannot be provided on $(uname -s) $(uname -m); install Node or set ignore-cache"
        exit 1
        ;;
esac

node_name="node-v${node_version}-linux-${node_arch}"
node_dir="${RUNNER_TOOL_CACHE:-${RUNNER_TEMP:-/tmp}}/composer-install-node/${node_name}"

if [ ! -x "${node_dir}/bin/node" ]; then
    archive="$(mktemp)"
    if ! curl -sSfL --retry 3 -o "${archive}" "https://nodejs.org/dist/v${node_version}/${node_name}.tar.gz"; then
        echo "::error title=Node Not Found::Node is required to cache the dependencies, and downloading Node ${node_version} failed"
        exit 1
    fi
    if ! echo "${checksum}  ${archive}" | sha256sum -c --status; then
        echo "::error title=Node Not Found::The Node ${node_version} archive does not match its checksum"
        exit 1
    fi
    mkdir -p "${node_dir}"
    tar -xzf "${archive}" -C "${node_dir}" --strip-components 1
    rm -f "${archive}"
fi

echo "::debug::Node ${node_version} provided at '${node_dir}/bin/node'"
echo "${node_dir}/bin" >> "${GITHUB_PATH}"
