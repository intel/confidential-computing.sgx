#
# Copyright(c) 2011-2026 Intel Corporation
#
# SPDX-License-Identifier: BSD-3-Clause
#

include buildenv.mk

.PHONY: all tips preparation preparation_dcap preparation_sdk dcap_prebuilts check_mitigation_toolchain psw enclave_runtime sdk sdk_no_mitigation sdk_install_pkg_no_mitigation sdk_install_pkg sdk_install_pkg_from_source servtd_attest servtd_attest_preparation ipp clean rebuild tdx

all: tips

tips:
	@echo "Tips:"
	@echo "     This \"make\" command will show tips only and make nothing."
	@echo "     1. If you want to build Intel(R) SGX SDK with default configuration, please take the following steps:"
	@echo "        1) ensure that you have installed required tools described in README.md in same directory"
	@echo "        2) enter the command: \"make sdk\""
	@echo "     2. If you want to build Intel(R) SGX PSW with default configuration, please take the following steps:"
	@echo "        1) ensure that you have installed additional required tools described in README.md in same directory"
	@echo "        2) ensure that you have installed latest Intel(R) SGX SDK Installer which could be downloaded from: https://software.intel.com/en-us/sgx-sdk/download" and followed Installation Guide in the same page to finish installation.
	@echo "        3) enter the command: \"make psw\""
	@echo "     3. If you want to build other targets, please also follow README.md in same directory"
	@echo "     ----------------------------------------------------------------"
	@echo "     Prerequisite: run \"make preparation\" to prepare the source code before building other targets."
	@echo "     ----------------------------------------------------------------"
	@echo "     Other targets:"
	@echo "        1) make sdk : build the Intel(R) SGX SDK (proxied to the SDK submodule)"
	@echo "        2) make tdx : build Intel(R) TDX components"
	@echo "        3) make deb_local_repo : build Debian local repository"
	@echo "        4) make rpm_local_repo : build RPM local repository"
	@echo "     ----------------------------------------------------------------"

# Forwarded to the SDK submodule's preparation (controls prebuilt-vs-source IPP).
USE_PREBUILT_IPP ?= yes

preparation: dcap_prebuilts preparation_dcap preparation_sdk
	git submodule update --init --recursive
	./download_prebuilt.sh

preparation_dcap:
	git submodule update --init --recursive
	cd external/dcap_source/external/jwt-cpp && git apply ../0001-Add-a-macro-to-disable-time-support-in-jwt-for-SGX.patch >/dev/null 2>&1 || \
	git apply ../0001-Add-a-macro-to-disable-time-support-in-jwt-for-SGX.patch -R --check
	./external/dcap_source/QuoteVerification/prepare_sgxssl.sh nobuild
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh

preparation_sdk:
	git submodule update --init --recursive -- sdk/
	$(MAKE) -C sdk/ preparation USE_PREBUILT_IPP=$(USE_PREBUILT_IPP)

dcap_prebuilts:
	./download_prebuilt_dcap.sh

check_mitigation_toolchain:
	@./build-scripts/check-lvi-mitigation-toolchain.sh $(CC)
	@./build-scripts/check-lvi-mitigation-toolchain.sh $(CXX)

psw: enclave_runtime
	$(MAKE) -C psw/

enclave_runtime:
	$(MAKE) -C sdk/ enclave_runtime SGX_SDK_VERSION=$(SGX_VERSION)

sdk_no_mitigation:
	$(MAKE) -C sdk/ sdk_no_mitigation USE_OPT_LIBS=$(USE_OPT_LIBS) SGX_SDK_VERSION=$(SGX_VERSION)

sdk:
	$(MAKE) -C sdk/ sdk SGX_SDK_VERSION=$(SGX_VERSION) USE_OPT_LIBS=$(USE_OPT_LIBS)

tdx:
	$(MAKE) -C external/dcap_source/QuoteGeneration pce_logic
	$(MAKE) -C external/dcap_source/QuoteGeneration tdx_logic
	$(MAKE) -C external/dcap_source/QuoteGeneration tdx_qgs
	$(MAKE) -C external/dcap_source/QuoteGeneration tdx_attest

