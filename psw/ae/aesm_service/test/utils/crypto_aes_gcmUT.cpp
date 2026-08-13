/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <string.h>

#include <string>
#include <vector>

#include "ssl_crypto.h"

#include "gtest/gtest.h"

namespace {

std::vector<uint8_t> FromHex(const std::string &hex)
{
    std::vector<uint8_t> out;
    out.reserve(hex.size() / 2);
    for (size_t i = 0; i + 1 < hex.size(); i += 2)
    {
        out.push_back(static_cast<uint8_t>(std::stoul(hex.substr(i, 2), nullptr, 16)));
    }
    return out;
}

std::string ToHex(const uint8_t *data, size_t len)
{
    static const char kDigits[] = "0123456789abcdef";
    std::string out;
    out.reserve(len * 2);
    for (size_t i = 0; i < len; ++i)
    {
        out.push_back(kDigits[data[i] >> 4]);
        out.push_back(kDigits[data[i] & 0x0F]);
    }
    return out;
}

// GCM specification test case 2: single all-zero block, no AAD.
const char kTc2Key[]        = "00000000000000000000000000000000";
const char kTc2Iv[]         = "000000000000000000000000";
const char kTc2Plain[]      = "00000000000000000000000000000000";
const char kTc2Cipher[]     = "0388dace60b6a392f328c2b971b2fe78";
const char kTc2Tag[]        = "ab6e47d42cec13bdf53a67b21257bddf";

// GCM specification test case 4: 60-byte plaintext with 20 bytes of AAD.
const char kTc4Key[]    = "feffe9928665731c6d6a8f9467308308";
const char kTc4Iv[]     = "cafebabefacedbaddecaf888";
const char kTc4Plain[]  = "d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a72"
                          "1c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39";
const char kTc4Aad[]    = "feedfacedeadbeeffeedfacedeadbeefabaddad2";
const char kTc4Cipher[] = "42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e"
                          "21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091";
const char kTc4Tag[]    = "5bc94fbc3221a5db94fae95ae7121a47";

struct Vector {
    std::vector<uint8_t> key;
    std::vector<uint8_t> iv;
    std::vector<uint8_t> plain;
    std::vector<uint8_t> aad;
    std::vector<uint8_t> cipher;
    std::vector<uint8_t> tag;
};

Vector MakeVector(const char *key, const char *iv, const char *plain,
                  const char *aad, const char *cipher, const char *tag)
{
    Vector v;
    v.key    = FromHex(key);
    v.iv     = FromHex(iv);
    v.plain  = FromHex(plain);
    v.aad    = FromHex(aad);
    v.cipher = FromHex(cipher);
    v.tag    = FromHex(tag);
    return v;
}

// Small convenience wrappers; the production signatures take fixed-size array
// types, so every call site would otherwise need the same casts.
sgx_status_t Encrypt(const Vector &v, std::vector<uint8_t> &out, sgx_aes_gcm_128bit_tag_t &mac)
{
    out.assign(v.plain.size(), 0);
    return sgx_rijndael128GCM_encrypt(
        reinterpret_cast<const sgx_aes_gcm_128bit_key_t *>(v.key.data()),
        v.plain.empty() ? NULL : v.plain.data(), static_cast<uint32_t>(v.plain.size()),
        out.empty() ? NULL : out.data(),
        v.iv.data(), static_cast<uint32_t>(v.iv.size()),
        v.aad.empty() ? NULL : v.aad.data(), static_cast<uint32_t>(v.aad.size()),
        &mac);
}

sgx_status_t Decrypt(const Vector &v, const std::vector<uint8_t> &cipher,
                     const uint8_t *tag, std::vector<uint8_t> &out)
{
    out.assign(cipher.size(), 0);
    return sgx_rijndael128GCM_decrypt(
        reinterpret_cast<const sgx_aes_gcm_128bit_key_t *>(v.key.data()),
        cipher.empty() ? NULL : cipher.data(), static_cast<uint32_t>(cipher.size()),
        out.empty() ? NULL : out.data(),
        v.iv.data(), static_cast<uint32_t>(v.iv.size()),
        v.aad.empty() ? NULL : v.aad.data(), static_cast<uint32_t>(v.aad.size()),
        reinterpret_cast<const sgx_aes_gcm_128bit_tag_t *>(tag));
}

TEST(SgxRijndael128GcmEncrypt, MatchesSpecificationVectorWithoutAad)
{
    const Vector v = MakeVector(kTc2Key, kTc2Iv, kTc2Plain, "", kTc2Cipher, kTc2Tag);
    std::vector<uint8_t> cipher;
    sgx_aes_gcm_128bit_tag_t mac;
    memset(&mac, 0, sizeof(mac));

    ASSERT_EQ(SGX_SUCCESS, Encrypt(v, cipher, mac));
    EXPECT_EQ(ToHex(v.cipher.data(), v.cipher.size()), ToHex(cipher.data(), cipher.size()));
    EXPECT_EQ(ToHex(v.tag.data(), v.tag.size()),
              ToHex(reinterpret_cast<const uint8_t *>(&mac), sizeof(mac)));
}

TEST(SgxRijndael128GcmEncrypt, MatchesSpecificationVectorWithAad)
{
    const Vector v = MakeVector(kTc4Key, kTc4Iv, kTc4Plain, kTc4Aad, kTc4Cipher, kTc4Tag);
    std::vector<uint8_t> cipher;
    sgx_aes_gcm_128bit_tag_t mac;
    memset(&mac, 0, sizeof(mac));

    ASSERT_EQ(SGX_SUCCESS, Encrypt(v, cipher, mac));
    EXPECT_EQ(ToHex(v.cipher.data(), v.cipher.size()), ToHex(cipher.data(), cipher.size()));
    EXPECT_EQ(ToHex(v.tag.data(), v.tag.size()),
              ToHex(reinterpret_cast<const uint8_t *>(&mac), sizeof(mac)));
}

TEST(SgxRijndael128GcmEncrypt, AadOnlyRequestIsAccepted)
{
    // src_len == 0 with AAD present authenticates the AAD alone; the callers
    // rely on this to MAC a header without encrypting a payload.
    Vector v = MakeVector(kTc4Key, kTc4Iv, "", kTc4Aad, "", "");
    std::vector<uint8_t> cipher;
    sgx_aes_gcm_128bit_tag_t mac;
    memset(&mac, 0, sizeof(mac));

    ASSERT_EQ(SGX_SUCCESS, Encrypt(v, cipher, mac));
    EXPECT_TRUE(cipher.empty());

    std::vector<uint8_t> plain;
    EXPECT_EQ(SGX_SUCCESS, Decrypt(v, cipher, reinterpret_cast<const uint8_t *>(&mac), plain));
}

TEST(SgxRijndael128GcmDecrypt, RecoversPlaintextFromSpecificationVector)
{
    const Vector v = MakeVector(kTc4Key, kTc4Iv, kTc4Plain, kTc4Aad, kTc4Cipher, kTc4Tag);
    std::vector<uint8_t> plain;

    ASSERT_EQ(SGX_SUCCESS, Decrypt(v, v.cipher, v.tag.data(), plain));
    EXPECT_EQ(ToHex(v.plain.data(), v.plain.size()), ToHex(plain.data(), plain.size()));
}

TEST(SgxRijndael128GcmDecrypt, RejectsModifiedTag)
{
    const Vector v = MakeVector(kTc4Key, kTc4Iv, kTc4Plain, kTc4Aad, kTc4Cipher, kTc4Tag);
    std::vector<uint8_t> tag = v.tag;
    tag[0] = static_cast<uint8_t>(tag[0] ^ 0x01);

    std::vector<uint8_t> plain;
    // The wrapper does not translate the OpenSSL failure into a dedicated MAC
    // error code; a failed authentication surfaces as SGX_ERROR_UNEXPECTED.
    EXPECT_EQ(SGX_ERROR_UNEXPECTED, Decrypt(v, v.cipher, tag.data(), plain));
}

TEST(SgxRijndael128GcmDecrypt, RejectsModifiedCiphertext)
{
    const Vector v = MakeVector(kTc4Key, kTc4Iv, kTc4Plain, kTc4Aad, kTc4Cipher, kTc4Tag);
    std::vector<uint8_t> cipher = v.cipher;
    cipher[0] = static_cast<uint8_t>(cipher[0] ^ 0x01);

    std::vector<uint8_t> plain;
    EXPECT_EQ(SGX_ERROR_UNEXPECTED, Decrypt(v, cipher, v.tag.data(), plain));
}

TEST(SgxRijndael128GcmDecrypt, RejectsModifiedAad)
{
    Vector v = MakeVector(kTc4Key, kTc4Iv, kTc4Plain, kTc4Aad, kTc4Cipher, kTc4Tag);
    v.aad[0] = static_cast<uint8_t>(v.aad[0] ^ 0x01);

    std::vector<uint8_t> plain;
    EXPECT_EQ(SGX_ERROR_UNEXPECTED, Decrypt(v, v.cipher, v.tag.data(), plain));
}

TEST(SgxRijndael128GcmEncrypt, RejectsInvalidArguments)
{
    const Vector v = MakeVector(kTc2Key, kTc2Iv, kTc2Plain, "", kTc2Cipher, kTc2Tag);
    const sgx_aes_gcm_128bit_key_t *key =
        reinterpret_cast<const sgx_aes_gcm_128bit_key_t *>(v.key.data());
    std::vector<uint8_t> dst(v.plain.size(), 0);
    sgx_aes_gcm_128bit_tag_t mac;
    memset(&mac, 0, sizeof(mac));

    const uint32_t src_len = static_cast<uint32_t>(v.plain.size());
    const uint32_t iv_len  = static_cast<uint32_t>(v.iv.size());

    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(NULL, v.plain.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, &mac));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, v.plain.data(), src_len, NULL,
                                         v.iv.data(), iv_len, NULL, 0, &mac));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, NULL, src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, &mac));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, v.plain.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, NULL));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, v.plain.data(), src_len, dst.data(),
                                         NULL, iv_len, NULL, 0, &mac));
    // Only the 96-bit IV length is supported.
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, v.plain.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len - 1, NULL, 0, &mac));
    // Non-zero AAD length with a NULL AAD pointer.
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, v.plain.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 16, &mac));
    // Neither plaintext nor AAD: there is nothing to encrypt or authenticate.
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_encrypt(key, NULL, 0, NULL,
                                         v.iv.data(), iv_len, NULL, 0, &mac));
}

