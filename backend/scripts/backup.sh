#!/bin/bash
set -eu
cd /home/ryukomik/ryukomik-app-api
node --env-file=.env scripts/backup.mjs
# Retention is not deleted automatically; review disk and off-server copies.
