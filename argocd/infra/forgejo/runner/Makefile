REGISTRY := harbor.yanello.net/library
VERSION  := v13.3.0
PLATFORM := linux/amd64
IMAGE    := forgejo-runner
.PHONY: build

build:
	docker buildx build -f Containerfile --push --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest .
