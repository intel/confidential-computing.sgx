/*
 * Copyright(c) 2026 Intel Corporation
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include <string.h>

#include "oal/aesm_persistent_storage.h"
#include "persistent_storage_info.h"
#include "se_version.h"

#include "gtest/gtest.h"

namespace {

TEST(GetPersistentStorageInfo, DescribesThePceEnclaveAsPathOnly)
{
    const persistent_storage_info_t *info =
        get_persistent_storage_info(PCE_ENCLAVE_FID);
    ASSERT_NE(nullptr, info);

    EXPECT_EQ(FT_ENCLAVE_NAME, info->type);
    EXPECT_EQ(AESM_LOCATION_EXE_FOLDER, info->loc);
    // The enclave is loaded, never read or written through this interface.
    EXPECT_EQ(AESM_FILE_ACCESS_PATH_ONLY, info->access);
    EXPECT_STREQ("libsgx_pce.signed.so." PCE_VERSION, info->name);
}

TEST(GetPersistentStorageInfo, DescribesTheNetworkSettingBlobAsReadWriteData)
{
    const persistent_storage_info_t *info =
        get_persistent_storage_info(NETWORK_SETTING_FID);
    ASSERT_NE(nullptr, info);

    EXPECT_EQ(FT_PERSISTENT_STORAGE, info->type);
    EXPECT_EQ(AESM_LOCATION_DATA, info->loc);
    EXPECT_EQ(AESM_FILE_ACCESS_ALL, info->access);
    EXPECT_STREQ("aesm_network_setting.blob", info->name);
}

TEST(GetPersistentStorageInfo, RejectsIdsOutsideTheTable)
{
    EXPECT_EQ(nullptr, get_persistent_storage_info(NUMBER_OF_FIDS));
    EXPECT_EQ(nullptr, get_persistent_storage_info(
                           static_cast<aesm_data_id_t>(NUMBER_OF_FIDS + 1)));
    EXPECT_EQ(nullptr,
              get_persistent_storage_info(static_cast<aesm_data_id_t>(-1)));
}

TEST(GetPersistentStorageInfo, DescribesEveryDeclaredId)
{
    // Guards against an aesm_data_id_t enumerator added without a matching
    // table row (the build-time se_static_assert only catches size drift when
    // the same conditional compilation flags are in effect).
    for (int id = 0; id < NUMBER_OF_FIDS; ++id)
    {
        const persistent_storage_info_t *info =
            get_persistent_storage_info(static_cast<aesm_data_id_t>(id));
        ASSERT_NE(nullptr, info) << "no descriptor for id " << id;
        ASSERT_NE(nullptr, info->name) << "empty name for id " << id;
        EXPECT_LT(0u, strlen(info->name)) << "empty name for id " << id;
    }
}

}  // namespace
