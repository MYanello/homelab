REGISTRY := harbor.yanello.net/library
VERSION  := v0.3.2
PLATFORM := linux/amd64
IMAGE := plex-fallback-checker
.PHONY: build

build:
	docker buildx build -f Containerfile --push --provenance=false --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest .
