REGISTRY := harbor.yanello.net/library
VERSION  := v0.4.11
PLATFORM := linux/amd64
IMAGE := wan-exporter
.PHONY: build

build:
	docker buildx build -f Containerfile --push --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest $(PUSH) .
