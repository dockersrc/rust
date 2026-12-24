#!/usr/bin/env bash
# shellcheck shell=bash
# Development image: only errors are streamed to the container output
export ENTRYPOINT_STREAM_LOGS="${ENTRYPOINT_STREAM_LOGS:-errors}"
# A toolchain image runs commands, so it prints no startup banner
export ENTRYPOINT_MESSAGE="${ENTRYPOINT_MESSAGE:-no}"
