#
# Copyright(c) 2011-2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause
#

include installConfig

# TOMBSTONE: the top-level Makefile.psw_dcap wrapper and the one-spec RPM
# packaging (linux/installer/rpm/psw-dcap/, BOM_source/) have been removed;
# they were not built or published by Intel. Supported use is building via
# the top-level Makefile, then invoking this Makefile's `install` target:
#   make -I linux/installer/common/psw-dcap \
#        -f linux/installer/common/psw-dcap/Makefile \
#        SRCDIR=. DESTDIR=<vroot> install
# psw-dcap and psw-tdx are meant to be applied one after another into the
# same DESTDIR.

ACQUIRE_PSW_VERSION = $(shell awk  \
                     '$$2 ~ /$1/ { print substr($$3, 2, length($$3) - 2); }' \
                     $(SRCDIR)/common/inc/internal/se_version.h)

ACQUIRE_DCAP_VERSION = $(shell awk  \
                      '$$2 ~ /$1/ { print substr($$3, 2, length($$3) - 2); }' \
                      $(SRCDIR)/external/dcap_source/QuoteGeneration/common/inc/internal/se_version.h)

PCE_FULL_VER:= $(call ACQUIRE_PSW_VERSION,PCE_VERSION)
PCE_MAJOR_VER:=$(word 1,$(subst ., ,$(PCE_FULL_VER)))
IDE_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,IDE_VERSION)
IDE_MAJOR_VER:=$(word 1,$(subst ., ,$(IDE_FULL_VER)))
QE3_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,QE3_VERSION)
QE3_MAJOR_VER:=$(word 1,$(subst ., ,$(QE3_FULL_VER)))
QVE_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,QVE_VERSION)
QVE_MAJOR_VER:=$(word 1,$(subst ., ,$(QVE_FULL_VER)))
QAE_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,QAE_VERSION)
QAE_MAJOR_VER:=$(word 1,$(subst ., ,$(QAE_FULL_VER)))
PCE_LOGIC_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,PCE_WRAPPER_VERSION)
PCE_LOGIC_MAJOR_VER:=$(word 1,$(subst ., ,$(PCE_LOGIC_FULL_VER)))
UAE_SERVICE_FULL_VER:= $(call ACQUIRE_PSW_VERSION,UAE_SERVICE_VERSION)
UAE_SERVICE_MAJOR_VER:=$(word 1,$(subst ., ,$(UAE_SERVICE_FULL_VER)))
QUOTE_EX_FULL_VER:= $(call ACQUIRE_PSW_VERSION,QUOTE_EX_VERSION)
QUOTE_EX_MAJOR_VER:=$(word 1,$(subst ., ,$(QUOTE_EX_FULL_VER)))
QPL_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,DEFAULT_QPL_VERSION)
QPL_MAJOR_VER:=$(word 1,$(subst ., ,$(QPL_FULL_VER)))
QCNL_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,DEFAULT_QPL_VERSION)
QCNL_MAJOR_VER:=$(word 1,$(subst ., ,$(QCNL_FULL_VER)))
QL_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,QUOTE_LOADER_VERSION)
QL_MAJOR_VER:=$(word 1,$(subst ., ,$(QL_FULL_VER)))
QVL_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,QUOTE_VERIFIER_VERSION)
QVL_MAJOR_VER:=$(word 1,$(subst ., ,$(QVL_FULL_VER)))
RAN_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,STRFILEVER)
RAN_MAJOR_VER:=$(word 1,$(subst ., ,$(RAN_FULL_VER)))
RAU_FULL_VER:= $(call ACQUIRE_DCAP_VERSION,STRFILEVER)
RAU_MAJOR_VER:=$(word 1,$(subst ., ,$(RAU_FULL_VER)))

CUR_PATH:=$(realpath $(dir $(lastword $(MAKEFILE_LIST))))
BOM_PATH:=$(CUR_PATH)/BOM_install
GEN_SCRIPT:=$(realpath $(CUR_PATH)/../gen_source/copy_source.py)
ENCLAVE_RUNTIME_DIR:=$(realpath $(SRCDIR)/sdk/build_infrastructure/linux/installer/common/sgx-enclave-runtime)

PACKAGE_ROOT_PATH:=$(SRCDIR)/build/pkgroot

USR_LIB_PATH:=/usr/$(notdir $(shell gcc -print-multi-os-directory))/$(shell dpkg-architecture -qDEB_HOST_MULTIARCH 2> /dev/null)
USR_INC_PATH=/usr/$(INC_DIR)
VAR_OPT_PATH:=/var/opt/aesmd

# Support systemd by default(for Fedora build environment)
AESMD_CONF=aesmd.service
AESMD_CONF_DEL=aesmd.conf
AESMD_CONF_PATH=$(if $(wildcard /lib/systemd/system/.),/lib/systemd/system,/usr/lib/systemd/system)

PCCS_CONF=pccs.service
PCCS_CONF_PATH=$(if $(wildcard /lib/systemd/system/.),/lib/systemd/system,/usr/lib/systemd/system)

RAD_CONF=mpa_registration_tool.service
RAD_CONF_DEL=mpa_registration_tool.conf
RAD_CONF_PATH=$(if $(wildcard /lib/systemd/system/.),/lib/systemd/system,/usr/lib/systemd/system)

TEST_COPYABLE = \( -d $1 -a -n "$$(shell ls -A $1 2> /dev/null)" \)

define PRE_INSTALL_TEMPLATE
pre_$(1): | $(PACKAGE_ROOT_PATH)
	python3 $(GEN_SCRIPT) --bom-file $(BOM_PATH)/$(1).txt \
			--src-path $(SRCDIR) --dst-path $$|/$(1)
endef

define INSTALL_AESM_SERVICE_TEMPLATE
$(1): pre_$(1) | $(PACKAGE_ROOT_PATH)
	install -d $$(shell readlink -m $(DESTDIR)/$$@)
	test $(call TEST_COPYABLE,$$|/$$@/$(LIB_DIR)) && (                 \
	install -d $$(shell readlink -m $(DESTDIR)/$$@/$(USR_LIB_PATH)) && \
	install $$|/$$@/$(LIB_DIR)/* $(DESTDIR)/$$@/$(USR_LIB_PATH)     && \
	rm -fr $$|/$$@/$(LIB_DIR) ) ||:
	test $(call TEST_COPYABLE,$$|/$$@/$(ETC_DIR)) && (            \
	install -d $$(shell readlink -m $(DESTDIR)/$$@/$(ETC_DIR)) && \
	cp -fr $$|/$$@/$(ETC_DIR)/* $(DESTDIR)/$$@/$(ETC_DIR)      && \
	rm -fr $$|/$$@/$(ETC_DIR) ) ||:
	test $(call TEST_COPYABLE,$$|/$$@/aesm/data) && (                  \
	install -d $$(shell readlink -m $(DESTDIR)/$$@/$(VAR_OPT_PATH)) && \
	cp -fr $$|/$$@/aesm/data $(DESTDIR)/$$@/$(VAR_OPT_PATH)         && \
	rm -fr $$|/$$@/aesm/data ) ||:

post_$(1): $(1) | $(PACKAGE_ROOT_PATH)
	test $(call TEST_COPYABLE,$$|/$$<) && (                                                        \
	install -d $$(shell readlink -m $(DESTDIR)/$$</$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)) && \
	cp -fr $$|/$$</* $(DESTDIR)/$$</$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE) ) ||:
endef

define INSTALL_DEV_LIB_TEMPLATE
$(1): pre_$(1) | $(PACKAGE_ROOT_PATH)
	install -d $$(shell readlink -m $(DESTDIR)/$$@)
	if test $(call TEST_COPYABLE,$$|/$$@/$(LIB_DIR)); then \
		lib_source="$$|/$$@/$(LIB_DIR)"; \
		lib_dest="$(DESTDIR)/$$@/$(USR_LIB_PATH)"; \
		set -e; \
		install -d "$$$$lib_dest"; \
		for pattern in '*.so' '*.a'; do \
			for file in "$$$$lib_source"/$$$$pattern; do \
				if test -e "$$$$file"; then \
					case "$$$$file" in \
						*.a) install -m 0644 "$$$$file" "$$$$lib_dest" ;; \
						*.so) install -m 0755 "$$$$file" "$$$$lib_dest" ;; \
					esac; \
				fi; \
			done; \
		done; \
		for directory in pkgconfig cmake; do \
			if test -d "$$$$lib_source/$$$$directory"; then \
				install -d "$$$$lib_dest/$$$$directory"; \
				cp -fr "$$$$lib_source/$$$$directory"/. "$$$$lib_dest/$$$$directory"/; \
			fi; \
		done; \
		rm -fr "$$$$lib_source"; \
	fi
	test $(call TEST_COPYABLE,$$|/$$@/$(INC_DIR)) && (                 \
	install -d $$(shell readlink -m $(DESTDIR)/$$@/$(USR_INC_PATH)) && \
	install -d $$(shell readlink -m $(DESTDIR)/$$@/$(USR_LIB_PATH)) && \
	cp -fr $$|/$$@/$(INC_DIR)/* $(DESTDIR)/$$@/$(USR_INC_PATH)      && \
	rm -fr $$|/$$@/$(INC_DIR) ) ||:

post_$(1): $(1) | $(PACKAGE_ROOT_PATH)
	test $(call TEST_COPYABLE,$$|/$$<) && ( \
	cp -fr $$|/$$</* $(DESTDIR)/$$< ) ||:
endef

AESM_SERVICE_PKGS:= $(AESM_PCE_PACKAGE)      \
                    $(AESM_ECDSA_PACKAGE)    \
                    $(AESM_QUOTE_EX_PACKAGE) \
                    $(AESM_SERVICE_PACKAGE)  \
                    $(QE3_LOGIC_PACKAGE)     \
                    $(PCE_LOGIC_PACKAGE)

AE_PKGS:= $(AE_IDE_PACKAGE)                  \
          $(AE_PCE_PACKAGE)                  \
          $(AE_QE3_PACKAGE)                  \
          $(AE_QVE_PACKAGE)                  \
          $(AE_QAE_PACKAGE)

DEV_LIB_PKGS:= $(QUOTE_EX_PACKAGE)           \
               $(QUOTE_EX_DEV_PACKAGE)       \
               $(UAE_SERVICE_PACKAGE)        \
               $(DCAP_QPL_PACKAGE)           \
               $(DCAP_QPL_DEV_PACKAGE)       \
               $(DCAP_QL_PACKAGE)            \
               $(DCAP_QL_DEV_PACKAGE)        \
               $(DCAP_QVL_PACKAGE)           \
               $(DCAP_QVL_DEV_PACKAGE)       \
               $(RA_NETWORK_PACKAGE)         \
               $(RA_NETWORK_DEV_PACKAGE)     \
               $(RA_UEFI_PACKAGE)            \
               $(RA_UEFI_DEV_PACKAGE)        \
               $(POE_LIB_PACKAGE)

ALL_PKGS:= $(AESM_SERVICE_PKGS) $(AE_PKGS) $(DEV_LIB_PKGS)

AUX_TOOL_PKGS:= $(TEE_APPRAISAL_TOOL_PACKAGE) \
                $(PCS_CLIENT_TOOL_PACKAGE)    \
                $(PCCS_ADMIN_TOOL_PACKAGE)    \
                $(POE_GEN_TOOL_PACKAGE)       \
                $(POE_EVAL_TOOL_PACKAGE)

$(foreach PKG,$(AESM_SERVICE_PKGS) $(AE_PKGS),$(eval $(call INSTALL_AESM_SERVICE_TEMPLATE,$(PKG))))
$(foreach PKG,$(DEV_LIB_PKGS),$(eval $(call INSTALL_DEV_LIB_TEMPLATE,$(PKG))))
$(foreach PKG,$(AESM_SERVICE_PKGS) $(AE_PKGS) $(DEV_LIB_PKGS) $(DCAP_PCCS_PACKAGE) $(RA_SERVICE_PACKAGE) $(PCK_ID_RETRIEVAL_TOOL_PACKAGE) $(AUX_TOOL_PKGS),$(eval $(call PRE_INSTALL_TEMPLATE,$(PKG))))

# Enclave runtime libraries and developer headers are delegated to sgx-enclave-runtime
PHONY+=install_enclave_runtime
install_enclave_runtime:
	$(MAKE) -I $(ENCLAVE_RUNTIME_DIR) -f $(ENCLAVE_RUNTIME_DIR)/Makefile SRCDIR=$(SRCDIR)/sdk DESTDIR=$(DESTDIR) ENCLAVE_RUNTIME_MAKEFILE_DIR=$(ENCLAVE_RUNTIME_DIR) install-runtime

PHONY+=install_enclave_runtime_dev
install_enclave_runtime_dev:
	$(MAKE) -I $(ENCLAVE_RUNTIME_DIR) -f $(ENCLAVE_RUNTIME_DIR)/Makefile SRCDIR=$(SRCDIR)/sdk DESTDIR=$(DESTDIR) ENCLAVE_RUNTIME_MAKEFILE_DIR=$(ENCLAVE_RUNTIME_DIR) install-dev

PHONY+=$(ALL_PKGS)
PHONY+=$(foreach PKG,$(ALL_PKGS),pre_$(PKG))
PHONY+=$(foreach PKG,$(ALL_PKGS),post_$(PKG))

PHONY+=install_$(AESM_SERVICE_PACKAGE)
install_$(AESM_SERVICE_PACKAGE): $(foreach PKG,$(AESM_SERVICE_PKGS),post_$(PKG))
	install -d $(shell readlink -m $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(VAR_OPT_PATH))
	install -d $(shell readlink -m $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(AESMD_CONF_PATH))
	sed -e "s:@aesm_folder@:$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm:"                                   \
		$(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/$(AESMD_CONF)    \
		> $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(AESMD_CONF_PATH)/$(AESMD_CONF)
	rm -f $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/$(AESMD_CONF)
	rm -f $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/$(AESMD_CONF_DEL)
	$(if $(wildcard $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/conf/*), \
		install -d $(shell readlink -m $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(ETC_DIR))                     && \
		cp -fr $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/conf/*    \
			$(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(ETC_DIR)                                             && \
		rm -fr $(DESTDIR)/$(AESM_SERVICE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm/conf)
	cd $(shell readlink -m $(DESTDIR)/$(AESM_ECDSA_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm) && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_qe3.signed.so.$(QE3_MAJOR_VER))                         && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_qe3.signed.so)
	cd $(shell readlink -m $(DESTDIR)/$(AESM_PCE_PACKAGE)/$(SGX_INSTALL_PATH)/$(AESM_SERVICE_PACKAGE)/aesm)   && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_pce.signed.so.$(PCE_MAJOR_VER))                         && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_pce.signed.so)

PHONY+=install_$(DCAP_PCCS_PACKAGE)
install_$(DCAP_PCCS_PACKAGE): pre_$(DCAP_PCCS_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$(DCAP_PCCS_PACKAGE)/$(PCCS_CONF_PATH))                        && \
	cp -f $|/$(DCAP_PCCS_PACKAGE)/$(PCCS_CONF) $(DESTDIR)/$(DCAP_PCCS_PACKAGE)/$(PCCS_CONF_PATH)             && \
	rm -f $|/$(DCAP_PCCS_PACKAGE)/$(PCCS_CONF)
	install -d $(shell readlink -m $(DESTDIR)/$(DCAP_PCCS_PACKAGE)/$(SGX_INSTALL_PATH)/$(DCAP_PCCS_PACKAGE)) && \
	cp -fr $|/$(DCAP_PCCS_PACKAGE)/* $(DESTDIR)/$(DCAP_PCCS_PACKAGE)/$(SGX_INSTALL_PATH)/$(DCAP_PCCS_PACKAGE)

PHONY+=$(RA_SERVICE_PACKAGE)
$(RA_SERVICE_PACKAGE): pre_$(RA_SERVICE_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$@/$(SGX_INSTALL_PATH)/$@) && \
	cp -fr $|/$@/* $(DESTDIR)/$@/$(SGX_INSTALL_PATH)/$@

PHONY+=install_$(RA_SERVICE_PACKAGE)
install_$(RA_SERVICE_PACKAGE): $(RA_SERVICE_PACKAGE)
	install -d $(shell readlink -m $(DESTDIR)/$</$(RAD_CONF_PATH))
	sed -e "s:@mpa_folder@:$(SGX_INSTALL_PATH)/$</:"                    \
		 $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</$(RAD_CONF)           \
		 > $(DESTDIR)/$</$(RAD_CONF_PATH)/$(RAD_CONF)
	rm -f $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</$(RAD_CONF)
	rm -f $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</$(RAD_CONF_DEL)
	$(if $(wildcard $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</conf/*),       \
		install -d $(shell readlink -m $(DESTDIR)/$</$(ETC_DIR)) && \
		cp -fr $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</conf/*          \
			$(DESTDIR)/$</$(ETC_DIR)                         && \
		rm -fr $(DESTDIR)/$</$(SGX_INSTALL_PATH)/$</conf)

PHONY+=install_$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)
install_$(PCK_ID_RETRIEVAL_TOOL_PACKAGE): pre_$(PCK_ID_RETRIEVAL_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)) && \
	cp -fr $|/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)/* $(DESTDIR)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)
	cd $(shell readlink -m $(DESTDIR)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCK_ID_RETRIEVAL_TOOL_PACKAGE))         && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_id_enclave.signed.so.$(IDE_MAJOR_VER))                                         && \
	ln -fs $(shell readlink -m $(USR_LIB_PATH)/libsgx_pce.signed.so.$(PCE_MAJOR_VER))

PHONY+=install_ae
install_ae: $(foreach PKG,$(AE_PKGS),post_$(PKG))
	cd $(shell readlink -m $(DESTDIR)/$(AE_PCE_PACKAGE)/$(USR_LIB_PATH))                                   && \
	mv libsgx_pce.signed.so libsgx_pce.signed.so.$(PCE_FULL_VER)                                           && \
	ln -fs libsgx_pce.signed.so.$(PCE_FULL_VER) libsgx_pce.signed.so.$(PCE_MAJOR_VER)                      && \
	ln -fs libsgx_pce.signed.so.$(PCE_MAJOR_VER) libsgx_pce.signed.so
	cd $(shell readlink -m $(DESTDIR)/$(AE_QE3_PACKAGE)/$(USR_LIB_PATH))                                   && \
	mv libsgx_qe3.signed.so libsgx_qe3.signed.so.$(QE3_FULL_VER)                                           && \
	ln -fs libsgx_qe3.signed.so.$(QE3_FULL_VER) libsgx_qe3.signed.so.$(QE3_MAJOR_VER)                      && \
	ln -fs libsgx_qe3.signed.so.$(QE3_MAJOR_VER) libsgx_qe3.signed.so
	cd $(shell readlink -m $(DESTDIR)/$(AE_QVE_PACKAGE)/$(USR_LIB_PATH))                                   && \
	mv libsgx_qve.signed.so libsgx_qve.signed.so.$(QVE_FULL_VER)                                           && \
	ln -fs libsgx_qve.signed.so.$(QVE_FULL_VER) libsgx_qve.signed.so.$(QVE_MAJOR_VER)                      && \
	ln -fs libsgx_qve.signed.so.$(QVE_MAJOR_VER) libsgx_qve.signed.so
	cd $(shell readlink -m $(DESTDIR)/$(AE_QAE_PACKAGE)/$(USR_LIB_PATH))                                   && \
	mv libsgx_qae.signed.so libsgx_qae.signed.so.$(QAE_FULL_VER)                                           && \
	ln -fs libsgx_qae.signed.so.$(QAE_FULL_VER) libsgx_qae.signed.so.$(QAE_MAJOR_VER)                      && \
	ln -fs libsgx_qae.signed.so.$(QAE_MAJOR_VER) libsgx_qae.signed.so
	cd $(shell readlink -m $(DESTDIR)/$(AE_IDE_PACKAGE)/$(USR_LIB_PATH))                                   && \
	mv libsgx_id_enclave.signed.so libsgx_id_enclave.signed.so.$(IDE_FULL_VER)                             && \
	ln -fs libsgx_id_enclave.signed.so.$(IDE_FULL_VER) libsgx_id_enclave.signed.so.$(IDE_MAJOR_VER)
	cd $(shell readlink -m $(DESTDIR)/$(PCE_LOGIC_PACKAGE)/$(USR_LIB_PATH))                                && \
	mv libsgx_pce_logic.so libsgx_pce_logic.so.$(PCE_LOGIC_FULL_VER)                                       && \
	ln -fs libsgx_pce_logic.so.$(PCE_LOGIC_FULL_VER) libsgx_pce_logic.so.$(PCE_LOGIC_MAJOR_VER)            && \
	ln -fs libsgx_pce_logic.so.$(PCE_LOGIC_MAJOR_VER) libsgx_pce_logic.so

PHONY+=install_dev_lib
install_dev_lib: install_enclave_runtime_dev $(foreach PKG,$(DEV_LIB_PKGS),post_$(PKG))
	cd $(shell readlink -m $(DESTDIR)/$(QUOTE_EX_PACKAGE)/$(USR_LIB_PATH))     && \
	mv libsgx_quote_ex.so libsgx_quote_ex.so.$(QUOTE_EX_FULL_VER)              && \
	ln -fs libsgx_quote_ex.so.$(QUOTE_EX_FULL_VER) libsgx_quote_ex.so.$(QUOTE_EX_MAJOR_VER)
	cd $(shell readlink -m $(DESTDIR)/$(QUOTE_EX_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	ln -fs libsgx_quote_ex.so.$(QUOTE_EX_MAJOR_VER) libsgx_quote_ex.so
	cd $(shell readlink -m $(DESTDIR)/$(UAE_SERVICE_PACKAGE)/$(USR_LIB_PATH))                           && \
	mv libsgx_uae_service.so libsgx_uae_service.so.$(UAE_SERVICE_FULL_VER)                              && \
	ln -fs libsgx_uae_service.so.$(UAE_SERVICE_FULL_VER) libsgx_uae_service.so.$(UAE_SERVICE_MAJOR_VER) && \
	ln -fs libsgx_uae_service.so.$(UAE_SERVICE_MAJOR_VER) libsgx_uae_service.so
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QPL_PACKAGE)/$(USR_LIB_PATH))            && \
	mv libdcap_quoteprov.so libdcap_quoteprov.so.$(QPL_FULL_VER)                      && \
	ln -fs libdcap_quoteprov.so.$(QPL_FULL_VER) libdcap_quoteprov.so.$(QPL_MAJOR_VER) && \
	mv libsgx_default_qcnl_wrapper.so libsgx_default_qcnl_wrapper.so.$(QCNL_FULL_VER) && \
	ln -fs libsgx_default_qcnl_wrapper.so.$(QCNL_FULL_VER) libsgx_default_qcnl_wrapper.so.$(QCNL_MAJOR_VER)
	install -d $(shell readlink -m $(DESTDIR)/$(DCAP_QPL_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QPL_DEV_PACKAGE)/$(USR_LIB_PATH))         && \
	ln -fs libdcap_quoteprov.so.$(QCNL_MAJOR_VER) libdcap_quoteprov.so                 && \
	ln -fs libsgx_default_qcnl_wrapper.so.$(QCNL_MAJOR_VER) libsgx_default_qcnl_wrapper.so
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QL_PACKAGE)/$(USR_LIB_PATH))     && \
	mv libsgx_dcap_ql.so libsgx_dcap_ql.so.$(QL_FULL_VER)                     && \
	ln -fs libsgx_dcap_ql.so.$(QL_FULL_VER) libsgx_dcap_ql.so.$(QL_MAJOR_VER) && \
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QL_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	ln -fs libsgx_dcap_ql.so.$(QL_MAJOR_VER) libsgx_dcap_ql.so
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QVL_PACKAGE)/$(USR_LIB_PATH))     && \
	mv libsgx_dcap_quoteverify.so libsgx_dcap_quoteverify.so.$(QVL_FULL_VER)   && \
	ln -fs libsgx_dcap_quoteverify.so.$(QVL_FULL_VER) libsgx_dcap_quoteverify.so.$(QVL_MAJOR_VER)
	cd $(shell readlink -m $(DESTDIR)/$(DCAP_QVL_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	ln -fs libsgx_dcap_quoteverify.so.$(QVL_MAJOR_VER) libsgx_dcap_quoteverify.so
	cd $(shell readlink -m $(DESTDIR)/$(RA_NETWORK_PACKAGE)/$(USR_LIB_PATH))     && \
	mv libmpa_network.so libmpa_network.so.$(RAN_FULL_VER)                       && \
	ln -fs libmpa_network.so.$(RAN_FULL_VER) libmpa_network.so.$(RAN_MAJOR_VER)
	cd $(shell readlink -m $(DESTDIR)/$(RA_NETWORK_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	ln -fs libmpa_network.so.$(RAN_MAJOR_VER) libmpa_network.so
	cd $(shell readlink -m $(DESTDIR)/$(RA_UEFI_PACKAGE)/$(USR_LIB_PATH))     && \
	mv libmpa_uefi.so libmpa_uefi.so.$(RAU_FULL_VER)                          && \
	ln -fs libmpa_uefi.so.$(RAU_FULL_VER) libmpa_uefi.so.$(RAU_MAJOR_VER)
	cd $(shell readlink -m $(DESTDIR)/$(RA_UEFI_DEV_PACKAGE)/$(USR_LIB_PATH)) && \
	ln -fs libmpa_uefi.so.$(RAU_MAJOR_VER) libmpa_uefi.so

PHONY+=install_$(TEE_APPRAISAL_TOOL_PACKAGE)
install_$(TEE_APPRAISAL_TOOL_PACKAGE): pre_$(TEE_APPRAISAL_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$(TEE_APPRAISAL_TOOL_PACKAGE)/usr/$(BIN_DIR))
	install $|/$(TEE_APPRAISAL_TOOL_PACKAGE)/$(BIN_DIR)/* $(DESTDIR)/$(TEE_APPRAISAL_TOOL_PACKAGE)/usr/$(BIN_DIR)

PHONY+=install_$(PCS_CLIENT_TOOL_PACKAGE)
install_$(PCS_CLIENT_TOOL_PACKAGE): pre_$(PCS_CLIENT_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$(PCS_CLIENT_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCS_CLIENT_TOOL_INSTALL_DIR))
	cp -fr $|/$(PCS_CLIENT_TOOL_PACKAGE)/* $(DESTDIR)/$(PCS_CLIENT_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCS_CLIENT_TOOL_INSTALL_DIR)

PHONY+=install_$(PCCS_ADMIN_TOOL_PACKAGE)
install_$(PCCS_ADMIN_TOOL_PACKAGE): pre_$(PCCS_ADMIN_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	install -d $(shell readlink -m $(DESTDIR)/$(PCCS_ADMIN_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCCS_ADMIN_TOOL_INSTALL_DIR))
	cp -fr $|/$(PCCS_ADMIN_TOOL_PACKAGE)/* $(DESTDIR)/$(PCCS_ADMIN_TOOL_PACKAGE)/$(SGX_INSTALL_PATH)/$(PCCS_ADMIN_TOOL_INSTALL_DIR)

PHONY+=install_$(POE_GEN_TOOL_PACKAGE)
install_$(POE_GEN_TOOL_PACKAGE): pre_$(POE_GEN_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	poe_source="$|/$(POE_GEN_TOOL_PACKAGE)"; \
	poe_dest="$(DESTDIR)/$(POE_GEN_TOOL_PACKAGE)"; \
	poe_install_path="$$poe_dest$(SGX_INSTALL_PATH)/$(POE_GEN_TOOL_INSTALL_DIR)"; \
	poe_config_path="$$poe_dest/$(ETC_DIR)/opt/intel/$(POE_GEN_TOOL_INSTALL_DIR)"; \
	install -d "$$poe_install_path"; \
	cp -fr "$$poe_source"/* "$$poe_install_path"; \
	install -d "$$poe_config_path"; \
	install -m 644 "$$poe_source/poe-gen-tool.cfg.sample" \
		"$$poe_config_path/poe-gen-tool.cfg"

PHONY+=install_$(POE_EVAL_TOOL_PACKAGE)
install_$(POE_EVAL_TOOL_PACKAGE): pre_$(POE_EVAL_TOOL_PACKAGE) | $(PACKAGE_ROOT_PATH)
	poe_source="$|/$(POE_EVAL_TOOL_PACKAGE)"; \
	poe_dest="$(DESTDIR)/$(POE_EVAL_TOOL_PACKAGE)"; \
	poe_install_path="$$poe_dest$(SGX_INSTALL_PATH)/$(POE_EVAL_TOOL_INSTALL_DIR)"; \
	poe_config_path="$$poe_dest/$(ETC_DIR)/opt/intel/$(POE_EVAL_TOOL_INSTALL_DIR)"; \
	install -d "$$poe_install_path"; \
	cp -fr "$$poe_source"/* "$$poe_install_path"; \
	install -d "$$poe_config_path"; \
	install -m 644 "$$poe_source/poe-eval-tool.cfg.sample" \
		"$$poe_config_path/poe-eval-tool.cfg"

PHONY+=install
install: install_$(AESM_SERVICE_PACKAGE)         \
	install_$(DCAP_PCCS_PACKAGE)             \
	install_$(RA_SERVICE_PACKAGE)            \
	install_$(PCK_ID_RETRIEVAL_TOOL_PACKAGE) \
	install_$(TEE_APPRAISAL_TOOL_PACKAGE)    \
	install_$(PCS_CLIENT_TOOL_PACKAGE)       \
	install_$(PCCS_ADMIN_TOOL_PACKAGE)       \
	install_$(POE_GEN_TOOL_PACKAGE)          \
	install_$(POE_EVAL_TOOL_PACKAGE)         \
	install_ae                               \
	install_enclave_runtime                  \
	install_dev_lib
	rm -fr $(PACKAGE_ROOT_PATH)
	mkdir -p $(DESTDIR)/license
	cp $(SRCDIR)/License.txt $(DESTDIR)/license

$(PACKAGE_ROOT_PATH):
	mkdir -p $@

.PHONY: $(PHONY)
.DEFAULT: install
