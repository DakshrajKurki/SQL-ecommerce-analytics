#!/usr/bin/env bash
# Downloads the public Olist dataset (MIT licence, github.com/olist/work-at-olist-data) into data/olist.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data
if [ ! -d data/work-at-olist-data ]; then
  git clone --depth 1 https://github.com/olist/work-at-olist-data data/work-at-olist-data
fi
rm -rf data/olist && ln -s work-at-olist-data/datasets data/olist
echo "Olist CSVs ready in data/olist"
