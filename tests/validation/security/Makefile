# SiCE security tests: short names for run_security_tests.sh

RUN := ./run_security_tests.sh

.PHONY: all input memory concurrency static valgrind clean help

all:
	$(RUN)

input memory concurrency valgrind:
	$(RUN) --category $@

static:
	$(RUN) --category static_analysis

clean:
	rm -f results/*.log results/clang-tidy-report.txt

help:
	@echo "Targets: all input memory concurrency static valgrind clean"
