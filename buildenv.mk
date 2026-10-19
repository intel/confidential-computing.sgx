#
# Copyright(c) 2011-2026 Intel Corporation
#
# SPDX-License-Identifier: BSD-3-Clause
#

# -----------------------------------------------------------------------------
# Function : parent-dir
# Arguments: 1: path
# Returns  : Parent dir or path of $1, with final separator removed.
# -----------------------------------------------------------------------------
parent-dir = $(patsubst %/,%,$(dir $(1:%/=%)))

# -----------------------------------------------------------------------------
# Macro    : my-dir
# Returns  : the directory of the current Makefile
# Usage    : $(my-dir)
# -----------------------------------------------------------------------------
my-dir = $(realpath $(call parent-dir,$(lastword $(MAKEFILE_LIST))))


ROOT_DIR              := $(call my-dir)
ifneq ($(words $(subst :, ,$(ROOT_DIR))), 1)
  $(error main directory cannot contain spaces nor colons)
endif


#--------------------------------------------------------------------------------------
# Function: get_distr_info
# Arguments: 1: the grep keyword to be searched from /etc/os-release
# Returns: Return the value for the Linux distribution info corresponding to the keyword
#---------------------------------------------------------------------------------------
get_distr_info = $(patsubst "%",%,$(shell grep $(1) /etc/os-release 2> /dev/null | awk -F'=' '{print $$2}'))

DISTR_ID := $(call get_distr_info, '^ID=')
DISTR_VER := $(call get_distr_info, '^VERSION_ID=')

#--------------------------------------------------------------------------------------
# Function: get_full_version
# Arguments: 1: the version name of library
# Returns: Return the full version.
#---------------------------------------------------------------------------------------
get_full_version = $(shell awk '$$2 ~ /$1/ { print substr($$3, 2, length($$3) - 2); }' $(COMMON_DIR)/inc/internal/se_version.h)

#--------------------------------------------------------------------------------------
# Function: get_major_version
# Arguments: 1: the version name of library
# Returns: Return the major version.
#---------------------------------------------------------------------------------------
get_major_version = $(word 1,$(subst ., ,$(call get_full_version,$1)))

COMMON_DIR            := $(ROOT_DIR)/common
LINUX_EXTERNAL_DIR    := $(ROOT_DIR)/external
LINUX_PSW_DIR         := $(ROOT_DIR)/psw
LINUX_SDK_DIR         := $(ROOT_DIR)/sdk
SDK_COMMON_DIR        := $(LINUX_SDK_DIR)/common
LINUX_UNITTESTS       := $(ROOT_DIR)/unittests
DCAP_DIR              := $(LINUX_EXTERNAL_DIR)/dcap_source
SE_VERSION_FILE       := $(COMMON_DIR)/inc/internal/se_version.h
SGX_VERSION           := $(call get_full_version,STRFILEVER)
# Minimum AE wrapper (libsgx-qe3-logic, libsgx-pce-logic) version required by
# SGX packages; overridable individually on the command line
# (e.g. make MIN_QE3_LOGIC_VER=1.28 or make MIN_PCE_LOGIC_VER=1.28).
# Exported so that installer build.sh scripts inherit them and skip the awk fallback.
MIN_AE_WRAPPER_VER    := $(call get_full_version,MIN_AE_WRAPPER_VERSION)
MIN_QE3_LOGIC_VER     ?= $(MIN_AE_WRAPPER_VER)
MIN_PCE_LOGIC_VER     ?= $(MIN_AE_WRAPPER_VER)

export MIN_QE3_LOGIC_VER
export MIN_PCE_LOGIC_VER

CP    := cp -f
LN    := ln -sf
MKDIR := mkdir -p
STRIP := strip
OBJCOPY := objcopy
NIPX := .nipx
NIPD := .nipd
NIPRODT := .niprod
CC ?= gcc

