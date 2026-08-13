/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <string.h>

#include <string>

#include "ssl_crypto.h"

#include "gtest/gtest.h"

namespace {

// Expected digests are written as lower-case hex and compared as text, so a
// failure message shows the whole digest instead of a byte offset.
std::string ToHex(const sgx_sha256_hash_t &hash)
{
    static const char kDigits[] = "0123456789abcdef";
    std::string out;
    out.reserve(sizeof(sgx_sha256_hash_t) * 2);
    for (size_t i = 0; i < sizeof(sgx_sha256_hash_t); ++i)
    {
        const unsigned char byte = reinterpret_cast<const unsigned char *>(&hash)[i];
        out.push_back(kDigits[byte >> 4]);
        out.push_back(kDigits[byte & 0x0F]);
    }
    return out;
}

sgx_status_t HashOf(const std::string &message, std::string &hex)
{
    sgx_sha256_hash_t hash;
    memset(&hash, 0, sizeof(hash));

    const sgx_status_t status = sgx_sha256_msg(
        reinterpret_cast<const uint8_t *>(message.data()),
        static_cast<uint32_t>(message.size()),
        &hash);

    hex = ToHex(hash);
    return status;
}

TEST(SgxSha256Msg, EmptyMessageMatchesKnownDigest)
{
    // src_len == 0 with a non-NULL pointer is a valid request, not an error.
    std::string hex;
    ASSERT_EQ(SGX_SUCCESS, HashOf("", hex));
    EXPECT_EQ("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", hex);
}

TEST(SgxSha256Msg, ShortMessageMatchesNistVector)
{
    std::string hex;
    ASSERT_EQ(SGX_SUCCESS, HashOf("abc", hex));
    EXPECT_EQ("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", hex);
}

TEST(SgxSha256Msg, MultiBlockMessageMatchesNistVector)
{
    // 56 bytes: crosses the single-block boundary and exercises the padding
    // path of the underlying implementation.
    std::string hex;
    ASSERT_EQ(SGX_SUCCESS,
              HashOf("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq", hex));
    EXPECT_EQ("248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1", hex);
}

TEST(SgxSha256Msg, OneMillionRepeatedCharactersMatchesNistVector)
{
    std::string hex;
    ASSERT_EQ(SGX_SUCCESS, HashOf(std::string(1000000, 'a'), hex));
    EXPECT_EQ("cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0", hex);
}

TEST(SgxSha256Msg, DigestDependsOnLengthArgumentOnly)
{
    // Only the first src_len bytes may be consumed; passing a shorter length
    // must produce the digest of the prefix.
    const std::string message = "abcdef";
    sgx_sha256_hash_t truncated;
    sgx_sha256_hash_t prefix;
    memset(&truncated, 0, sizeof(truncated));
    memset(&prefix, 0, sizeof(prefix));

    ASSERT_EQ(SGX_SUCCESS,
              sgx_sha256_msg(reinterpret_cast<const uint8_t *>(message.data()), 3, &truncated));
    ASSERT_EQ(SGX_SUCCESS,
              sgx_sha256_msg(reinterpret_cast<const uint8_t *>("abc"), 3, &prefix));

    EXPECT_EQ(ToHex(prefix), ToHex(truncated));
}

TEST(SgxSha256Msg, NullSourceIsRejected)
{
    sgx_sha256_hash_t hash;
    memset(&hash, 0xAA, sizeof(hash));

    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER, sgx_sha256_msg(NULL, 0, &hash));

    // The output buffer must be left untouched when the call is rejected.
    sgx_sha256_hash_t untouched;
    memset(&untouched, 0xAA, sizeof(untouched));
    EXPECT_EQ(0, memcmp(&hash, &untouched, sizeof(hash)));
}

TEST(SgxSha256Msg, NullHashIsRejected)
{
    const uint8_t message[] = {'a', 'b', 'c'};
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_sha256_msg(message, sizeof(message), NULL));
}

TEST(SgxSha256Msg, BothArgumentsNullIsRejected)
{
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER, sgx_sha256_msg(NULL, 42, NULL));
}

}  // namespace
