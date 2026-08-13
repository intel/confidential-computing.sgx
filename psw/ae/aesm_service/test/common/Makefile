# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause

ROOT_PATH := ../../../../..
SRC_PATH  := $(ROOT_PATH)/common/src

# common/ carries no build files, so its tests are built by aesm_service - the
# component that compiles sgx_profile.cpp, through prof_fun.h and PROFILE=1.
TEST_PATH := $(ROOT_PATH)/common/test

SRC_UNDER_TEST := $(SRC_PATH)/sgx_profile.cpp

INCLUDE := -I$(ROOT_PATH)/common/inc/internal

# sgx_profile.cpp compiles to nothing unless _PROFILE_ is defined; the tests
# need the same definition to see the PROFILE_* macros.
TEST_CXXFLAGS := -D_PROFILE_

# Last, not first: unittest.mk consumes the variables above. Its pattern rules
# bake in SRC_PATH/TEST_PATH as they are read, so they must be final by now.
include $(ROOT_PATH)/unittest.mk