CC_VERSION := $(shell $(CC) -dumpversion)
CC_VERSION_MAJOR := $(shell echo $(CC_VERSION) | cut -f1 -d.)
CC_VERSION_MINOR := $(shell echo $(CC_VERSION) | cut -f2 -d.)
CC_NO_LESS_THAN_8 := $(shell [ $(CC_VERSION_MAJOR) -ge 8 ] && echo 1 || echo 0)
CC_NO_LESS_THAN_12 := $(shell [ $(CC_VERSION_MAJOR) -ge 12 ] && echo 1 || echo 0)

ifeq ($(CC_NO_LESS_THAN_12), 1)
    FORTIFY_SOURCE_VAL := 3
else
    FORTIFY_SOURCE_VAL := 2
endif

# clean the content of 'INCLUDE' - this variable will be set by vcvars32.bat
# thus it will cause build error when this variable is used by our Makefile,
# when compiling the code under Cygwin tainted by MSVC environment settings.
INCLUDE :=

# this will return the path to the file that included the buildenv.mk file
CUR_DIR := $(realpath $(call parent-dir,$(lastword $(wordlist 2,$(words $(MAKEFILE_LIST)),x $(MAKEFILE_LIST)))))

ifdef DEBUG
    COMMON_FLAGS += -O0 -ggdb -DDEBUG -UNDEBUG
    COMMON_FLAGS += -DSE_DEBUG_LEVEL=SE_TRACE_DEBUG
else
    COMMON_FLAGS += -O2 -D_FORTIFY_SOURCE=$(FORTIFY_SOURCE_VAL) -UDEBUG -DNDEBUG
endif

ifdef SE_SIM
    COMMON_FLAGS += -DSE_SIM
endif

ifdef SERVTD_ATTEST
    COMMON_FLAGS += -DSERVTD_ATTEST
endif

ifeq ($(CC_NO_LESS_THAN_8), 1)
    COMMON_FLAGS += -fstack-clash-protection
endif

COMMON_FLAGS += -ffunction-sections -fdata-sections -fstack-protector-strong -D_GLIBCXX_ASSERTIONS

# turn on compiler warnings as much as possible
COMMON_FLAGS += -Wall -Wextra -Winit-self -Wpointer-arith -Wreturn-type \
		-Waddress -Wsequence-point -Wformat-security \
		-Wmissing-include-dirs -Wfloat-equal -Wundef -Wshadow \
		-Wcast-align -Wconversion -Wredundant-decls -Wimplicit-fallthrough

# additional warnings flags for C
CFLAGS += -Wjump-misses-init -Wstrict-prototypes -Wunsuffixed-float-constants

# additional warnings flags for C++
CXXFLAGS += -Wnon-virtual-dtor

CXXFLAGS += -std=c++17

.DEFAULT_GOAL := all
# this turns off the RCS / SCCS implicit rules of GNU Make
% : RCS/%,v
% : RCS/%
% : %,v
% : s.%
% : SCCS/s.%

# If a rule fails, delete $@.
.DELETE_ON_ERROR:

HOST_FILE_PROGRAM := file

UNAME := $(shell uname -m)
ifneq (,$(findstring 86,$(UNAME)))
    HOST_ARCH := x86
    ifneq (,$(shell $(HOST_FILE_PROGRAM) -L $(SHELL) | grep 'x86[_-]64'))
        HOST_ARCH := x86_64
    endif
else
    $(info Unknown host CPU architecture $(UNAME))
    $(error Aborting)
endif

BUILD_DIR := $(ROOT_DIR)/build/linux

ifeq "$(findstring __INTEL_COMPILER, $(shell $(CC) -E -dM -xc /dev/null))" "__INTEL_COMPILER"
  ifeq ($(shell test -f /usr/bin/dpkg; echo $$?), 0)
    ADDED_INC := -I /usr/include/$(shell dpkg-architecture -qDEB_BUILD_MULTIARCH)
  endif
endif

ARCH := $(HOST_ARCH)
ifeq "$(findstring -m32, $(CXXFLAGS))" "-m32"
  ARCH := x86
endif

ifeq ($(ARCH), x86)
COMMON_FLAGS += -DITT_ARCH_IA32
else
COMMON_FLAGS += -DITT_ARCH_IA64
endif


