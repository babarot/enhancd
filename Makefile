SHELLS ?= bash zsh fish

.PHONY: test
test: ## Run the behavior tests on each shell in SHELLS
	@code=0; \
	for shell in $(SHELLS); do \
		echo "==> $$shell"; \
		TEST_SHELL=$$shell bats test || code=1; \
	done; \
	exit $$code
