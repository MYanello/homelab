REGISTRY := harbor.yanello.net/library
VERSION  := v0.1.0
PLATFORM := linux/amd64
IMAGE := plex-fallback-checker
.PHONY: build

build:
	docker buildx build -f Containerfile --push --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest .
