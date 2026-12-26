BLOOD ?= $(or $(wildcard $(HOME)/.blood/bin/blood),blood)

.PHONY: app test

app:
	./build.sh

test:
	$(BLOOD) check
	$(BLOOD) lint src tests
	BLOOD_NO_VERDICT_CACHE=1 $(BLOOD) test --engine native
	mkdir -p .build
	clang -std=c23 -fobjc-arc -Wall -Wextra -Werror -framework AppKit -framework Carbon tests/mac.m -o .build/test-mac
	.build/test-mac
