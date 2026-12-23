default:
    @just --list

run:
    nix run .

build:
    nix build

format:
    cargo fmt --manifest-path rs/Cargo.toml
    nixfmt flake.nix nix/*.nix

lint:
    python3 -c 'import json, tomllib; assert tomllib.load(open("rs/Cargo.toml", "rb"))["package"]["version"] == json.load(open("package.json"))["version"], "Pi and Cargo versions differ"'
    cargo fmt --manifest-path rs/Cargo.toml --check
    cargo clippy --locked --manifest-path rs/Cargo.toml --all-targets -- -D warnings
    nixfmt --check flake.nix nix/*.nix

test-rs:
    cargo test --locked --manifest-path rs/Cargo.toml

test-py:
    python3 -B -m unittest discover -s py

test-pi:
    node --experimental-strip-types --test pi/tests/*.test.ts

test-web:
    for file in web/assets/*.js; do node --check "$file" || exit; done
    node --test web/tests/*.test.cjs

test-http flags="":
    #!/usr/bin/env bash
    set -euo pipefail
    fixture=$(cargo test --locked --manifest-path rs/Cargo.toml --no-run --bin zmx-pickerd --message-format=json | jq -r 'select(.executable != null and .profile.test).executable')
    python3 -B tests/settings_http.py "$fixture" {{flags}}

demo:
    just test-http --browser

test: test-rs test-py test-pi test-web test-http

check: lint test
