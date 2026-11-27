.PHONY: build run clean check legacy-build

build:
	./scripts/build-iso.sh

run:
	./scripts/run-vm.sh

clean:
	./scripts/clean.sh

check:
	./scripts/validate-profile.sh

legacy-build:
	$(MAKE) -C legacy/hobby-kernel