# Retained (used in CI - 'servtdattest' variant). The SDK-side build is proxied
# to the SDK submodule; the DCAP-side servtd_attest stays in this repo.
servtd_attest:
	$(MAKE) -C sdk/ servtd_attest SGX_SDK_VERSION=$(SGX_VERSION) USE_OPT_LIBS=$(USE_OPT_LIBS)
	$(MAKE) -C external/dcap_source/QuoteGeneration servtd_attest

servtd_attest_preparation:
	git submodule update --init -- sdk/
	$(MAKE) -C sdk/ servtd_attest_preparation
	git submodule update --init --recursive -- external/dcap_source
	./external/dcap_source/QuoteVerification/prepare_sgxssl.sh nobuild

# IPP build proxied to the SDK submodule (IPP now lives SDK-side).
ipp:
	$(MAKE) -C sdk/ ipp SGX_SDK_VERSION=$(SGX_VERSION)

sdk_install_pkg_no_mitigation:
	$(MAKE) -C sdk/ sdk_install_pkg_no_mitigation SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" USE_OPT_LIBS=$(USE_OPT_LIBS)

sdk_install_pkg:
	$(MAKE) -C sdk/ sdk_install_pkg SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" USE_OPT_LIBS=$(USE_OPT_LIBS)

sdk_install_pkg_from_source:
	$(MAKE) -C sdk/ sdk_install_pkg_from_source SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" USE_OPT_LIBS=$(USE_OPT_LIBS)

# TOMBSTONE: the legacy PSW binary (.bin) installer has been removed.
# The Linux PSW has been delivered exclusively via DEB/RPM packages since 2019
# (the last .bin installer published was 2.7.1 for RHEL/Fedora/SUSE and 2.2 for
# Ubuntu). The .bin shipped the AESM out-of-process quoting service; its direct
# replacement is the full PSW AESM runtime aggregate, deb_psw_aesm_pkg /
# rpm_psw_aesm_pkg. (deb_psw_pkg / rpm_psw_pkg also exist but aggregate far more
# -- PCCS, TDX, DCAP verification and registration tools.)
.PHONY: psw_install_pkg
psw_install_pkg:
	@echo "ERROR: 'psw_install_pkg' (the legacy PSW .bin installer) has been removed." >&2
	@echo "       The Linux PSW is delivered via DEB/RPM packages; build the AESM runtime" >&2
	@echo "       aggregate instead (e.g. 'make deb_psw_aesm_pkg' or 'make rpm_psw_aesm_pkg')." >&2
	@exit 1

.PHONY: deb_libsgx_ae_qe3
deb_libsgx_ae_qe3:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qe3.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ae_qe3_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qe3/libsgx-ae-qe3*.deb ./linux/installer/deb/sgx-aesm-service/
.PHONY: deb_libsgx_ae_id_enclave
deb_libsgx_ae_id_enclave:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_id_enclave.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ae_id_enclave_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-id-enclave/libsgx-ae-id-enclave*.deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_libsgx_ae_tdqe deb_libsgx_tdx_logic deb_tdx_qgs deb_tdx_attest
ifeq ($(DISTR_ID)$(DISTR_VER),ubuntu18.04)
deb_libsgx_ae_tdqe:
	echo "Skip tdqe in ubuntu 18.04"
deb_libsgx_tdx_logic:
	echo "Skip tdx_logic in ubuntu 18.04"
deb_tdx_qgs:
	echo "Skip tdx_qgs in ubuntu 18.04"
deb_tdx_attest:
	echo "Skip tdx_attest in ubuntu 18.04"
else
deb_libsgx_ae_tdqe:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_tdqe.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ae_tdqe_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-tdqe/libsgx-ae-tdqe*.deb ./linux/installer/deb/sgx-aesm-service/

deb_libsgx_tdx_logic:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_tdx_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-tdx-logic/libsgx-tdx-logic*deb ./linux/installer/deb/sgx-aesm-service/

deb_tdx_qgs:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_tdx_qgs_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/tdx-qgs/tdx-qgs*deb ./linux/installer/deb/sgx-aesm-service/

deb_tdx_attest:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_tdx_attest_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libtdx-attest/libtdx-attest*deb ./linux/installer/deb/sgx-aesm-service/
endif

