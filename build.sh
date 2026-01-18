#!/usr/bin/env bash
set -euo pipefail

bash clean.sh
bash build-go.sh
bash build-android.sh
