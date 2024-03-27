#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: 2024 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

import extract_utils.tools

extract_utils.tools.DEFAULT_PATCHELF_VERSION = '0_17_2'

from extract_utils.fixups_lib import (
    lib_fixup_remove,
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)
from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)

namespace_imports = [
    'device/zte/axon7',
    'hardware/qcom-caf/msm8996',
    'hardware/qcom-caf/wlan',
    'vendor/qcom/opensource/data-ipa-cfg-mgr-legacy-um',
    'vendor/qcom/opensource/dataservices',
]

def lib_fixup_vendor_suffix(lib: str, partition: str, *args, **kwargs):
    return f'{lib}_{partition}' if partition == 'vendor' else None

lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
    (
        'com.qualcomm.qti.dpm.api@1.0',
        'libwifi-hal-ctrl',
        'vendor.qti.ims.callinfo@1.0',
        'vendor.qti.ims.rcsconfig@1.0',
        'vendor.qti.imsrtpservice@2.0',
        'vendor.qti.imsrtpservice@2.1',
    ): lib_fixup_vendor_suffix,
    (
        'android.hardware.radio.c_shim@1.0',
        'android.hardware.radio.c_shim@1.1',
        'android.hardware.radio.c_shim@1.2',
        'libwifi-hal-ctrl',
    ): lib_fixup_remove,
}