TEST(SgxRijndael128GcmDecrypt, RejectsInvalidArguments)
{
    const Vector v = MakeVector(kTc2Key, kTc2Iv, kTc2Plain, "", kTc2Cipher, kTc2Tag);
    const sgx_aes_gcm_128bit_key_t *key =
        reinterpret_cast<const sgx_aes_gcm_128bit_key_t *>(v.key.data());
    const sgx_aes_gcm_128bit_tag_t *tag =
        reinterpret_cast<const sgx_aes_gcm_128bit_tag_t *>(v.tag.data());
    std::vector<uint8_t> dst(v.cipher.size(), 0);

    const uint32_t src_len = static_cast<uint32_t>(v.cipher.size());
    const uint32_t iv_len  = static_cast<uint32_t>(v.iv.size());

    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(NULL, v.cipher.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, tag));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, v.cipher.data(), src_len, NULL,
                                         v.iv.data(), iv_len, NULL, 0, tag));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, NULL, src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, tag));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, v.cipher.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 0, NULL));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, v.cipher.data(), src_len, dst.data(),
                                         NULL, iv_len, NULL, 0, tag));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, v.cipher.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len + 1, NULL, 0, tag));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_rijndael128GCM_decrypt(key, v.cipher.data(), src_len, dst.data(),
                                         v.iv.data(), iv_len, NULL, 16, tag));
}

}  // namespace
