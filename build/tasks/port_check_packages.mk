# TEMPORARY, LineageOS 24 port: ALLOW_MISSING_DEPENDENCIES=true (needed while
# the device excludes trees from Soong) also skips the check that every
# PRODUCT_PACKAGES and PRODUCT_HOST_PACKAGES module exists, so missing modules
# would silently drop out of the build. List them instead. Remove once the
# exclusions are gone.

_port_pkgs := $(sort $(patsubst %:32,%,$(patsubst %:64,%,$(PRODUCT_PACKAGES))))
_port_missing := $(strip $(foreach m,$(_port_pkgs), \
    $(if $(or $(ALL_MODULES.$(m).PATH),$(call get-modules-for-2nd-arch,TARGET,$(m))),,$(m))))
$(warning PORT-CHECK missing PRODUCT_PACKAGES ($(words $(_port_missing))): $(or $(_port_missing),none))

_port_host := $(sort $(patsubst %:32,%,$(patsubst %:64,%,$(PRODUCT_HOST_PACKAGES))))
_port_host_missing := $(strip $(foreach m,$(_port_host), \
    $(if $(ALL_MODULES.$(m).REQUIRED_FROM_HOST)$(filter $(HOST_OUT_ROOT)/%,$(ALL_MODULES.$(m).INSTALLED)),,$(m))))
$(warning PORT-CHECK missing PRODUCT_HOST_PACKAGES ($(words $(_port_host_missing))): $(or $(_port_host_missing),none))
