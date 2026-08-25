#!/usr/bin/env bash
#
# Copyright(c) 2011-2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause
#

set -e

SCRIPT_DIR=$(dirname "$0")
ROOT_DIR="${SCRIPT_DIR}/../../../../"
LINUX_BUILD_DIR=$(readlink -m "${ROOT_DIR}/build/linux")
LINUX_INSTALLER_DIR="${ROOT_DIR}/linux/installer"
LINUX_INSTALLER_COMMON_DIR="${LINUX_INSTALLER_DIR}/common"
LINUX_INSTALLER_COMMON_AESM_SERVICE_DIR="${LINUX_INSTALLER_COMMON_DIR}/sgx-aesm-service"

source ${LINUX_INSTALLER_COMMON_AESM_SERVICE_DIR}/installConfig
DEB_FOLDER=${AESM_SERVICE_PACKAGE_NAME}-${AESM_SERVICE_VERSION}

SGX_VERSION=$(awk '/STRFILEVER/ {print $3}' ${ROOT_DIR}/common/inc/internal/se_version.h|sed 's/^\"\(.*\)\"$/\1/')
if [[ -z "${MIN_QE3_LOGIC_VER}" || -z "${MIN_PCE_LOGIC_VER}" ]]; then
    MIN_AE_WRAPPER_VER=$(awk '$2 == "MIN_AE_WRAPPER_VERSION" {print substr($3, 2, length($3) - 2);}' ${ROOT_DIR}/common/inc/internal/se_version.h)
    [[ -n "${MIN_AE_WRAPPER_VER}" ]] || { echo "ERROR: Failed to read MIN_AE_WRAPPER_VERSION from se_version.h" >&2; exit 1; }
    MIN_QE3_LOGIC_VER=${MIN_QE3_LOGIC_VER:-${MIN_AE_WRAPPER_VER}}
    MIN_PCE_LOGIC_VER=${MIN_PCE_LOGIC_VER:-${MIN_AE_WRAPPER_VER}}
fi
DEB_BUILD_FOLDER=${AESM_SERVICE_PACKAGE_NAME}-${SGX_VERSION}

PACKAGE_NAMES[0]=${AESM_SERVICE_PACKAGE_NAME}
PACKAGE_NAMES[1]=${AE_PCE_PACKAGE_NAME}
PACKAGE_NAMES[2]=${AESM_ECDSA_PACKAGE_NAME}
PACKAGE_NAMES[3]=${AESM_PCE_PACKAGE_NAME}
PACKAGE_NAMES[4]=${AESM_QUOTE_EX_PACKAGE_NAME}

main() {
    pre_build
    create_upstream_tarball
    unpack_upstream_tarball
    generate_install
    generate_copyright
    update_version
    update_install_path
    rename_tarball
    build_deb_package
    post_build
}

pre_build() {
    rm -fR ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    cp -fR ${SCRIPT_DIR}/${DEB_FOLDER} ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
}

post_build() {
    rm -fR ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
}

create_upstream_tarball() {
    ${LINUX_INSTALLER_COMMON_AESM_SERVICE_DIR}/createTarball.sh
    cp ${LINUX_INSTALLER_COMMON_AESM_SERVICE_DIR}/output/${TARBALL_NAME} ${SCRIPT_DIR}
}

unpack_upstream_tarball() {
    pushd ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    cp ../${TARBALL_NAME} .
    tar xvf ${TARBALL_NAME}
    rm -f ${TARBALL_NAME}
    popd
}

generate_install() {
    for PACKAGE_NAME in "${PACKAGE_NAMES[@]}"; do
       echo "debian/tmp/${PACKAGE_NAME}/* ." > ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}/debian/${PACKAGE_NAME}.install
    done
}

generate_copyright() {
    pushd ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    rm -f debian/copyright
    find package/licenses/ -type f -print0 | xargs -0 -n1 cat >> debian/copyright
    popd
}

get_os_code() {
    OS_CODE=$(lsb_release -cs 2> /dev/null)
    if [ -z ${OS_CODE} ]; then
        OS_CODE=$(grep "VERSION_CODENAME" /etc/os-release 2> /dev/null | cut -d= -f2)
    fi
    echo ${OS_CODE}
}

update_version() {
    pushd ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    INS_VERSION=$(echo $(dpkg-parsechangelog |grep "Version" | cut -d: -f2))
    INS_DATE=$(dpkg-parsechangelog | awk '/^Date:/ {print substr($0, index($0,$2)) ; exit}')
    DEB_VERSION=$(echo $INS_VERSION | cut -d- -f2)

    FULL_VERSION=${SGX_VERSION}-$(get_os_code)${DEB_VERSION}
    sed -i "0,/${INS_VERSION}/s//${FULL_VERSION}/" debian/changelog
    sed -i "0,/${INS_DATE}/s//$(date -u +"%a, %d %b %Y %H:%M:%S +0000")/" debian/changelog
    sed -i "s/@dep_version@/${FULL_VERSION}/g" debian/control
    sed -i "s/@dep_qe3_logic_ver@/${MIN_QE3_LOGIC_VER}/g" debian/control
    sed -i "s/@dep_pce_logic_ver@/${MIN_PCE_LOGIC_VER}/g" debian/control
    popd
}

update_install_path() {
    pushd ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    sed -i "s#@pkg_path@#${AESM_SERVICE_PACKAGE_PATH}/${AESM_SERVICE_PACKAGE_NAME}#" debian/postinst
    sed -i "s#@pkg_path@#${AESM_SERVICE_PACKAGE_PATH}/${AESM_SERVICE_PACKAGE_NAME}#" debian/prerm
    popd
}

rename_tarball() {
    TARBALL_NAME_NEW_VERSION=$(echo ${TARBALL_NAME} | sed "s/${AESM_SERVICE_VERSION}/${SGX_VERSION}/")
    mv ${SCRIPT_DIR}/${TARBALL_NAME} ${SCRIPT_DIR}/${TARBALL_NAME_NEW_VERSION}
}

build_deb_package() {
    pushd ${SCRIPT_DIR}/${DEB_BUILD_FOLDER}
    SOURCE_DATE_EPOCH="$(date +%s)" LINUX_BUILD_DIR="${LINUX_BUILD_DIR}" dpkg-buildpackage -us -uc
    popd
}

main $@
