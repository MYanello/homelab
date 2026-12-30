REGISTRY := harbor.yanello.net/library
VERSION := v0.7.2-main.c04989
CHART_VERSION := 0.1.0-main.c04989
ARTEX_REPO := https://github.com/BaaRai/ARTEX.git
ARTEX_COMMIT := c049892aa787446bddcdcfad94c2c5c8d5b2e0d5
PLATFORM := linux/amd64,linux/arm64
SRC := .build/ARTEX
CHART_DIR := .build/charts
CHART_REGISTRY := oci://harbor.yanello.net/helm

.PHONY: all build chart src

all: build chart

$(SRC)/.git:
	git clone $(ARTEX_REPO) $(SRC)

src: $(SRC)/.git
	git -C $(SRC) fetch --depth 1 origin $(ARTEX_COMMIT)
	git -C $(SRC) checkout --force FETCH_HEAD

build: src
	docker buildx build -f $(SRC)/Dockerfile --push --provenance=false --platform $(PLATFORM) \
		--build-arg ARTEX_VERSION=$(VERSION) \
		--build-arg ARTEX_REVISION=$(ARTEX_COMMIT) \
		-t $(REGISTRY)/artex:$(VERSION) -t $(REGISTRY)/artex:latest $(SRC)
	docker buildx build -f $(SRC)/Dockerfile.runner --push --provenance=false --platform $(PLATFORM) \
		--build-arg ARTEX_VERSION=$(VERSION) \
		-t $(REGISTRY)/artex-runner:$(VERSION) -t $(REGISTRY)/artex-runner:latest $(SRC)
	docker buildx build -f $(SRC)/Dockerfile.worker --push --provenance=false --platform $(PLATFORM) \
		-t $(REGISTRY)/artex-worker:$(VERSION) -t $(REGISTRY)/artex-worker:latest $(SRC)
	docker buildx build -f $(SRC)/Dockerfile.egress-proxy --push --provenance=false --platform $(PLATFORM) \
		-t $(REGISTRY)/artex-egress-proxy:$(VERSION) -t $(REGISTRY)/artex-egress-proxy:latest $(SRC)

chart: src
	mkdir -p $(CHART_DIR)
	helm package $(SRC)/deploy/helm/artex --version $(CHART_VERSION) --app-version $(VERSION) -d $(CHART_DIR)
	helm push $(CHART_DIR)/artex-$(CHART_VERSION).tgz $(CHART_REGISTRY)
