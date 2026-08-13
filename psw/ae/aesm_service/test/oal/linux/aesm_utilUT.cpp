/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <dlfcn.h>
#include <string.h>

#include <string>

#include "oal/aesm_persistent_storage.h"
#include "persistent_storage_info.h"
#include "se_stdio.h"
#include "se_version.h"

#include "gtest/gtest.h"

namespace {

const char kDataFolder[] = "/var/opt/aesmd/data/";

std::string Basename(const std::string &path)
{
    const size_t slash = path.rfind('/');
    return slash == std::string::npos ? path : path.substr(slash + 1);
}

std::string Dirname(const std::string &path)
{
    const size_t slash = path.rfind('/');
    return slash == std::string::npos ? std::string() : path.substr(0, slash + 1);
}

TEST(AesmGetPathname, ResolvesEnclaveNextToTheRunningBinary)
{
    // The lookup derives the directory from the loaded module, exactly as
    // dladdr() reports it -- so it stays relative when the binary was started
    // through a relative path.
    Dl_info module;
    ASSERT_NE(0, dladdr(reinterpret_cast<void *>(&Basename), &module));
    ASSERT_NE(nullptr, module.dli_fname);

    char path[MAX_PATH] = {0};
    ASSERT_EQ(AE_SUCCESS,
              aesm_get_pathname(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, path,
                                sizeof(path)));

    EXPECT_EQ(Dirname(module.dli_fname), Dirname(path));
}

TEST(AesmGetPathname, TrimsTheEnclaveVersionSuffixToTheMajorVersion)
{
    // The table names the fully versioned file, but the SONAME actually
    // installed only carries the major version; a change to either side has
    // to be made on both.
    char path[MAX_PATH] = {0};
    ASSERT_EQ(AE_SUCCESS,
              aesm_get_pathname(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, path,
                                sizeof(path)));

    const std::string name = Basename(path);
    const std::string prefix = "libsgx_pce.signed.so.";
    ASSERT_EQ(0u, name.find(prefix)) << "unexpected enclave file name: " << name;

    const std::string suffix = name.substr(prefix.size());
    EXPECT_FALSE(suffix.empty());
    EXPECT_EQ(std::string::npos, suffix.find('.'))
        << "version suffix was not trimmed to the major version: " << name;
    EXPECT_EQ(0u, std::string(PCE_VERSION).find(suffix + "."));
}

TEST(AesmGetPathname, ResolvesDataFilesUnderTheAesmDataFolder)
{
    char path[MAX_PATH] = {0};
    ASSERT_EQ(AE_SUCCESS,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                path, sizeof(path)));

    EXPECT_STREQ(std::string(std::string(kDataFolder) +
                             "aesm_network_setting.blob").c_str(),
                 path);
}

TEST(AesmGetPathname, RejectsATypeThatDoesNotMatchTheId)
{
    char path[MAX_PATH] = {0};
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, PCE_ENCLAVE_FID, path,
                                sizeof(path)));
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_get_pathname(FT_ENCLAVE_NAME, NETWORK_SETTING_FID, path,
                                sizeof(path)));
}

TEST(AesmGetPathname, RejectsAnUnknownId)
{
    char path[MAX_PATH] = {0};
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, NUMBER_OF_FIDS, path,
                                sizeof(path)));
}

TEST(AesmGetPathname, RejectsAnExtendedEpidGroupIdOnFilesThatHaveNone)
{
    // None of the remaining storage objects is per-extended-EPID-group, so
    // any xgid other than INVALID_EGID is a caller bug rather than a lookup.
    char path[MAX_PATH] = {0};
    EXPECT_EQ(AE_FAILURE,
              aesm_get_pathname(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, path,
                                sizeof(path), DEFAULT_EGID));
    EXPECT_EQ(AE_FAILURE,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                path, sizeof(path), DEFAULT_EGID));
}

TEST(AesmGetPathname, ReportsABufferTooSmallForTheResult)
{
    char path[8] = {0};
    EXPECT_EQ(OAL_PATHNAME_BUFFER_OVERFLOW_ERROR,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                path, sizeof(path)));
}

TEST(AesmGetCpathname, MatchesAesmGetPathname)
{
    char path[MAX_PATH] = {0};
    char cpath[MAX_PATH] = {0};

    ASSERT_EQ(AE_SUCCESS,
              aesm_get_pathname(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                path, sizeof(path)));
    ASSERT_EQ(AE_SUCCESS,
              aesm_get_cpathname(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                 cpath, sizeof(cpath)));
    EXPECT_STREQ(path, cpath);
}

TEST(AesmQueryDataSize, SucceedsForAReadableDataFile)
{
    // The blob need not exist: a missing file is reported as size 0, not as
    // an error, because callers treat "not provisioned yet" as normal.
    uint32_t size = 0xFFFFFFFF;
    EXPECT_EQ(AE_SUCCESS,
              aesm_query_data_size(FT_PERSISTENT_STORAGE, NETWORK_SETTING_FID,
                                   &size));
    EXPECT_NE(0xFFFFFFFFu, size);
}

TEST(AesmQueryDataSize, RejectsAPathOnlyObject)
{
    uint32_t size = 0;
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_query_data_size(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, &size));
}

TEST(AesmPersistentStorageAccess, RejectsReadWriteAndRemoveOfAPathOnlyObject)
{
    uint8_t buffer[16] = {0};
    uint32_t size = sizeof(buffer);

    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_read_data(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, buffer, &size));
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_write_data(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID, buffer,
                              sizeof(buffer)));
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_remove_data(FT_ENCLAVE_NAME, PCE_ENCLAVE_FID));
}

TEST(AesmPersistentStorageAccess, RejectsAnUnknownId)
{
    uint8_t buffer[16] = {0};
    uint32_t size = sizeof(buffer);

    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_read_data(FT_PERSISTENT_STORAGE, NUMBER_OF_FIDS, buffer,
                             &size));
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_write_data(FT_PERSISTENT_STORAGE, NUMBER_OF_FIDS, buffer,
                              sizeof(buffer)));
    EXPECT_EQ(OAL_PARAMETER_ERROR,
              aesm_remove_data(FT_PERSISTENT_STORAGE, NUMBER_OF_FIDS));
}

}  // namespace