CET_FLAGS :=
# Link-time companion to CET_FLAGS: forces the psABI CET property (IBT + SHSTK)
# into the output .note.gnu.property regardless of the input objects, so the
# shipped untrusted binaries always advertise CET (see the COMMON_LDFLAGS use
# below for why the compile-time -fcf-protection alone is not enough).
CET_LDFLAGS :=
ifeq ($(CC_NO_LESS_THAN_8), 1)
    CET_FLAGS += -fcf-protection
    CET_LDFLAGS += -Wl,-z,ibt -Wl,-z,shstk
endif

CFLAGS   += $(COMMON_FLAGS)
CXXFLAGS += $(COMMON_FLAGS)

# Enable the security flags
COMMON_LDFLAGS := -Wl,-z,relro,-z,now,-z,noexecstack

# mitigation options
MITIGATION_INDIRECT ?= 0
MITIGATION_RET ?= 0
MITIGATION_C ?= 0
MITIGATION_ASM ?= 0
MITIGATION_AFTERLOAD ?= 0
MITIGATION_LIB_PATH :=

ifeq ($(MITIGATION-CVE-2020-0551), LOAD)
    MITIGATION_C := 1
    MITIGATION_ASM := 1
    MITIGATION_INDIRECT := 1
    MITIGATION_RET := 1
    MITIGATION_AFTERLOAD := 1
    MITIGATION_LIB_PATH := cve_2020_0551_load
else ifeq ($(MITIGATION-CVE-2020-0551), CF)
    MITIGATION_C := 1
    MITIGATION_ASM := 1
    MITIGATION_INDIRECT := 1
    MITIGATION_RET := 1
    MITIGATION_AFTERLOAD := 0
    MITIGATION_LIB_PATH := cve_2020_0551_cf
endif

ifeq ($(MITIGATION_C), 1)
ifeq ($(MITIGATION_INDIRECT), 1)
    MITIGATION_CFLAGS += -mindirect-branch-register
endif
ifeq ($(MITIGATION_RET), 1)
ifeq ($(CC_NO_LESS_THAN_8), 1)
    MITIGATION_CFLAGS += -fcf-protection=none
endif
    MITIGATION_CFLAGS += -mfunction-return=thunk-extern
endif
endif

ifeq ($(MITIGATION_ASM), 1)
ifneq ($(filter-out clean distclean,$(or $(MAKECMDGOALS),all)),)
    mitigation_toolchain_check := $(shell $(ROOT_DIR)/build-scripts/check-lvi-mitigation-toolchain.sh $(CC) >&2)
ifneq ($(.SHELLSTATUS),0)
    $(error SGX LVI mitigation toolchain check failed for CC=$(CC))
endif
    mitigation_toolchain_check := $(shell $(ROOT_DIR)/build-scripts/check-lvi-mitigation-toolchain.sh $(CXX) >&2)
ifneq ($(.SHELLSTATUS),0)
    $(error SGX LVI mitigation toolchain check failed for CXX=$(CXX))
endif
endif
    MITIGATION_ASFLAGS += -fno-plt
ifeq ($(MITIGATION_AFTERLOAD), 1)
    MITIGATION_ASFLAGS += -Wa,-mlfence-after-load=yes -Wa,-mlfence-before-indirect-branch=memory
else
    MITIGATION_ASFLAGS += -Wa,-mlfence-before-indirect-branch=all
endif
ifeq ($(MITIGATION_RET), 1)
    MITIGATION_ASFLAGS += -Wa,-mlfence-before-ret=shl
endif
endif

MITIGATION_CFLAGS += $(MITIGATION_ASFLAGS)

# fcf-protection is not compatible with MITIGATION
ifneq ($(MITIGATION_RET), 1)
    CFLAGS   += $(CET_FLAGS)
    CXXFLAGS += $(CET_FLAGS)
endif

