REGISTRY := harbor.yanello.net/library
VERSION := 02cf653
REPO := https://github.com/davidnemec/bitwarden-to-keepass.git
COMMIT := 02cf6531ec0acd1f89e8cb59ffc3a840937ca8ff
PLATFORM := linux/amd64
SRC := .build/bitwarden-to-keepass

.PHONY: all build src

all: build

$(SRC)/.git:
	git clone $(REPO) $(SRC)

src: $(SRC)/.git
	git -C $(SRC) fetch --depth 1 origin $(COMMIT)
	git -C $(SRC) checkout --force FETCH_HEAD

build: src
	docker buildx build -f $(SRC)/Dockerfile --push --platform $(PLATFORM) \
		-t $(REGISTRY)/bitwarden-to-keepass:$(VERSION) $(SRC)
