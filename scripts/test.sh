#!/bin/bash
# 자동 시험. 볼륨과 밝기가 잠깐 바뀌었다가 원래대로 돌아온다
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
find app -name '*.swift' ! -name main.swift -print0 | xargs -0 swiftc tests/main.swift -o build/run-tests
build/run-tests