# Optional: the QA tests include this file from their own trees, where ROOT_DIR
# is not the repository root and there is nothing to instrument.
-include $(ROOT_DIR)/coverage.mk
CFLAGS         += $(COVERAGE_CFLAGS)
CXXFLAGS       += $(COVERAGE_CXXFLAGS)
COMMON_LDFLAGS += $(COVERAGE_LDFLAGS)

# Force the CET property at link time on the untrusted binaries. -fcf-protection
# only marks our own objects; the linker's psABI AND-merge still drops IBT/SHSTK
# from the final note whenever *any* input lacks the property - e.g. an
# un-instrumented third-party static lib (librdrand, ittnotify) or a glibc CRT
# startup object that the distro did not CET-mark. Whether that happens varies by
# toolchain (glibc CRT marking, and the binutils x86-used-note default that
# stamps a property-only note onto un-instrumented objects), so the note is
# present on some distros and absent on others. -Wl,-z,ibt -Wl,-z,shstk makes it
# deterministic. Enclave links filter this back out below, keeping trusted code
# CET-free by design. The CVE-2020-0551 mitigation flavors compile with
# -fcf-protection=none (no endbr), so the note must not be forced there - a binary
# advertising IBT/SHSTK without endbr would fault under IBT enforcement; gate on
# the same MITIGATION_RET condition that governs CET_FLAGS above.
ifneq ($(MITIGATION_RET), 1)
COMMON_LDFLAGS += $(CET_LDFLAGS)
endif

# Compiler and linker options for an Enclave
#
# We are using '--export-dynamic' so that `g_global_data_sim' etc.
# will be exported to dynamic symbol table.
#
# When `pie' is enabled, the linker (both BFD and Gold) under Ubuntu 14.04
# will hide all symbols from dynamic symbol table even if they are marked
# as `global' in the LD version script.
ENCLAVE_CFLAGS   = -ffreestanding -nostdinc -fvisibility=hidden -fpie -fno-strict-overflow -fno-delete-null-pointer-checks
ENCLAVE_CXXFLAGS = $(ENCLAVE_CFLAGS) -nostdinc++
# Enclaves cannot link libgcov, so --coverage never belongs here even when the
# untrusted part of the same build is instrumented.
ENCLAVE_LDFLAGS  = $(ENC_LDFLAGS) $(filter-out --coverage $(CET_LDFLAGS),$(COMMON_LDFLAGS)) -Wl,-Bstatic -Wl,-Bsymbolic -Wl,--no-undefined \
                   -Wl,-pie,-eenclave_entry -Wl,--export-dynamic  \
                   -Wl,--defsym,__ImageBase=0

ENCLAVE_CFLAGS += $(MITIGATION_CFLAGS)
ENCLAVE_ASFLAGS = $(MITIGATION_ASFLAGS)

# We have below choices as to the crypto lib used in the SDK (passed-on to the SDK build)
#   crypto - SGXSSL (0), IPP crypto (1) [default]
#
# See: sdk/buildenv.mk for details.

# Default: IPP crypto + open sourced string + open sourced math (1). Set USE_OPT_LIBS=0 to use SGXSSL.
USE_OPT_LIBS ?= 1

IPP_SUBDIR = no_mitigation
ifeq ($(MITIGATION-CVE-2020-0551), LOAD)
    IPP_SUBDIR = cve_2020_0551_load
else ifeq ($(MITIGATION-CVE-2020-0551), CF)
    IPP_SUBDIR = cve_2020_0551_cf
endif


######## SGX SDK Settings ########
SGX_SDK ?= /opt/intel/sgxsdk
SGX_HEADER_DIR ?= $(SGX_SDK)/include

ifeq ($(ARCH), x86)
    SGX_COMMON_CFLAGS := -m32
    SGX_LIB_DIR := $(SGX_SDK)/lib
    SGX_BIN_DIR := $(SGX_SDK)/bin/x86
else
    SGX_COMMON_CFLAGS := -m64
    SGX_LIB_DIR := $(SGX_SDK)/lib64/$(MITIGATION_LIB_PATH)
    SGX_BIN_DIR := $(SGX_SDK)/bin/x64
endif