blob_fixups: blob_fixups_user_type = {
    'system/lib64/libantradio.so': blob_fixup()
        .add_needed('libnativehelper_shim.so'),
    ('system/lib64/com.qualcomm.qti.ant@1.0.so',
     'vendor/bin/hw/vendor.display.color@1.0-service',
     'vendor/lib64/vendor.display.color@1.0.so',
     'vendor/lib64/vendor.display.color@1.1.so',
     'vendor/lib64/vendor.display.color@1.2.so',
     'vendor/lib64/vendor.display.postproc@1.0.so',
     'vendor/lib64/com.qualcomm.qti.ant@1.0_vendor.so'): blob_fixup()
        .replace_needed('libhidlbase.so', 'libhidlbase-v32.so'),
    'system_ext/etc/init/dpmd.rc': blob_fixup()
        .binary_regex_replace(b'/system/product/bin/', b'/system/system_ext/bin/'),
    ('system_ext/etc/permissions/com.qti.dpmframework.xml',
     'system_ext/etc/permissions/dpmapi.xml'): blob_fixup()
        .binary_regex_replace(b'/system/product/framework/', b'/system/system_ext/framework/'),
    'system_ext/etc/permissions/qcrilhook.xml': blob_fixup()
        .binary_regex_replace(b'/product/framework/', b'/system/system_ext/framework/'),
    'system_ext/lib64/libdpmframework.so': blob_fixup()
        .add_needed('libcutils_shim.so'),
    'system_ext/lib64/lib-imscamera.so': blob_fixup()
        .add_needed('libgui_shim.so'),
    'system_ext/lib64/lib-imsvideocodec.so': blob_fixup()
        .add_needed('libgui_shim.so')
        .add_needed('libui_shim.so'),
    'vendor/lib/libZEffectLib.so': blob_fixup()
        .add_needed('libui_shim.so'),
    'vendor/bin/gx_fpd': blob_fixup()
        .remove_needed('ld-android.so')
        .remove_needed('libunwind.so')
        .remove_needed('libbacktrace.so')
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    'vendor/bin/pm-service': blob_fixup()
        .add_needed('libutils-v33.so'),
    'system_ext/etc/permissions/qti_libpermissions.xml': blob_fixup()
        .binary_regex_replace(b'name="android.hidl.manager-V1.0-java', b'name="android.hidl.manager@1.0-java'),
    ('vendor/lib/libaudcal.so',
     'vendor/lib64/libaudcal.so'): blob_fixup()
        .binary_regex_replace(b'/data/vendor/misc/audio/acdbdata/delta/', b'/data/vendor/audio/acdbdata/delta/\x00\x00\x00\x00\x00'),
    'vendor/lib/libtfa9890.so': blob_fixup()
        .binary_regex_replace(b'/etc/settings/stereo_qcom_spk.cnt', b'/vendor/etc/tfa/stereo_qc_spk.cnt')
        .binary_regex_replace(b'/etc/settings/mono_qcom_rcv.cnt', b'/vendor/etc/tfa/mono_qc_rcv.cnt')
        .binary_regex_replace(b'/etc/settings/mono_qcom_spk_l.cnt', b'/vendor/etc/tfa/mono_qc_spk_l.cnt')
        .binary_regex_replace(b'/etc/settings/mono_qcom_spk_r.cnt', b'/vendor/etc/tfa/mono_qc_spk_r.cnt')
        .binary_regex_replace(b'/etc/settings/stereo_qcom_spk_l.cnt', b'/vendor/etc/tfa/stereo_qc_spk_l.cnt')
        .binary_regex_replace(b'/etc/settings/stereo_qcom_spk_r.cnt', b'/vendor/etc/tfa/stereo_qc_spk_r.cnt'),
    ('vendor/lib/libchromaflash.so',
     'vendor/lib/libmmcamera_hdr_gb_lib.so',
     'vendor/lib/liboptizoom.so',
     'vendor/lib/libseemore.so',
     'vendor/lib/libtrueportrait.so',
     'vendor/lib/libtsvideoprocess.so',
     'vendor/lib/libubifocus.so',
     'vendor/lib64/libfp_client.so',
     'vendor/lib64/libfpnav.so',
     'vendor/lib64/hw/gxfingerprint.default.so'): blob_fixup()
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    'vendor/lib64/libfpservice.so': blob_fixup()
        .add_needed('libbinder_shim.so')
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    ('vendor/lib/libmmcamera_faceproc2.so',
     'vendor/lib/libmmcamera_faceproc.so'): blob_fixup()
        .clear_symbol_version('__aeabi_memcpy')
        .clear_symbol_version('__aeabi_memset')
        .clear_symbol_version('__gnu_Unwind_Find_exidx'),
    'vendor/lib/libmmcamera_imglib_faceproc_adspstub.so': blob_fixup()
        .clear_symbol_version('remote_handle_close')
        .clear_symbol_version('remote_handle_invoke')
        .clear_symbol_version('remote_handle_open'),
    'vendor/lib/libmmcamera_llvd.so': blob_fixup()
        .remove_needed('libllvd_smore.so')
        .sig_replace('c4 4f 00 00 16 04 00 00', 'c4 4f 00 00 00 00 00 00')
        .sig_replace('50 00 00 00 00 00 00 00 00 00 00 00 12 00 00 00', '00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00'),
    'vendor/lib/libFNVfbEngineHAL.so': blob_fixup()
        .add_needed('libui_shim.so')
        .remove_needed('libandroid.so')
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    'vendor/lib/hw/camera.msm8996.so': blob_fixup()
        .binary_regex_replace(b'service.bootanim.exit', b'service.bootanim.zzzz'),
    'vendor/lib64/libril-qc-hal-qmi.so': blob_fixup()
        .binary_regex_replace(b'android.hardware.radio.config@1.0.so', b'android.hardware.radio.c_shim@1.0.so')
        .binary_regex_replace(b'android.hardware.radio.config@1.1.so', b'android.hardware.radio.c_shim@1.1.so')
        .binary_regex_replace(b'android.hardware.radio.config@1.2.so', b'android.hardware.radio.c_shim@1.2.so'),
    ('vendor/lib64/libwvhidl.so',
     'vendor/lib64/mediadrm/libwvdrmengine.so'): blob_fixup()
        .add_needed('libcrypto_shim.so'),
    'vendor/lib64/hw/fingerprint.msm8996.so': blob_fixup()
        .remove_needed('libandroid_runtime.so')
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    'vendor/lib64/hw/vulkan.msm8996.so': blob_fixup()
        .clear_symbol_version('AHardwareBuffer_acquire')
        .clear_symbol_version('AHardwareBuffer_allocate')
        .clear_symbol_version('AHardwareBuffer_describe')
        .clear_symbol_version('AHardwareBuffer_getNativeHandle')
        .clear_symbol_version('AHardwareBuffer_release'),
}  # fmt: skip

module = ExtractUtilsModule(
    'axon7',
    'zte',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
)

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
