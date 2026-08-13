# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause

ROOT_PATH     := ../../../../../..
SRC_PATH      := ../../../source/oal/linux
AESM_SRC_PATH := $(SRC_PATH)/../..

# Kept explicit rather than a wildcard over ../, so that adding a file to the
# OAL does not silently pull unrelated dependencies into the test link.
SRC_UNDER_TEST := $(SRC_PATH)/aesm_util.cpp \
                  $(SRC_PATH)/persistent_storage_table.cpp

INCLUDE := -I$(AESM_SRC_PATH)/common \
           -I$(AESM_SRC_PATH)/common/oal \
           -I$(ROOT_PATH)/psw/ae/inc \
           -I$(ROOT_PATH)/common/inc/internal

# Last, not first: unittest.mk consumes the variables above. Its pattern rules
# bake in SRC_PATH/TEST_PATH as they are read, so they must be final by now.
include $(ROOT_PATH)/unittest.mk
