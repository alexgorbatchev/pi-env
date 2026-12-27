set dotenv-load := false

default:
    @just --list

setup:
    bun install --frozen-lockfile

# Start Pi with the local extension
run *args:
    bun x --no-install pi -e ./src/index.ts {{ args }}

fmt:
    bun fmt --no-script
    just --fmt

fmt-check:
    bun fmt --no-script --check
    just --fmt --check

lint:
    bun lint --no-script --deny-warnings

typecheck:
    bun check --no-script

unused:
    bun run --bun ts-unused check tsconfig.json

# Run under the shared supervisor; direct bun test is rejected by the preload
test *args:
    bun --no-env-file run pi-test-isolation -- bun --no-env-file test --coverage {{ args }}

check: fmt-check lint typecheck unused test

# Remove ignored, reinstallable outputs and expired scratch files
clean:
    #!/bin/sh
    set -eu
    git config --no-includes --file .cleanup --list >/dev/null
    targets=$(git config --no-includes --file .cleanup --get-all clean.path) || test "$?" -eq 1
    printf '%s\n' "$targets" | while IFS= read -r target; do
        case "$target" in
            '') continue ;;
            /*|../*|*/../*|*/..|..|.|./*|*/./*) exit 1 ;;
            */) [ -d "$target" ] && [ ! -L "${target%/}" ] || continue ;;
            *) [ -f "$target" ] && [ ! -L "$target" ] || continue ;;
        esac
        git --literal-pathspecs clean -fdX -- "$target"
    done
    if [ -d .tmp ] && [ ! -L .tmp ] && git check-ignore -q -- .tmp/; then
        find .tmp -xdev -mindepth 1 -maxdepth 1 -type f -mtime +0 -ctime +0 \
            -exec git --literal-pathspecs clean -fX -- {} +
    fi