.PHONY: deb_libsgx_qe3_logic
deb_libsgx_qe3_logic: psw
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_qe3_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-qe3-logic/libsgx-qe3-logic*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_libsgx_pce_logic
deb_libsgx_pce_logic: psw
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_pce_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/build/linux/libsgx_pce_logic.so* $(BUILD_DIR)
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-pce-logic/libsgx-pce-logic*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_sgx_aesm_service
deb_sgx_aesm_service: psw deb_libsgx_pce_logic
	./linux/installer/deb/sgx-aesm-service/build.sh

# libsgx-ae-pce (the PCE architectural enclave) has no standalone build -- it is one
# of five binary packages emitted from the shared sgx-aesm-service source package.
# This target runs that shared build but names the single artifact DCAP quoting
# actually needs, so DCAP-only aggregates don't appear to depend on the full AESM
# service. (The other four packages are still produced as a side effect.)
.PHONY: deb_libsgx_ae_pce
deb_libsgx_ae_pce: deb_sgx_aesm_service

.PHONY: deb_libsgx_quote_ex
deb_libsgx_quote_ex: psw
	./linux/installer/deb/libsgx-quote-ex/build.sh

.PHONY: deb_libsgx_uae_service
deb_libsgx_uae_service: psw
	./linux/installer/deb/libsgx-uae-service/build.sh

.PHONY: deb_libsgx_dcap_default_qpl
deb_libsgx_dcap_default_qpl:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_dcap_default_qpl_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-default-qpl/libsgx-dcap-default-qpl*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_libsgx_dcap_pccs
deb_libsgx_dcap_pccs:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_dcap_pccs_pkg
	$(CP) external/dcap_source/QuoteGeneration/pccs/build_infrastructure/installer/linux/deb/sgx-dcap-pccs/sgx-dcap-pccs*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_pccs_admin_tool_pkg
deb_pccs_admin_tool_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_pccs_admin_tool_pkg
	$(CP) external/dcap_source/QuoteGeneration/pccs/build_infrastructure/installer/linux/deb/*pccs-admin-tool/*pccs-admin-tool*deb ./linux/installer/deb/

.PHONY: deb_libsgx_dcap_ql
deb_libsgx_dcap_ql: deb_libsgx_pce_logic
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_dcap_ql_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-ql/libsgx-dcap-ql*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_sgx_dcap_quote_verify
deb_sgx_dcap_quote_verify:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_dcap_quote_verify_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-quote-verify/libsgx-dcap-quote-verify*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_libsgx_ae_qve
deb_libsgx_ae_qve:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qve.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ae_qve_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qve/libsgx-ae-qve*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_sgx_pck_id_retrieval_tool_pkg
deb_sgx_pck_id_retrieval_tool_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_pck_id_retrieval_tool_pkg
	$(CP) external/dcap_source/tools/PCKRetrievalTool/installer/deb/sgx-pck-id-retrieval-tool/sgx-pck-id-retrieval-tool*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_sgx_ra_service_pkg
deb_sgx_ra_service_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ra_service_pkg
	$(CP) external/dcap_source/tools/SGXPlatformRegistration/build/release/installer/sgx-ra-service*deb ./linux/installer/deb/sgx-aesm-service/
	$(CP) external/dcap_source/tools/SGXPlatformRegistration/build/release/installer/libsgx-ra-*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_tee_appraisal_tool
deb_tee_appraisal_tool:
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_tee_appraisal_tool_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/tee-appraisal-tool/tee-appraisal-tool*deb ./linux/installer/deb/sgx-aesm-service/

.PHONY: deb_libsgx_ae_qae
deb_libsgx_ae_qae:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qae.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration deb_sgx_ae_qae_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qae/libsgx-ae-qae*deb ./linux/installer/deb/sgx-aesm-service/


.PHONY: deb_pcs_client_tool
deb_pcs_client_tool:
	$(MAKE) -C external/dcap_source/tools/PcsClientTool deb_sgx_pcs_client_pkg
	$(CP) external/dcap_source/tools/PcsClientTool/installer/linux/deb/*pcs-client-tool/*pcs-client-tool*deb ./linux/installer/deb/

.PHONY: deb_tee_poe_tools
ifeq ($(DISTR_ID)$(DISTR_VER),debian10)
deb_tee_poe_tools:
	@echo "Skip POE tools on unsupported Debian 10"
else
deb_tee_poe_tools:
	$(MAKE) -C external/dcap_source PoeTools_deb
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/deb/intel-tee-poe-gen-tool/intel-tee-poe-gen-tool*.deb ./linux/installer/deb/
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/deb/intel-tee-poe-eval-tool/intel-tee-poe-eval-tool*.deb ./linux/installer/deb/
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/deb/intel-dcap-poe/libintel-dcap-poe-dev*.deb ./linux/installer/deb/
endif

# Removed: libsgx-enclave-common, libsgx-urts and libsgx-headers are now produced
# SDK-side (enclave_runtime + the SDK headers package). These error stubs redirect
# anyone still invoking the old targets to the replacements.
.PHONY: deb_libsgx_enclave_common deb_libsgx_urts
deb_libsgx_enclave_common deb_libsgx_urts:
	@echo "ERROR: '$@' has been removed; it is superseded by 'deb_enclave_runtime' (SDK-side enclave_runtime package)." && exit 1

.PHONY: deb_libsgx_headers_pkg
deb_libsgx_headers_pkg:
	@echo "ERROR: 'deb_libsgx_headers_pkg' has been removed; the libsgx-headers package is now produced SDK-side. Use 'deb_sgx_sdk_pkg' (or 'make -C sdk/ deb_libsgx_headers_pkg')." && exit 1

.PHONY: deb_enclave_runtime
deb_enclave_runtime:
	$(MAKE) -C sdk/ deb_enclave_runtime SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" FLATTEN_PKG_OUT_DIR=1

# Full PSW AESM runtime: the AESM out-of-process quoting service + its complete
# dependency closure, plus the default Quote Provider Library (QPL)
.PHONY: deb_psw_aesm_pkg
deb_psw_aesm_pkg: deb_sgx_aesm_service \
             deb_libsgx_quote_ex \
             deb_libsgx_uae_service \
             deb_enclave_runtime \
             deb_libsgx_pce_logic \
             deb_libsgx_qe3_logic \
             deb_libsgx_ae_qe3 \
             deb_libsgx_ae_id_enclave \
             deb_libsgx_dcap_default_qpl

# DCAP in-process SGX quoting + verification: the full hard-Requires closure of three
# roots -- libsgx-dcap-ql, libsgx-dcap-default-qpl, and libsgx-dcap-quote-verify --
# plus the QVE/QAE verification enclaves (libsgx-ae-qve, libsgx-ae-qae)
.PHONY: _deb_dcap_sgx_quoting_support_pkg
_deb_dcap_sgx_quoting_support_pkg: deb_libsgx_dcap_ql \
             deb_libsgx_qe3_logic \
             deb_libsgx_pce_logic \
             deb_libsgx_ae_qe3 \
             deb_libsgx_ae_id_enclave \
             deb_libsgx_ae_pce \
             deb_libsgx_dcap_default_qpl \
             deb_sgx_dcap_quote_verify \
             deb_libsgx_ae_qve \
             deb_libsgx_ae_qae \
             deb_enclave_runtime

# DCAP TDX quoting (host-side, SGX-based): everything needed to run the TD Quote
# Generation Service. Root is tdx-qgs; its hard-Requires closure pulls libsgx-tdx-logic
# and the SGX quoting machinery that signs TD quotes via the TDQE (an SGX enclave):
# libsgx-pce-logic, libsgx-ae-tdqe, libsgx-ae-id-enclave, libsgx-ae-pce, QPL, urts.
# Also bundles the quote verification stack (libsgx-dcap-quote-verify + the QVE/QAE
# enclaves) and libtdx-attest -- the in-TD guest library that requests quotes from QGS
.PHONY: _deb_dcap_tdx__sgx_based_quoting_support_pkg
_deb_dcap_tdx__sgx_based_quoting_support_pkg: deb_tdx_qgs \
             deb_libsgx_tdx_logic \
             deb_libsgx_pce_logic \
             deb_libsgx_ae_tdqe \
             deb_libsgx_ae_id_enclave \
             deb_libsgx_ae_pce \
             deb_libsgx_dcap_default_qpl \
             deb_sgx_dcap_quote_verify \
             deb_libsgx_ae_qve \
             deb_libsgx_ae_qae \
             deb_tdx_attest \
             deb_enclave_runtime

# Full local DCAP/PSW package set. Composed from the three quoting aggregates above
# (PSW AESM runtime + DCAP SGX quoting/verification + DCAP TDX/SGX-based quoting);
# Make builds each shared prerequisite only once. The remaining prerequisites are the
# auxiliary packages: PCCS + its admin tool, PCK ID retrieval, platform
# registration (RA), the appraisal tool, the PCS client tool, and the POE tools.
.PHONY: deb_psw_pkg
deb_psw_pkg: deb_psw_aesm_pkg \
             _deb_dcap_sgx_quoting_support_pkg \
             _deb_dcap_tdx__sgx_based_quoting_support_pkg \
             deb_libsgx_dcap_pccs \
             deb_pccs_admin_tool_pkg \
             deb_sgx_pck_id_retrieval_tool_pkg \
             deb_sgx_ra_service_pkg \
             deb_tee_appraisal_tool \
             deb_pcs_client_tool \
             deb_tee_poe_tools

.PHONY: deb_sgx_sdk_pkg
deb_sgx_sdk_pkg:
	$(MAKE) -C sdk/ deb SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" FLATTEN_PKG_OUT_DIR=1

# Note: deb_sgx_sdk_pkg is ~redundant in this repo's local repo (it mainly adds
# the libsgx-headers package on top of what deb_psw_pkg already provides).
.PHONY: deb_local_repo
deb_local_repo: deb_psw_pkg deb_sgx_sdk_pkg
	./linux/installer/common/local_repo_builder/local_repo_builder.sh debian build

.PHONY: rpm_libsgx_ae_qe3
rpm_libsgx_ae_qe3:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qe3.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ae_qe3_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qe3/libsgx-ae-qe3*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_ae_tdqe
rpm_libsgx_ae_tdqe:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_tdqe.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ae_tdqe_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-tdqe/libsgx-ae-tdqe*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_ae_id_enclave
rpm_libsgx_ae_id_enclave:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_id_enclave.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ae_id_enclave_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-id-enclave/libsgx-ae-id-enclave*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_tdx_logic
rpm_libsgx_tdx_logic:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_tdx_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-tdx-logic/libsgx-tdx-logic*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_tdx_qgs
rpm_tdx_qgs:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_tdx_qgs_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/tdx-qgs/tdx-qgs*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_tdx_attest
rpm_tdx_attest:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_tdx_attest_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libtdx-attest/libtdx-attest*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_pce_logic
rpm_libsgx_pce_logic: psw
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_pce_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-pce-logic/libsgx-pce-logic*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_qe3_logic
rpm_libsgx_qe3_logic: psw
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_qe3_logic_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-qe3-logic/libsgx-qe3-logic*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_sgx_aesm_service
rpm_sgx_aesm_service: psw
	./linux/installer/rpm/sgx-aesm-service/build.sh

# See deb_libsgx_ae_pce: libsgx-ae-pce ships only as part of the shared
# sgx-aesm-service build; this target names just the PCE artifact we need.
.PHONY: rpm_libsgx_ae_pce
rpm_libsgx_ae_pce: rpm_sgx_aesm_service

.PHONY: rpm_libsgx_quote_ex
rpm_libsgx_quote_ex: psw
	./linux/installer/rpm/libsgx-quote-ex/build.sh

.PHONY: rpm_libsgx_uae_service
rpm_libsgx_uae_service: psw
	./linux/installer/rpm/libsgx-uae-service/build.sh

.PHONY: rpm_libsgx_dcap_default_qpl
rpm_libsgx_dcap_default_qpl:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_dcap_default_qpl_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-default-qpl/libsgx-dcap-default-qpl*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_dcap_pccs
rpm_libsgx_dcap_pccs:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_dcap_pccs_pkg
	$(CP) external/dcap_source/QuoteGeneration/pccs/build_infrastructure/installer/linux/rpm/sgx-dcap-pccs/sgx-dcap-pccs*.rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_pccs_admin_tool_pkg
rpm_pccs_admin_tool_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_pccs_admin_tool_pkg
	$(CP) external/dcap_source/QuoteGeneration/pccs/build_infrastructure/installer/linux/rpm/*pccs-admin-tool/*pccs-admin-tool*.rpm ./linux/installer/rpm/

.PHONY: rpm_libsgx_dcap_ql
rpm_libsgx_dcap_ql:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_dcap_ql_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-ql/libsgx-dcap-ql*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_ae_qve
rpm_libsgx_ae_qve:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qve.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ae_qve_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qve/libsgx-ae-qve*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_sgx_dcap_quote_verify
rpm_sgx_dcap_quote_verify:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_dcap_quote_verify_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-quote-verify/libsgx-dcap-quote-verify*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_sgx_pck_id_retrieval_tool_pkg
rpm_sgx_pck_id_retrieval_tool_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_pck_id_retrieval_tool_pkg
	$(CP) external/dcap_source/tools/PCKRetrievalTool/installer/rpm/sgx-pck-id-retrieval-tool/sgx-pck-id-retrieval-tool*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_sgx_ra_service_pkg
rpm_sgx_ra_service_pkg:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ra_service_pkg
	$(CP) external/dcap_source/tools/SGXPlatformRegistration/build/release/installer/sgx-ra-service*rpm ./linux/installer/rpm/sgx-aesm-service/
	$(CP) external/dcap_source/tools/SGXPlatformRegistration/build/release/installer/libsgx-ra-*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_tee_appraisal_tool
rpm_tee_appraisal_tool:
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_tee_appraisal_tool_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/tee-appraisal-tool/tee-appraisal-tool*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_libsgx_ae_qae
rpm_libsgx_ae_qae:
ifeq ("$(wildcard ./external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/libsgx_qae.signed.so)", "")
	./external/dcap_source/QuoteGeneration/download_prebuilt.sh
endif
	$(MAKE) -C external/dcap_source/QuoteGeneration rpm_sgx_ae_qae_pkg
	$(CP) external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qae/libsgx-ae-qae*rpm ./linux/installer/rpm/sgx-aesm-service/

.PHONY: rpm_pcs_client_tool
rpm_pcs_client_tool:
	$(MAKE) -C external/dcap_source/tools/PcsClientTool rpm_sgx_pcs_client_pkg
	$(CP) external/dcap_source/tools/PcsClientTool/installer/linux/rpm/*pcs-client-tool/*pcs-client-tool*rpm ./linux/installer/rpm/

.PHONY: rpm_tee_poe_tools
# Both SLES 15 SP6 (ID=sles) and openSUSE Leap 15.6 (ID=opensuse-leap) ship
# gcc8 as the default toolchain, which cannot build POE tools (requires
# GCC >= 11.1), so both are matched here.
ifneq (,$(filter $(DISTR_ID)$(DISTR_VER),sles15.6 opensuse-leap15.6))
rpm_tee_poe_tools:
	echo "Skip POE tools on SLES/openSUSE Leap 15.6 (gcc8 default toolchain)"
else
rpm_tee_poe_tools:
	$(MAKE) -C external/dcap_source PoeTools_rpm
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/rpm/intel-tee-poe-gen-tool/intel-tee-poe-gen-tool*.rpm ./linux/installer/rpm/
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/rpm/intel-tee-poe-eval-tool/intel-tee-poe-eval-tool*.rpm ./linux/installer/rpm/
	$(CP) external/dcap_source/tools/PoeTools/build_infrastructure/installer/linux/rpm/intel-dcap-poe/libintel-dcap-poe-devel*.rpm ./linux/installer/rpm/
endif

# Removed: libsgx-enclave-common, libsgx-urts and libsgx-headers are now produced
# SDK-side (enclave_runtime + the SDK headers package). These error stubs redirect
# anyone still invoking the old targets to the replacements.
.PHONY: rpm_libsgx_enclave_common rpm_libsgx_urts
rpm_libsgx_enclave_common rpm_libsgx_urts:
	@echo "ERROR: '$@' has been removed; it is superseded by 'rpm_enclave_runtime' (SDK-side enclave_runtime package)." && exit 1

.PHONY: rpm_libsgx_headers_pkg
rpm_libsgx_headers_pkg:
	@echo "ERROR: 'rpm_libsgx_headers_pkg' has been removed; the libsgx-headers package is now produced SDK-side. Use 'rpm_sgx_sdk_pkg' (or 'make -C sdk/ rpm_libsgx_headers_pkg')." && exit 1

.PHONY: rpm_enclave_runtime
rpm_enclave_runtime:
	$(MAKE) -C sdk/ rpm_enclave_runtime SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" FLATTEN_PKG_OUT_DIR=1

# Full PSW AESM runtime (RPM): AESM out-of-process quoting service + its complete
# closure plus the default Quote Provider Library (QPL).
.PHONY: rpm_psw_aesm_pkg
rpm_psw_aesm_pkg: rpm_sgx_aesm_service \
             rpm_libsgx_quote_ex \
             rpm_libsgx_uae_service \
             rpm_enclave_runtime \
             rpm_libsgx_pce_logic \
             rpm_libsgx_qe3_logic \
             rpm_libsgx_ae_qe3 \
             rpm_libsgx_ae_id_enclave \
             rpm_libsgx_dcap_default_qpl

# DCAP in-process SGX quoting + verification (RPM): the full hard-Requires closure of
# three roots -- libsgx-dcap-ql, libsgx-dcap-default-qpl, and libsgx-dcap-quote-verify
# -- plus the QVE/QAE enclaves (libsgx-ae-qve, libsgx-ae-qae).
.PHONY: _rpm_dcap_sgx_quoting_support_pkg
_rpm_dcap_sgx_quoting_support_pkg: rpm_libsgx_dcap_ql \
             rpm_libsgx_qe3_logic \
             rpm_libsgx_pce_logic \
             rpm_libsgx_ae_qe3 \
             rpm_libsgx_ae_id_enclave \
             rpm_libsgx_ae_pce \
             rpm_libsgx_dcap_default_qpl \
             rpm_sgx_dcap_quote_verify \
             rpm_libsgx_ae_qve \
             rpm_libsgx_ae_qae \
             rpm_enclave_runtime

# DCAP TDX quoting (host-side, SGX-based, RPM): root is tdx-qgs; pulls libsgx-tdx-logic
# and the SGX quoting machinery (libsgx-pce-logic, libsgx-ae-tdqe, libsgx-ae-id-enclave,
# libsgx-ae-pce, QPL, urts), the quote verification stack (libsgx-dcap-quote-verify +
# QVE/QAE enclaves), and libtdx-attest (guest-side)
.PHONY: _rpm_dcap_tdx__sgx_based_quoting_support_pkg
_rpm_dcap_tdx__sgx_based_quoting_support_pkg: rpm_tdx_qgs \
             rpm_libsgx_tdx_logic \
             rpm_libsgx_pce_logic \
             rpm_libsgx_ae_tdqe \
             rpm_libsgx_ae_id_enclave \
             rpm_libsgx_ae_pce \
             rpm_libsgx_dcap_default_qpl \
             rpm_sgx_dcap_quote_verify \
             rpm_libsgx_ae_qve \
             rpm_libsgx_ae_qae \
             rpm_tdx_attest \
             rpm_enclave_runtime

# Full local DCAP/PSW package set (RPM). See deb_psw_pkg: composed from the three
# quoting aggregates plus the auxiliary packages no aggregate pulls in (PCCS + admin tool,
# PCK ID retrieval, platform registration, appraisal tool, PCS client, POE tools).
.PHONY: rpm_psw_pkg
rpm_psw_pkg: rpm_psw_aesm_pkg \
             _rpm_dcap_sgx_quoting_support_pkg \
             _rpm_dcap_tdx__sgx_based_quoting_support_pkg \
             rpm_libsgx_dcap_pccs \
             rpm_pccs_admin_tool_pkg \
             rpm_sgx_pck_id_retrieval_tool_pkg \
             rpm_sgx_ra_service_pkg \
             rpm_tee_appraisal_tool \
             rpm_pcs_client_tool \
             rpm_tee_poe_tools

.PHONY: rpm_sgx_sdk_pkg
rpm_sgx_sdk_pkg:
	$(MAKE) -C sdk/ rpm SGX_SDK_VERSION=$(SGX_VERSION) PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" FLATTEN_PKG_OUT_DIR=1

# Note: rpm_sgx_sdk_pkg is ~redundant in this repo's local repo (it mainly adds
# the libsgx-headers package on top of what rpm_psw_pkg already provides).
.PHONY: rpm_local_repo
rpm_local_repo: rpm_psw_pkg rpm_sgx_sdk_pkg
	./linux/installer/common/local_repo_builder/local_repo_builder.sh rpm build

clean:
	@$(MAKE) -C sdk/                                clean PKG_OUT_ROOT_DIR="$(ROOT_DIR)/linux/installer" FLATTEN_PKG_OUT_DIR=1
	@$(MAKE) -C psw/                                    clean
	@$(RM)   -r $(ROOT_DIR)/build
	@$(RM)   -r linux/installer/bin/install-sgx-*.bin*.withLicense
	@$(RM)   -r linux/installer/bin/sgx_linux*.bin
	./linux/installer/deb/sgx-aesm-service/clean.sh
	./linux/installer/deb/libsgx-quote-ex/clean.sh
	./linux/installer/deb/libsgx-uae-service/clean.sh
	./linux/installer/common/local_repo_builder/local_repo_builder.sh debian clean
	./linux/installer/rpm/sgx-aesm-service/clean.sh
	./linux/installer/rpm/libsgx-quote-ex/clean.sh
	./linux/installer/rpm/libsgx-uae-service/clean.sh
	./linux/installer/common/local_repo_builder/local_repo_builder.sh rpm clean
ifeq ("$(shell test -f external/dcap_source/QuoteVerification/Makefile && echo Makefile exists)", "Makefile exists")
	@$(MAKE) -C external/dcap_source/QuoteVerification  clean
	@$(MAKE) -C external/dcap_source/QuoteGeneration    clean
	@$(MAKE) -C external/dcap_source/QuoteGeneration/pccs clean
	@$(MAKE) -C external/dcap_source/tools/PcsClientTool clean
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qve/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qe3/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-id-enclave/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-tdqe/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-tdx-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libtdx-attest/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/tdx-qgs/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-default-qpl/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-ql/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-pce-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-qe3-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-dcap-quote-verify/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/tee-appraisal-tool/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/deb/libsgx-ae-qae/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qve/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qe3/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-id-enclave/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-tdqe/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-tdx-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libtdx-attest/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/tdx-qgs/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-default-qpl/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-ql/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-pce-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-qe3-logic/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-dcap-quote-verify/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/tee-appraisal-tool/clean.sh
	./external/dcap_source/QuoteGeneration/installer/linux/rpm/libsgx-ae-qae/clean.sh
endif

rebuild:
	$(MAKE) clean
	$(MAKE) all

.PHONY: distclean
distclean:
	$(MAKE) clean
	# Cleanup
	$(RM) -r 'Intel redistributable binary.txt' Master_EULA_for_Intel_Sw_Development_Products.pdf redist.txt
	$(RM) -rf external/toolset
	$(RM) -rf psw/ae/data/prebuilt/lib*.so psw/ae/data/prebuilt/README.md
	$(RM) -rf external/dcap_source/QuoteGeneration/psw/ae/data/prebuilt/
	$(RM) -rf external/dcap_source/QuoteGeneration/'Intel redistributable binary.txt'
	$(RM) -rf external/dcap_source/QuoteVerification/sgxssl/
	git submodule deinit  --all -f
	$(RM) -rf dcap-trunk external/dcap_source sdk

# Repo-wide `test` and `coverage`. Included down here, not next to buildenv.mk:
# the file defines a `coverage` target, which would become the default goal.
include $(CURDIR)/coverage-report.mk

# The root `all` only prints tips, so name the real product build.
COV_GOALS := psw

# Spelled out here rather than in the include: CI greps this file for the target.
.PHONY: test
test:
# Discovery reads the git index, so a tree without one would pass silently.
	@test -n "$(UT_DIRS)" || { echo "no directory declares a 'test' target"; exit 1; }
	@set -e; for d in $(UT_DIRS); do echo "=== test: $$d"; $(MAKE) -C $$d test; done
