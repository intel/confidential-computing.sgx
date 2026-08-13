# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause

SGX_SDK ?= /opt/intel/sgxsdk

# Overridable so a component can build tests whose sources live with the code
# under test rather than next to this Makefile.
TEST_PATH     ?= .
EXTERNAL_PATH := $(ROOT_PATH)/external/dcap_source/external
GTEST_PATH    := $(EXTERNAL_PATH)/gtest/build
# [SDK-X-REPO-INCLUDE] The production targets pull these headers out of the SDK
# submodule as well.
SDK_INTERNAL_INC := $(ROOT_PATH)/sdk/common/inc/internal

BUILD_PATH := ./build
DEST_PATH  := $(BUILD_PATH)/release
ifeq ($(DEBUG), 1)
    DEST_PATH := $(BUILD_PATH)/debug
endif

OBJ_PATH      := $(DEST_PATH)/obj
BIN_PATH      := $(DEST_PATH)/bin
OBJ_TEST_PATH := $(OBJ_PATH)/test
OBJ_MOCK_PATH := $(OBJ_PATH)/mock
OBJ_SRC_PATH  := $(OBJ_PATH)/src

SRC_TEST ?= $(wildcard $(TEST_PATH)/*.cpp)
SRC_MOCK := $(wildcard $(TEST_PATH)/mock/*.cpp)

OBJS_TEST := $(patsubst $(TEST_PATH)/%.cpp,$(OBJ_TEST_PATH)/%.o,$(SRC_TEST))
OBJS_MOCK := $(patsubst $(TEST_PATH)/mock/%.cpp,$(OBJ_MOCK_PATH)/%.o,$(SRC_MOCK))
OBJS_SRC  := $(patsubst $(SRC_PATH)/%.cpp,$(OBJ_SRC_PATH)/%.o,$(SRC_UNDER_TEST))
# Recursive, so a test Makefile can append to EXTRA_OBJS after this include and
# still use the paths derived here.
OBJS       = $(OBJS_TEST) $(OBJS_MOCK) $(OBJS_SRC) $(EXTRA_OBJS)

SRC_INCLUDE  := $(INCLUDE) -I$(SDK_INTERNAL_INC) -isystem$(SGX_SDK)/include
TEST_INCLUDE := $(SRC_INCLUDE) -I$(TEST_PATH) -isystem$(GTEST_PATH)/include

# gmock_main provides main(); it has to precede the libraries it pulls from.
LD_GTEST := -L$(GTEST_PATH)/lib -lgmock_main -lgmock -lgtest

WARNINGS := -Wall -Wextra -Winit-self -Wpointer-arith -Wreturn-type \
            -Waddress -Wsequence-point -Wformat-security \
            -Wmissing-include-dirs -Wfloat-equal -Wundef -Wshadow \
            -Wcast-align -Wredundant-decls

# -fcf-protection needs GCC 8; buildenv.mk gates the product build the same way.
CXX ?= g++
CXX_VERSION_MAJOR := $(shell $(CXX) -dumpversion | cut -f1 -d.)
CET_FLAGS := $(shell [ "$(CXX_VERSION_MAJOR)" -ge 8 ] 2>/dev/null && echo -fcf-protection)

include $(ROOT_PATH)/coverage.mk

CXXFLAGS := -std=c++17 -fPIE -fPIC -Wnon-virtual-dtor -fstack-protector \
            -ffunction-sections $(CET_FLAGS) $(WARNINGS) \
            $(TEST_CXXFLAGS) $(COVERAGE_CXXFLAGS)
LDFLAGS  := $(TEST_LDFLAGS) -lpthread -ldl $(COVERAGE_LDFLAGS)

.PHONY: all test clean gtest check-prereqs

# Two phases: the object rules need the gtest headers to exist already.
all: gtest
	+$(MAKE) $(BIN_PATH)/UnitTests

test: all
	$(BIN_PATH)/UnitTests --gtest_output=xml:$(BIN_PATH)/report.xml

gtest: check-prereqs
	+$(MAKE) -C $(EXTERNAL_PATH)

check-prereqs:
	@test -d $(SGX_SDK)/include || { \
	    echo "SGX SDK headers not found in $(SGX_SDK)/include;"; \
	    echo "install the SDK or point SGX_SDK at it."; exit 1; }
	@test -d $(SDK_INTERNAL_INC) || { \
	    echo "SDK internal headers not found ($(SDK_INTERNAL_INC));"; \
	    echo "run 'git submodule update --init sdk' in the repository root."; exit 1; }
	@for f in $(PREREQ_FILES); do test -e "$$f" || { \
	    echo "prerequisite not found ($$f);"; \
	    echo "run ./download_prebuilt_dcap.sh in the repository root."; exit 1; }; done

clean:
	rm -rf $(BUILD_PATH)

# Prerequisites are expanded as the rule is read, when a test Makefile has not
# yet had a chance to set EXTRA_OBJS; the second expansion sees the full list.
.SECONDEXPANSION:

$(BIN_PATH)/UnitTests: $$(OBJS) | $(BIN_PATH)
	$(CXX) $(CXXFLAGS) $(OBJS) $(LD_GTEST) $(LDFLAGS) -o $@

$(OBJ_TEST_PATH)/%.o: $(TEST_PATH)/%.cpp | $(OBJ_TEST_PATH)
	$(CXX) -c $(CXXFLAGS) $(TEST_INCLUDE) $< -o $@

$(OBJ_MOCK_PATH)/%.o: $(TEST_PATH)/mock/%.cpp | $(OBJ_MOCK_PATH)
	$(CXX) -c $(CXXFLAGS) $(TEST_INCLUDE) $< -o $@

$(OBJ_SRC_PATH)/%.o: $(SRC_PATH)/%.cpp | $(OBJ_SRC_PATH)
	$(CXX) -c $(CXXFLAGS) $(SRC_INCLUDE) $< -o $@

$(BIN_PATH) $(OBJ_TEST_PATH) $(OBJ_MOCK_PATH) $(OBJ_SRC_PATH):
	@mkdir -p $@

# After `all`, so the `coverage` target it brings in does not take over as the
# default goal.
include $(ROOT_PATH)/coverage-report.mk
