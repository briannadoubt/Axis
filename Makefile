.PHONY: check lint docs

check:
	./scripts/check.sh

lint:
	 swiftformat --lint . --config .swiftformat

docs:
	swift package generate-documentation --target Axis --output-path build/Axis.doccarchive
