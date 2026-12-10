.PHONY: run test build zip build-local zip-local

run:
	go run ./cmd/local

test:
	go test ./...

build:
	mkdir -p build/arm64
	GOOS=linux GOARCH=arm64 CGO_ENABLED=0 go build -trimpath -tags lambda.norpc -o build/arm64/bootstrap ./cmd/api

zip: build
	cd build/arm64 && python3 -c "import shutil; shutil.make_archive('../bootstrap-arm64', 'zip', '.', 'bootstrap')"

build-local:
	mkdir -p build/amd64
	GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -tags lambda.norpc -o build/amd64/bootstrap ./cmd/api

zip-local: build-local
	cd build/amd64 && python3 -c "import shutil; shutil.make_archive('../bootstrap-amd64', 'zip', '.', 'bootstrap')"