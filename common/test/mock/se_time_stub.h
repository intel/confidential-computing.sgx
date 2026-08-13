/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef SE_TIME_STUB_H
#define SE_TIME_STUB_H

#include <stdint.h>

/* Frequency reported by se_get_tick_count_freq(). */
#define SE_TIME_STUB_FREQ 1000000u

/* Restarts the tick counter, so the first se_get_tick_count() returns 0. */
void se_time_stub_reset(void);

/* Number of se_get_tick_count() calls since the last reset. */
uint64_t se_time_stub_ticks_taken(void);

#endif
