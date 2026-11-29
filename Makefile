# Playground image helpers. Run `make` (or `make help`) to list targets.
#
#   make build                      # build aws-emulator-cdktn:dev locally
#   make up shell                   # boot it with systemd, open a laborant shell
#   make release V=v1.2.0           # tag + push -> GitHub Actions builds and pushes
#   make build P=<other-playground> # any target works for any playground dir

P     ?= aws-emulator-cdktn
V     ?= dev
OWNER ?= vianho
IMAGE := ghcr.io/$(OWNER)/playgrounds
REF   := $(IMAGE):$(P)-$(V)
CTR   := pg-$(P)

# Release versions are semver with a leading v: v1.2.3, or v1.2.3-rc.1 for a
# pre-release. No "+build" suffix: '+' isn't allowed in image tags.
SEMVER_RE := ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$$

# labctl installs outside PATH; the playground name is the manifest's `name:`
export PATH := $(HOME)/.iximiuz/labctl/bin:$(PATH)
PG_NAME = $(shell awk '/^name:/ {print $$2; exit}' $(P)/manifest.yaml)

.DEFAULT_GOAL := help
.PHONY: help build up shell logs down push release lint pg-update pg-start

help: ## List targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {printf "  %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo "  vars: P=$(P) V=$(V) -> $(REF)"

build: ## Build playground P locally (tag shown below)
	podman build --platform linux/amd64 --build-context scripts=scripts -t $(REF) $(P)

up: ## Boot the image with systemd, like iximiuz does (container pg-P)
	-podman rm -f $(CTR) >/dev/null 2>&1
	podman run -d --name $(CTR) --user root --systemd=always $(REF) /sbin/init
	@echo "waiting for systemd..."; sleep 5
	podman exec $(CTR) systemctl is-system-running || true

shell: ## Open a login shell as laborant in the running container
	podman exec -it -u laborant $(CTR) bash -l

logs: ## Show systemd failures and the last emulator logs
	podman exec $(CTR) systemctl --failed --no-pager
	podman exec $(CTR) journalctl -u aws-emulator -n 30 --no-pager

down: ## Remove the test container
	podman rm -f $(CTR)

push: ## Push the image by hand (CI normally does this; needs `podman login ghcr.io`)
	podman push $(REF)

release: ## Git-tag P/V and push it; GitHub Actions builds + pushes the image
	@echo "$(V)" | grep -Eq '$(SEMVER_RE)' || { echo "V must be semver like v1.2.3 (or v1.2.3-rc.1), got '$(V)'"; exit 1; }
	git tag $(P)/$(V)
	git push origin $(P)/$(V)

lint: ## Syntax-check scripts and lint the workflow
	@for f in scripts/*.sh $(P)/*.sh; do [ -f "$$f" ] && sh -n "$$f" && echo "ok  $$f"; done
	mise exec actionlint@latest -- actionlint .github/workflows/*.yml

pg-update: ## Upload P/manifest.yaml to iximiuz (labctl playground update)
	labctl playground update $(PG_NAME) -f $(P)/manifest.yaml

pg-start: ## Start a session of playground P and open it
	labctl playground start $(PG_NAME) --open
