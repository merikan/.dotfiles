#!/usr/bin/env bash
#
# Shared helpers for mise task scripts. Source it, don't run it.

info() { echo -e "\033[0;32m[INFO]\033[0m  $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m  $1"; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1" >&2; }
die() {
  error "$*"
  exit 1
}
