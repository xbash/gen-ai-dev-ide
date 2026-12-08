#!/usr/bin/env bash
set -eu

echo "QA_SMOKE_OK"
printf "PWD=%s\n" "$(pwd)"
printf "UNAME=%s\n" "$(uname -a)"
git --version
