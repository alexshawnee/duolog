PREFIX ?= $(HOME)/.local
CONFIG ?= $(or $(XDG_CONFIG_HOME),$(HOME)/.config)
THEMES := $(CONFIG)/duolog/themes

.PHONY: install uninstall

install:
	install -d "$(PREFIX)/bin" "$(THEMES)"
	install -m 755 duolog "$(PREFIX)/bin/duolog"
	install -m 644 themes/*.lua "$(THEMES)"

uninstall:
	rm -f "$(PREFIX)/bin/duolog"
	cd "$(THEMES)" && rm -f $(notdir $(wildcard themes/*.lua))
