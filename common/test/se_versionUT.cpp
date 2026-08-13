/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <cstdint>
#include <string>

#include "se_version.h"

#include "gtest/gtest.h"

namespace {

// A version string is <major>.<minor>.<revision>.<build>, all decimal.
bool IsWellFormedVersion(const std::string &version)
{
    int fields = 1;
    bool digit_in_field = false;

    for (const char c : version)
    {
        if (c == '.')
        {
            if (!digit_in_field)
                return false;
            digit_in_field = false;
            ++fields;
        }
        else if (c >= '0' && c <= '9')
        {
            digit_in_field = true;
        }
        else
        {
            return false;
        }
    }

    return fields == 4 && digit_in_field;
}

TEST(SeVersion, PacksMajorMinorAndRevisionIntoOneWord)
{
    EXPECT_EQ(UINT64_C(0x0000000100020003), MAKE_VERSION_UINT(1, 2, 3));

    // The fields must not bleed into each other at their upper bounds.
    EXPECT_EQ(UINT64_C(0x000000000000FFFF), MAKE_VERSION_UINT(0, 0, 0xFFFF));
    EXPECT_EQ(UINT64_C(0x00000000FFFF0000), MAKE_VERSION_UINT(0, 0xFFFF, 0));
}

TEST(SeVersion, VersionUintIsBuiltFromTheDeclaredFields)
{
    EXPECT_EQ(MAKE_VERSION_UINT(SGX_MAJOR_VERSION, SGX_MINOR_VERSION, SGX_REVISION_VERSION),
              VERSION_UINT);
}

TEST(SeVersion, StrfileverAgreesWithTheDeclaredFields)
{
    const std::string expected_prefix = std::to_string(SGX_MAJOR_VERSION) + "." +
                                        std::to_string(SGX_MINOR_VERSION) + "." +
                                        std::to_string(SGX_REVISION_VERSION) + ".";

    const std::string actual(STRFILEVER);
    EXPECT_EQ(expected_prefix, actual.substr(0, expected_prefix.size()))
        << "STRFILEVER is " << actual << ", which does not match SGX_MAJOR/MINOR/REVISION_VERSION";
    EXPECT_TRUE(IsWellFormedVersion(actual)) << actual;
}

TEST(SeVersion, ComponentVersionsAreWellFormed)
{
    EXPECT_TRUE(IsWellFormedVersion(UAE_SERVICE_VERSION)) << UAE_SERVICE_VERSION;
    EXPECT_TRUE(IsWellFormedVersion(URTS_VERSION)) << URTS_VERSION;
    EXPECT_TRUE(IsWellFormedVersion(ENCLAVE_COMMON_VERSION)) << ENCLAVE_COMMON_VERSION;
    EXPECT_TRUE(IsWellFormedVersion(QUOTE_EX_VERSION)) << QUOTE_EX_VERSION;
    EXPECT_TRUE(IsWellFormedVersion(PCE_VERSION)) << PCE_VERSION;
}

}  // namespace
