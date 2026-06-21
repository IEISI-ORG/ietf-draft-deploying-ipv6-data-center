SOURCE = draft-martin-deploying-ipv6-data-center.md
VERSION := $(shell grep -E '^value = "draft-martin-deploying-ipv6-data-center-' $(SOURCE) | sed -n 's/.*-\([0-9][0-9]\)".*/\1/p')
DRAFT = draft-martin-deploying-ipv6-data-center-$(VERSION)

GOPATH := $(shell go env GOPATH 2>/dev/null)
VENV := $(CURDIR)/.venv
PYTHON := $(shell command -v python3.12 2>/dev/null || command -v python3 2>/dev/null)

MMARK := $(GOPATH)/bin/mmark
XML2RFC := $(VENV)/bin/xml2rfc
CODESPELL := $(VENV)/bin/codespell
NPX := $(shell command -v npx 2>/dev/null)
LYCHEE := $(shell command -v lychee 2>/dev/null)

all: deps $(DRAFT).xml $(DRAFT).txt $(DRAFT).html

deps: $(MMARK) $(XML2RFC)

$(MMARK):
	@test -n "$(GOPATH)" || { echo "Go is not installed. See https://go.dev/dl/"; exit 1; }
	go install github.com/mmarkdown/mmark/v2@latest

$(XML2RFC):
	@test -n "$(PYTHON)" || { echo "Python 3 is not installed."; exit 1; }
	$(PYTHON) -m venv $(VENV)
	$(VENV)/bin/pip install --upgrade pip xml2rfc

$(CODESPELL): $(XML2RFC)
	$(VENV)/bin/pip install --upgrade codespell

$(DRAFT).xml: $(SOURCE) $(MMARK) scripts/fix-mmark-xml.py
	$(MMARK) $< > $@.tmp
	$(PYTHON) scripts/fix-mmark-xml.py $@.tmp
	mv $@.tmp $@

$(DRAFT).txt: $(DRAFT).xml $(XML2RFC)
	$(XML2RFC) $< --text -o $@

$(DRAFT).html: $(DRAFT).xml $(XML2RFC)
	$(XML2RFC) $< --html -o $@

lint: $(DRAFT).xml
	@command -v idnits >/dev/null || { \
		echo "idnits not found. Install with: npm install -g @ietf-tools/idnits"; \
		exit 1; \
	}
	idnits $<

# Lint the Markdown source with markdownlint-cli2 (config: .markdownlint-cli2.jsonc).
lint-md:
	@test -n "$(NPX)" || { echo "npx not found. Install Node.js 20+: https://nodejs.org/"; exit 1; }
	$(NPX) --yes markdownlint-cli2

# Spell-check the source and docs with codespell (config: .codespellrc).
lint-spell: $(CODESPELL)
	$(CODESPELL) .

# Check external links in the rendered draft and README (config: lychee.toml).
lint-links: $(DRAFT).html
	@test -n "$(LYCHEE)" || { echo "lychee not found. Install: https://github.com/lycheeverse/lychee#installation"; exit 1; }
	$(LYCHEE) $(DRAFT).html README.md

# Run every lint: idnits (XML nits), Markdown, spelling, and links.
lint-all: lint lint-md lint-spell lint-links

clean:
	rm -f draft-martin-deploying-ipv6-data-center-*.xml draft-martin-deploying-ipv6-data-center-*.txt draft-martin-deploying-ipv6-data-center-*.html

clean-all: clean
	rm -rf $(VENV)

.PHONY: all deps lint lint-md lint-spell lint-links lint-all clean clean-all
