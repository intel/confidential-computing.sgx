# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause

ROOT_PATH := ../../../../..
SRC_PATH  := ../../source/utils
AESM_PATH := $(SRC_PATH)/..

OPENSSL_PATH := $(ROOT_PATH)/prebuilt/dcap/openssl
SDK_SRC_PATH := $(ROOT_PATH)/sdk/common/src

# Kept explicit rather than a wildcard over ../, so that adding a file to
# `utils` does not silently pull unrelated dependencies into the test link.
SRC_UNDER_TEST := $(SRC_PATH)/crypto_sha256_msg.cpp \
                  $(SRC_PATH)/crypto_aes_gcm.cpp \
                  $(SRC_PATH)/crypto_ecc.cpp

INCLUDE := -I$(AESM_PATH)/common \
           -I$(AESM_PATH)/common/oal \
           -I$(AESM_PATH)/../../inc \
           -isystem$(OPENSSL_PATH)/inc

LD_OPENSSL   := $(OPENSSL_PATH)/lib/linux64/libcrypto.a
PREREQ_FILES := $(LD_OPENSSL)

TEST_CXXFLAGS := -Wconversion
TEST_LDFLAGS  := $(LD_OPENSSL)

# Last, not first: unittest.mk consumes the variables above. Its pattern rules
# bake in SRC_PATH/TEST_PATH as they are read, so they must be final by now.
#
# [SDK-X-REPO-INCLUDE] memset_s() lives in the SDK submodule; the production
# `utils` target compiles it straight from there as well. It is a dependency of
# the code under test, not code under test itself, so it is built without the
# strict warning set and without coverage flags.
include $(ROOT_PATH)/unittest.mk

OBJ_SDK_PATH := $(OBJ_PATH)/sdk
EXTRA_OBJS   := $(OBJ_SDK_PATH)/sgx_memset_s.o

$(OBJ_SDK_PATH)/%.o: $(SDK_SRC_PATH)/%.cpp | $(OBJ_SDK_PATH)
	$(CXX) -c -std=c++17 -fPIE -fPIC $(SRC_INCLUDE) $< -o $@

$(OBJ_SDK_PATH):
	@mkdir -p $@
