/*
 * Copyright(c) 2011-2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef _SE_VERSION_H_
#define _SE_VERSION_H_

#define STRFILEVER    "2.30.101.1"
#define SGX_MAJOR_VERSION       2
#define SGX_MINOR_VERSION       30
#define SGX_REVISION_VERSION    101
#define MAKE_VERSION_UINT(major,minor,rev)  (((uint64_t)major)<<32 | ((uint64_t)minor) << 16 | rev)
#define VERSION_UINT        MAKE_VERSION_UINT(SGX_MAJOR_VERSION, SGX_MINOR_VERSION, SGX_REVISION_VERSION)

#define COPYRIGHT      "Copyright (C) 2026 Intel Corporation"

#define UAE_SERVICE_VERSION       "2.3.225.0"
#define QUOTE_EX_VERSION          "1.1.127.0"

#define PCE_VERSION               "1.27.100.1"

// Minimum AE wrapper (libsgx-qe3-logic, libsgx-pce-logic) version required by SGX packages.
#define MIN_AE_WRAPPER_VERSION  "1.27"

#endif
