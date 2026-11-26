#!/usr/bin/env bats

setup() {
    load 'test_helper/common_setup'
    _common_setup

    TEST_TEMP_DIR="$(temp_make)"
    GITHUB_PATH="${TEST_TEMP_DIR}/github_path.txt"
    touch "${GITHUB_PATH}"

    export GITHUB_PATH
}

teardown() {
    unset -v GITHUB_PATH
    temp_del "$TEST_TEMP_DIR"
}

# A PATH with bash but no node, and a uname reporting a platform that has no Node build.
without_node_on_unsupported_platform() {
    local bin="${TEST_TEMP_DIR}/bin"
    mkdir "${bin}"
    ln -s "$(command -v bash)" "${bin}/"
    printf '#!/bin/sh\necho Plan9\n' > "${bin}/uname"
    chmod +x "${bin}/uname"
    echo "${bin}:${PROJECT_ROOT}/bin"
}

@test 'does nothing when Node is available' {
    mkdir "${TEST_TEMP_DIR}/bin"
    printf '#!/bin/sh\n' > "${TEST_TEMP_DIR}/bin/node"
    chmod +x "${TEST_TEMP_DIR}/bin/node"

    PATH="${TEST_TEMP_DIR}/bin:${PATH}" run -0 provide_node.sh

    assert_line "::debug::Node is available at '${TEST_TEMP_DIR}/bin/node'"
    assert_file_empty "${GITHUB_PATH}"
}

@test 'fails when Node is missing and cannot be provided on this platform' {
    PATH="$(without_node_on_unsupported_platform)" run -1 provide_node.sh

    assert_line "::error title=Node Not Found::Node is required to cache the dependencies, and cannot be provided on Plan9 Plan9; install Node or set ignore-cache"
    assert_file_empty "${GITHUB_PATH}"
}
