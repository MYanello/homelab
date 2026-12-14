REGISTRY := harbor.yanello.net/library
VERSION  := v15
PLATFORM := linux/amd64,linux/arm64
IMAGE := tang
.PHONY: build

build:
	docker buildx build -f Containerfile --push --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest $(PUSH) .
