#!/bin/sh
set -e
cd "$(dirname "$0")"
deno pack --no-source-maps --output package.tgz

echo
echo Resource from mod.d.ts
echo ======
tar -xzOf package.tgz package/mod.d.ts
