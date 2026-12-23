# QoSify LuCI backport for OpenWrt 25.12

Vendored from the official OpenWrt LuCI repository:
- Repository: https://github.com/openwrt/luci
- Source commit: fa412cda5ace4c98847b6cbadce2357cd90cfbb7
- Original directory: applications/luci-app-qosify

Only Simplified Chinese is included. The package uses the 25.12 feed's
`luci.mk` via `$(TOPDIR)/feeds/luci/luci.mk`, which generates
`luci-i18n-qosify-zh-cn` from `po/zh_Hans/qosify.po`.
