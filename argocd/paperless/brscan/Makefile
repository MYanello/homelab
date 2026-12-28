REGISTRY := harbor.yanello.net/library
VERSION  := v0.4.10-1
PLATFORM := linux/amd64
IMAGE := brscan
.PHONY: build

build:
	docker buildx build -f Containerfile --push --provenance=false --platform $(PLATFORM) \
	-t $(REGISTRY)/$(IMAGE):$(VERSION) -t $(REGISTRY)/$(IMAGE):latest .
