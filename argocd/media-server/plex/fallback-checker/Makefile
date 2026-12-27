REGISTRY := harbor.yanello.net/library
VERSION  := v0.3.1
PLATFORM := linux/amd64
IMAGE := plex-fallback-checker
.PHONY: build

build:
	docker buildx build -f Containerfile --push --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest .
