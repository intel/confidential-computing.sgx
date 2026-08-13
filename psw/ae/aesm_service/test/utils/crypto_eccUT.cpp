/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <string.h>

#include <vector>

#include <openssl/bn.h>
#include <openssl/core_names.h>
#include <openssl/ec.h>
#include <openssl/ecdsa.h>
#include <openssl/evp.h>

#include "ssl_crypto.h"

#include "gtest/gtest.h"

namespace {

const uint8_t kMessage[] = "the quick brown fox jumps over the lazy dog";
const uint32_t kMessageSize = static_cast<uint32_t>(sizeof(kMessage) - 1);

// Signs with a NULL digest, exactly like sgx_ecdsa_verify() verifies, so the
// round-trip test stays valid whatever default OpenSSL picks for a P-256 key.
bool SignWithDefaultDigest(EVP_PKEY *key, const uint8_t *data, uint32_t size,
                           std::vector<unsigned char> &der)
{
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    if (ctx == NULL)
        return false;

    bool ok = false;
    size_t sig_size = 0;
    do
    {
        if (EVP_DigestSignInit(ctx, NULL, NULL, NULL, key) != 1)
            break;
        if (EVP_DigestSignUpdate(ctx, data, size) != 1)
            break;
        if (EVP_DigestSignFinal(ctx, NULL, &sig_size) != 1)
            break;
        der.resize(sig_size);
        if (EVP_DigestSignFinal(ctx, der.data(), &sig_size) != 1)
            break;
        der.resize(sig_size);
        ok = true;
    } while (0);

    EVP_MD_CTX_free(ctx);
    return ok;
}

// The SGX structures store every 256-bit value as 32 little-endian bytes,
// while OpenSSL hands them out as BIGNUMs; keep the conversion in one place.
bool BnToLittleEndian(const BIGNUM *bn, uint8_t *out)
{
    return BN_bn2lebinpad(bn, out, SGX_ECP256_KEY_SIZE) == SGX_ECP256_KEY_SIZE;
}

class SgxEcdsaVerify : public ::testing::Test
{
protected:
    void SetUp() override
    {
        ASSERT_EQ(SGX_SUCCESS, sgx_ecc256_open_context(&m_ecc_handle));
        ASSERT_NE(nullptr, m_ecc_handle);

        m_key = EVP_PKEY_Q_keygen(NULL, NULL, "EC", "P-256");
        ASSERT_NE(nullptr, m_key);

        BIGNUM *x = NULL;
        BIGNUM *y = NULL;
        ASSERT_EQ(1, EVP_PKEY_get_bn_param(m_key, OSSL_PKEY_PARAM_EC_PUB_X, &x));
        ASSERT_EQ(1, EVP_PKEY_get_bn_param(m_key, OSSL_PKEY_PARAM_EC_PUB_Y, &y));
        const bool coords_ok = BnToLittleEndian(x, m_public.gx) &&
                               BnToLittleEndian(y, m_public.gy);
        BN_clear_free(x);
        BN_clear_free(y);
        ASSERT_TRUE(coords_ok);

        std::vector<unsigned char> der;
        ASSERT_TRUE(SignWithDefaultDigest(m_key, kMessage, kMessageSize, der));

        const unsigned char *p = der.data();
        ECDSA_SIG *sig = d2i_ECDSA_SIG(NULL, &p, static_cast<long>(der.size()));
        ASSERT_NE(nullptr, sig);
        const bool sig_ok =
            BnToLittleEndian(ECDSA_SIG_get0_r(sig),
                             reinterpret_cast<uint8_t *>(m_signature.x)) &&
            BnToLittleEndian(ECDSA_SIG_get0_s(sig),
                             reinterpret_cast<uint8_t *>(m_signature.y));
        ECDSA_SIG_free(sig);
        ASSERT_TRUE(sig_ok);
    }

    void TearDown() override
    {
        EVP_PKEY_free(m_key);
        if (m_ecc_handle != NULL)
        {
            EXPECT_EQ(SGX_SUCCESS, sgx_ecc256_close_context(m_ecc_handle));
        }
    }

    sgx_ecc_state_handle_t m_ecc_handle = NULL;
    EVP_PKEY *m_key = NULL;
    sgx_ec256_public_t m_public{};
    sgx_ec256_signature_t m_signature{};
};

TEST(SgxEcc256Context, OpenAndCloseSucceed)
{
    sgx_ecc_state_handle_t handle = NULL;
    ASSERT_EQ(SGX_SUCCESS, sgx_ecc256_open_context(&handle));
    EXPECT_NE(nullptr, handle);
    EXPECT_EQ(SGX_SUCCESS, sgx_ecc256_close_context(handle));
}

TEST(SgxEcc256Context, RejectsNullArguments)
{
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER, sgx_ecc256_open_context(NULL));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER, sgx_ecc256_close_context(NULL));
}

TEST_F(SgxEcdsaVerify, RejectsNullArguments)
{
    uint8_t result = SGX_EC_VALID;

    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(NULL, kMessageSize, &m_public, &m_signature,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(kMessage, kMessageSize, NULL, &m_signature,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, NULL,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, &m_signature,
                               NULL, m_ecc_handle));
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, &m_signature,
                               &result, NULL));

    // The out parameter must not be touched on a rejected call.
    EXPECT_EQ(SGX_EC_VALID, result);
}

TEST_F(SgxEcdsaVerify, RejectsEmptyMessage)
{
    uint8_t result = SGX_EC_VALID;
    EXPECT_EQ(SGX_ERROR_INVALID_PARAMETER,
              sgx_ecdsa_verify(kMessage, 0, &m_public, &m_signature, &result,
                               m_ecc_handle));
}

TEST_F(SgxEcdsaVerify, AcceptsGenuineSignature)
{
    uint8_t result = SGX_EC_INVALID_SIGNATURE;
    ASSERT_EQ(SGX_SUCCESS,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, &m_signature,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_EC_VALID, result);
}

TEST_F(SgxEcdsaVerify, ReportsTamperedSignatureWithoutFailingTheCall)
{
    reinterpret_cast<uint8_t *>(m_signature.x)[0] ^= 0xFF;

    uint8_t result = SGX_EC_VALID;
    ASSERT_EQ(SGX_SUCCESS,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, &m_signature,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_EC_INVALID_SIGNATURE, result);
}

TEST_F(SgxEcdsaVerify, ReportsModifiedMessage)
{
    std::vector<uint8_t> other(kMessage, kMessage + kMessageSize);
    other[0] ^= 0x01;

    uint8_t result = SGX_EC_VALID;
    ASSERT_EQ(SGX_SUCCESS,
              sgx_ecdsa_verify(other.data(), kMessageSize, &m_public,
                               &m_signature, &result, m_ecc_handle));
    EXPECT_EQ(SGX_EC_INVALID_SIGNATURE, result);
}

TEST_F(SgxEcdsaVerify, FailsWhenPublicKeyIsNotOnTheCurve)
{
    // An off-curve point cannot be turned into an EVP_PKEY at all, so the
    // helper reports an error instead of a plain signature mismatch.
    memset(m_public.gx, 0x01, sizeof(m_public.gx));
    memset(m_public.gy, 0x02, sizeof(m_public.gy));

    uint8_t result = SGX_EC_VALID;
    EXPECT_EQ(SGX_ERROR_UNEXPECTED,
              sgx_ecdsa_verify(kMessage, kMessageSize, &m_public, &m_signature,
                               &result, m_ecc_handle));
    EXPECT_EQ(SGX_EC_INVALID_SIGNATURE, result);
}

}  // namespace
