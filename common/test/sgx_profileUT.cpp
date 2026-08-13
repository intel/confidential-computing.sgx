/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

#include "sgx_profile.h"

#include "mock/se_time_stub.h"

#include "gtest/gtest.h"

// Internal helper of sgx_profile.cpp; not declared in the public header.
std::string get_prof_fun_name(const char *s);

namespace {

class SgxProfile : public ::testing::Test
{
protected:
    void SetUp() override
    {
        se_time_stub_reset();
        profile_init();
        m_path = ::testing::TempDir() + "/sgx_profileUT.csv";
        std::remove(m_path.c_str());
    }

    void TearDown() override
    {
        std::remove(m_path.c_str());
    }

    std::vector<std::string> WriteAndReadBack()
    {
        profile_output(m_path.c_str());

        std::ifstream file(m_path.c_str());
        EXPECT_TRUE(file.is_open()) << "profile_output did not create " << m_path;

        std::vector<std::string> lines;
        std::string line;
        while (std::getline(file, line))
            lines.push_back(line);
        return lines;
    }

    std::string m_path;
};

TEST_F(SgxProfile, WritesFrequencyAndColumnHeader)
{
    const std::vector<std::string> lines = WriteAndReadBack();

    ASSERT_EQ(2u, lines.size());
    std::ostringstream expected_freq;
    expected_freq << "freq: " << SE_TIME_STUB_FREQ;
    EXPECT_EQ(expected_freq.str(), lines[0]);
    EXPECT_EQ("tag,start_cycle,end_cycle", lines[1]);
}

TEST_F(SgxProfile, WritesOneRowPerMatchedPairInStartOrder)
{
    PROFILE_START("first");
    PROFILE_END("first");
    PROFILE_START("second");
    PROFILE_END("second");

    const std::vector<std::string> lines = WriteAndReadBack();

    ASSERT_EQ(4u, lines.size());
    EXPECT_EQ("first,0,1", lines[2]);
    EXPECT_EQ("second,2,3", lines[3]);
}

TEST_F(SgxProfile, ReducesAFunctionSignatureToItsBareName)
{
    // The macros are normally fed __FUNCTION__-style strings; only the
    // function name ends up in the report.
    PROFILE_START("void sgx::Component::Method(int, char *)");
    PROFILE_END("void sgx::Component::Method(int, char *)");

    const std::vector<std::string> lines = WriteAndReadBack();

    ASSERT_EQ(3u, lines.size());
    EXPECT_EQ("sgx::Component::Method,0,1", lines[2]);
}

TEST_F(SgxProfile, StopsOnAStartWithoutAMatchingEnd)
{
    PROFILE_START("complete");
    PROFILE_END("complete");
    PROFILE_START("never_ended");

    const std::vector<std::string> lines = WriteAndReadBack();

    // The complete pair is written, then the scan gives up rather than
    // pairing "never_ended" with an unrelated entry.
    ASSERT_EQ(3u, lines.size());
    EXPECT_EQ("complete,0,1", lines[2]);
}

TEST_F(SgxProfile, StopsOnADuplicatedStartForTheSameTag)
{
    PROFILE_START("nested");
    PROFILE_START("nested");
    PROFILE_END("nested");

    const std::vector<std::string> lines = WriteAndReadBack();

    ASSERT_EQ(2u, lines.size());
}

TEST_F(SgxProfile, ForgetsRecordedEntriesAfterOutput)
{
    PROFILE_START("once");
    PROFILE_END("once");
    ASSERT_EQ(3u, WriteAndReadBack().size());

    // A second dump must not repeat the entries already reported.
    const std::vector<std::string> lines = WriteAndReadBack();
    ASSERT_EQ(2u, lines.size());
}

// The profiler starts with room for MALLOC_SIZE entries and grows in blocks of
// the same size. Growing is not free, so the profiler charges itself for it:
// it inserts a synthetic pair around the reallocation. Both tests below drive
// the profiler past the point where the buffer has to grow.
const int kProfileBlockSize = 1000;
const char kMallocTag[] = "PROFILE_MALLOC_CONSUMED_TIME";

TEST_F(SgxProfile, ChargesTheReallocationToASyntheticEntryWhenTheBufferGrows)
{
    // The tags are stored by pointer, not copied, so they have to outlive
    // profile_output(); build the whole set up front so the vector never
    // reallocates behind the recorded pointers.
    std::vector<std::string> tags;
    tags.reserve(kProfileBlockSize / 2);
    for (int i = 0; i < kProfileBlockSize / 2; ++i)
        tags.push_back("filler_" + std::to_string(i));

    // Two entries per pair, so this fills the first block exactly.
    for (const std::string &tag : tags)
    {
        PROFILE_START(tag.c_str());
        PROFILE_END(tag.c_str());
    }

    // The next entry no longer fits and triggers the growth.
    PROFILE_START("after_growth");
    PROFILE_END("after_growth");

    const std::vector<std::string> lines = WriteAndReadBack();

    // 2 header lines + one row per filler pair + the synthetic pair + the pair
    // that caused the growth.
    ASSERT_EQ(static_cast<size_t>(2 + kProfileBlockSize / 2 + 2), lines.size());

    const size_t malloc_row = lines.size() - 2;
    EXPECT_EQ(std::string(kMallocTag) + ",1000,1001", lines[malloc_row]);
    EXPECT_EQ("after_growth,1001,1002", lines[malloc_row + 1]);
}

TEST_F(SgxProfile, RecordsAgainAfterADumpHasReleasedTheBuffer)
{
    PROFILE_START("before");
    PROFILE_END("before");
    ASSERT_EQ(3u, WriteAndReadBack().size());

    // The dump released the buffer, so the first entry of the next round has
    // to allocate one again -- and is charged for it just like any other growth.
    PROFILE_START("after");
    PROFILE_END("after");

    const std::vector<std::string> lines = WriteAndReadBack();

    ASSERT_EQ(4u, lines.size());
    EXPECT_EQ(std::string(kMallocTag) + ",2,3", lines[2]);
    EXPECT_EQ("after,3,4", lines[3]);
}

TEST(GetProfFunName, StripsReturnTypeAndArgumentList)
{
    EXPECT_EQ("foo", get_prof_fun_name("void foo(int a, char *b)"));
    EXPECT_EQ("ns::Class::method", get_prof_fun_name("int ns::Class::method()"));
}

TEST(GetProfFunName, KeepsANameThatHasNoReturnType)
{
    EXPECT_EQ("main", get_prof_fun_name("main()"));
}

TEST(GetProfFunName, PassesThroughAPlainTag)
{
    EXPECT_EQ("plain_tag", get_prof_fun_name("plain_tag"));
}

}  // namespace
