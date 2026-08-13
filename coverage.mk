# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause

ifeq ($(COVERAGE),1)
    # -O0 and the no-inline flags keep the branch counters attached to the
    # source lines as written; otherwise gcov collapses branches and the
    # reported numbers stop matching the code. -U_FORTIFY_SOURCE because
    # glibc's fortified wrappers need optimisation and warn at -O0.
    COVERAGE_CFLAGS   := -O0 -g -U_FORTIFY_SOURCE --coverage \
                         -fno-inline -fno-inline-small-functions
    # -fno-default-inline is rejected by the C frontend.
    COVERAGE_CXXFLAGS := $(COVERAGE_CFLAGS) -fno-default-inline
    COVERAGE_LDFLAGS  := --coverage
endif

# Here rather than in coverage-report.mk, so a Makefile that drives lcov itself
# can reuse these without also inheriting a `coverage` target.
LCOV     ?= lcov
GENHTML  ?= genhtml
LCOV_RC  ?= --rc branch_coverage=1
LCOV_IGN ?= --ignore-errors unused,empty,format,inconsistent,mismatch,negative,source
