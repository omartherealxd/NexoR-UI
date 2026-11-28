#!/bin/sh
# Full verification: build consistency, then every test against src/ and the shipped bundles.
set -e
cd "$(dirname "$0")/.."
python3 tools/build.py --check
for target in src dist min; do
	NEXOR_TARGET=$target pandoc lua tests/run.lua | tail -1
done
pandoc lua tests/loader.lua | tail -1
pandoc lua tests/docs_examples.lua | tail -1
for target in src dist min; do
	NEXOR_TARGET=$target pandoc lua tests/visual_audit.lua | grep "problems"
done
echo "all checks passed"
