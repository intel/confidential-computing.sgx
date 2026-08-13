/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "se_time_stub.h"

#include "se_time.h"

namespace {
uint64_t g_ticks = 0;
}

void se_time_stub_reset(void)
{
    g_ticks = 0;
}

uint64_t se_time_stub_ticks_taken(void)
{
    return g_ticks;
}

extern "C" uint64_t se_get_tick_count_freq(void)
{
    return SE_TIME_STUB_FREQ;
}

extern "C" uint64_t se_get_tick_count(void)
{
    return g_ticks++;
}

extern "C" void se_sleep(uint32_t /*milli_seconds*/)
{
}
